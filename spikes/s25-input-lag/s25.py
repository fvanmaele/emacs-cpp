#!/usr/bin/env python3
"""S25 (T-166): per-key input latency of the shipped configuration. Spike code.

  python3 -I s25.py run MODE PROJECT HOME FILE LINE OUTDIR
  python3 -I s25.py report OUTDIR MODE...

MODE is tty-off, tty-idle, tty-busy, gui-off, gui-idle or gui-busy:
  tty-*  Emacs runs `-nw` in a pty; this script writes each key's bytes to the pty and
         notes the wall-clock time of the write. Real input: Emacs sees it pending.
  gui-*  a graphical Emacs plays the same schedule from its own timers (no program may
         post key events to another without the Accessibility permission); a key's
         arrival is its scheduled time.
  *-off  the file opens without eglot; *-idle types once clangd has gone quiet;
         *-busy removes the project's clangd index first and types as soon as the
         server is connected (preamble build and background index running).
A key's latency ends when the first redisplay at or after its command returns having
drawn (Emacs skips a redisplay while input is pending).
"""
import fcntl
import json
import os
import pty
import random
import shutil
import signal
import struct
import subprocess
import sys
import termios
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
PROBE = os.path.join(HERE, "s25-probe.el")
EMACS = os.environ.get("EMACS", "emacs")

# What gets typed: statements inside a function body, RET between them.
LINES = [
    "const auto probe_{n} = std::make_pair({n}, 2.5 * {n});",
    "std::vector<double> lag_{n}(16, 0.25);",
    "for (std::size_t i = 0; i < lag_{n}.size(); ++i) lag_{n}[i] += probe_{n}.second;",
    "if (probe_{n}.first > 3) iters.push_back(std::to_string(lag_{n}[0]));",
]
PAUSES = [0.52, 0.56, 0.60, 0.65, 0.70, 0.80, 1.00, 1.50, 2.50]


def schedule():
    """Return [(seconds from start, key description, phase)], the same every run."""
    rng = random.Random(25)
    items = []
    now = 0.0

    def key(description, phase, gap):
        nonlocal now
        now += gap
        items.append((round(now, 4), description, phase))

    def describe(char):
        return {" ": "SPC", "\n": "RET"}.get(char, char)

    # insert: 12 statements at 50 - 90 ms a key, a pause after every 15th key, so
    # eglot's idle timer (0.5 s) fires and its replies come back among later keys.
    count = 0
    for n in range(12):
        for char in "\n" + LINES[n % len(LINES)].format(n=n):
            count += 1
            gap = PAUSES[(count // 15) % len(PAUSES)] if count % 15 == 0 else rng.uniform(0.05, 0.09)
            key(describe(char), "insert", gap)
    now += 2.0
    # delete: 60 times DEL at the same pace.
    for _ in range(60):
        key("DEL", "delete", rng.uniform(0.05, 0.09))
    now += 2.0
    # line motion at the keyboard's repeat rate (30 a second).
    for _ in range(150):
        key("C-n", "line-down", 0.033)
    now += 1.0
    for _ in range(150):
        key("C-p", "line-up", 0.033)
    now += 1.0
    # pages.
    for _ in range(8):
        key("C-v", "page", 0.3)
    for _ in range(8):
        key("M-v", "page", 0.3)
    # S25_KEYS: only the first N keys, for a variant's short run.
    return items[:int(os.environ.get("S25_KEYS", len(items)))]


def key_bytes(description):
    special = {"SPC": b" ", "RET": b"\r", "DEL": b"\x7f", "C-n": b"\x0e", "C-p": b"\x10",
               "C-v": b"\x16", "M-v": b"\x1bv"}
    return special.get(description) or description.encode("ascii")


def clangd_cpu(emacs_pid):
    """CPU seconds used so far by Emacs's clangd children; None when there is none."""
    children = subprocess.run(["pgrep", "-P", str(emacs_pid)], capture_output=True, text=True).stdout.split()
    total, found = 0.0, False
    for child in children:
        # cputime first: `comm' is cut to 16 characters on the Mac.
        fields = subprocess.run(["ps", "-o", "cputime=,command=", "-p", child],
                                capture_output=True, text=True).stdout.split()
        if len(fields) < 2 or not fields[1].endswith("clangd"):
            continue
        found = True
        parts = fields[0].replace(",", ".").split(":")
        seconds = 0.0
        for part in parts:
            seconds = seconds * 60 + float(part.split("-")[-1])
        total += seconds
    return total if found else None


def wait_for(path, seconds, what):
    deadline = time.monotonic() + seconds
    while not os.path.exists(path):
        if time.monotonic() > deadline:
            raise SystemExit(f"s25: {what} not seen within {seconds} s")
        time.sleep(0.1)


def wait_quiet(emacs_pid, seconds=1200):
    """Wait until clangd used under 0.3 s of CPU in each of three 3 s windows."""
    deadline = time.monotonic() + seconds
    calm, last = 0, clangd_cpu(emacs_pid)
    while calm < 3:
        if time.monotonic() > deadline:
            raise SystemExit(f"s25: clangd not quiet within {seconds} s")
        time.sleep(3)
        now = clangd_cpu(emacs_pid)
        if last is not None and now is not None and now - last < 0.3:
            calm += 1
        else:
            calm = 0
        last = now
    return last


def run(mode, project, home, file, line, outdir):
    os.makedirs(outdir, exist_ok=True)
    out = os.path.join(outdir, mode + ".json")
    ready = os.path.join(outdir, mode + ".ready")
    plan = os.path.join(outdir, "schedule.txt")
    for path in (out, ready):
        if os.path.exists(path):
            os.remove(path)
    items = schedule()
    with open(plan, "w") as handle:
        for seconds, description, _phase in items:
            handle.write(f"{seconds} {description}\n")
    if mode.endswith("-busy"):
        # An empty index: clangd indexes every source while the keys arrive.
        for directory in subprocess.run(["find", project, "-type", "d", "-path", "*/.cache/clangd"],
                                        capture_output=True, text=True).stdout.split("\n"):
            if directory:
                shutil.rmtree(directory)
    # clangd's preamble files go to the work dir's tmp/, not the system TMPDIR: the run
    # ends Emacs while clangd runs, and a killed clangd leaves them (T-171). Those of
    # an earlier run are removed first; no clangd of it is left.
    tmp = os.path.join(os.path.dirname(home), "tmp")
    os.makedirs(tmp, exist_ok=True)
    for name in os.listdir(tmp):
        if name.startswith("preamble-"):
            os.remove(os.path.join(tmp, name))
    env = dict(os.environ, HOME=home, TERM="xterm-256color", S25_MODE=mode, S25_OUT=out,
               S25_READY=ready, S25_FILE=os.path.join(project, file), S25_LINE=str(line),
               S25_SCHEDULE=plan, TMPDIR=tmp + "/")
    env.setdefault("LANG", "en_US.UTF-8")
    load = os.getloadavg()
    gui = mode.startswith("gui-")
    master = None
    if gui:
        child = subprocess.Popen([EMACS, "--chdir=" + project, "--geometry=160x50", "-l", PROBE], env=env,
                                 stdin=subprocess.DEVNULL, start_new_session=True).pid
    else:
        child, master = pty.fork()
        if child == 0:
            os.execvpe(EMACS, [EMACS, "-nw", "-l", PROBE], env)
        fcntl.ioctl(master, termios.TIOCSWINSZ, struct.pack("HHHH", 50, 160, 0, 0))

        def drain():
            # Emacs blocks once the pty's buffer is full: read what it draws.
            try:
                with open(os.path.join(outdir, mode + ".screen"), "wb") as screen:
                    while True:
                        data = os.read(master, 65536)
                        if not data:
                            break
                        screen.write(data)
            except OSError:
                pass
        threading.Thread(target=drain, daemon=True).start()
    try:
        wait_for(ready, 300, "the ready file")
        emacs_pid = int(open(ready).read().split()[0])
        cpu_before = None
        if mode.endswith("-idle"):
            cpu_before = wait_quiet(emacs_pid)
        elif mode.endswith("-busy"):
            cpu_before = clangd_cpu(emacs_pid)
        os.kill(emacs_pid, signal.SIGUSR1)
        time.sleep(1.0)
        writes = []
        cpu_after = None
        if gui:
            wait_for(out, items[-1][0] + 120, "the result")
        else:
            start = time.monotonic()
            for seconds, description, _phase in items:
                delay = start + seconds - time.monotonic()
                if delay > 0:
                    time.sleep(delay)
                data = key_bytes(description)
                writes.append(time.time())
                os.write(master or -1, data)
            time.sleep(3)
            cpu_after = clangd_cpu(emacs_pid)
            os.kill(emacs_pid, signal.SIGUSR1)
            wait_for(out, 60, "the result")
        with open(out) as handle:
            result = json.load(handle)
        result["writes"] = writes
        result["load"] = load
        result["phases"] = [phase for _s, _d, phase in items]
        result["keys"] = [description for _s, description, _phase in items]
        if not gui:
            result["clangd_cpu"] = [cpu_before, cpu_after]
        with open(out, "w") as handle:
            json.dump(result, handle)
    finally:
        deadline = time.monotonic() + 20
        while time.monotonic() < deadline:
            try:
                if os.waitpid(child, os.WNOHANG)[0]:
                    break
            except ChildProcessError:
                break
            time.sleep(0.2)
        else:
            os.kill(child, signal.SIGKILL)
    print(f"s25: {mode} written to {out}")


def quantile(values, fraction):
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, int(fraction * len(ordered)))]


def load_mode(outdir, mode):
    with open(os.path.join(outdir, mode + ".json")) as handle:
        result = json.load(handle)
    rows = result["rows"]
    keys = result["keys"]
    if len(rows) != len(keys):
        raise SystemExit(f"s25: {mode}: {len(rows)} commands recorded for {len(keys)} keys")
    for row, key in zip(rows, keys):
        if row[8] != key and not (key == "M-v" and row[8] == "ESC v"):
            raise SystemExit(f"s25: {mode}: key {key!r} was recorded as {row[8]!r}")
    if mode.startswith("gui-"):
        arrivals = [due for due, _fired in result["arrivals"]]
    else:
        arrivals = result["writes"]
    records = []
    shown = None
    collected = []
    for index, row in enumerate(rows):
        # Garbage collection since the previous key was drawn: between the keys
        # (timers, filters) and inside this key's command, hooks and redisplay.
        collected.append((row[6] - (rows[index - 1][6] if index else row[9])) * 1000)
    for index in range(len(rows) - 1, -1, -1):
        pre, command_end, post, done, drawn = rows[index][:5]
        if drawn:
            shown = done
        if shown is None:
            shown = done
        records.append({
            "index": index, "key": keys[index], "phase": result["phases"][index],
            "arrival": arrivals[index], "pre": pre,
            "wait": (pre - arrivals[index]) * 1000, "command": (command_end - pre) * 1000,
            "hooks": (post - command_end) * 1000, "redisplay": (done - post) * 1000,
            "latency": (shown - arrivals[index]) * 1000, "drawn": drawn,
            "gc": collected[index],
            "behind": max(0.0, (rows[index - 1][3] - arrivals[index]) * 1000) if index else 0.0,
        })
    records.reverse()
    return result, records


def report(outdir, modes):
    for mode in modes:
        result, records = load_mode(outdir, mode)
        state = result["state"]
        print(f"## {mode}")
        print(f"load {result['load'][0]:.2f} {result['load'][1]:.2f} {result['load'][2]:.2f}; "
              f"window {state['window']}; focus {' '.join(state['focus'])}; "
              f"clangd CPU s {result.get('clangd_cpu')}")
        print(f"server: {state['server'] or 'none'}")
        gcs = result["rows"][-1][5] - result["rows"][0][5]
        gc_seconds = result["rows"][-1][6] - result["rows"][0][6]
        print(f"garbage collections during the run: {gcs}, {gc_seconds * 1000:.0f} ms")
        print("phase       keys  latency ms: p50   p90   p99   max | >16 >50 >100 | "
              "p50 / p99 / max ms of: wait, command, hooks, redisplay")
        phases = []
        for record in records:
            if record["phase"] not in phases:
                phases.append(record["phase"])
        for phase in phases + ["all"]:
            chosen = [r for r in records if phase in ("all", r["phase"])]
            latency = [r["latency"] for r in chosen]
            parts = []
            for part in ("wait", "command", "hooks", "redisplay"):
                values = [r[part] for r in chosen]
                parts.append(f"{quantile(values, 0.5):.1f}/{quantile(values, 0.99):.1f}/{max(values):.1f}")
            print(f"{phase:10} {len(chosen):5}  {quantile(latency, 0.5):15.1f} {quantile(latency, 0.9):5.1f} "
                  f"{quantile(latency, 0.99):5.1f} {max(latency):5.1f} | "
                  f"{sum(v > 16 for v in latency):3} {sum(v > 50 for v in latency):3} "
                  f"{sum(v > 100 for v in latency):4} | " + "  ".join(parts))
        slow = [r for r in records if r["latency"] > 16]
        print(f"keys over 16 ms: {len(slow)}, of them with a garbage collection of 5 ms or more "
              f"since the key before: {sum(r['gc'] >= 5 for r in slow)}")
        print("slowest keys (latency = wait + command + hooks + redisplay, or more when a "
              "redisplay was skipped):")
        for record in sorted(records, key=lambda r: -r["latency"])[:8]:
            blockers = []
            for kind, start, seconds, name in result["events"]:
                if start < record["pre"] + record["command"] / 1000 and start + seconds > record["arrival"]:
                    blockers.append(f"{kind} {seconds * 1000:.0f} ms {name[:110]}")
            print(f"  #{record['index']} {record['key']} ({record['phase']}): {record['latency']:.1f} = "
                  f"{record['wait']:.1f} + {record['command']:.1f} + {record['hooks']:.1f} + "
                  f"{record['redisplay']:.1f}{'' if record['drawn'] else ' (not drawn)'}"
                  f"; gc {record['gc']:.0f}, behind the key before {record['behind']:.0f}"
                  + ("; " + "; ".join(blockers[:3]) if blockers else ""))
        loads = [name for kind, _start, _seconds, name in result["events"] if kind == "load"]
        print(f"files loaded during the run: {' '.join(loads) or 'none'}")
        print(f"gc: {state.get('gc', '')[:400]}")
        long_events = sorted(result["events"], key=lambda e: -e[2])[:8]
        print("longest timers / filters in the run:")
        for kind, _start, seconds, name in long_events:
            print(f"  {kind} {seconds * 1000:.0f} ms {name[:150]}")
        print()


def hooks(outdir, mode):
    result, _records = load_mode(outdir, mode)
    for name, value in result["state"].items():
        if isinstance(value, list):
            print(f"{name}:")
            for item in value:
                print(f"  {item[:110]}")
        else:
            print(f"{name}: {value}")


if __name__ == "__main__":
    if len(sys.argv) >= 8 and sys.argv[1] == "run":
        run(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5], int(sys.argv[6]), sys.argv[7])
    elif len(sys.argv) >= 4 and sys.argv[1] == "report":
        report(sys.argv[2], sys.argv[3:])
    elif len(sys.argv) == 4 and sys.argv[1] == "hooks":
        hooks(sys.argv[2], sys.argv[3])
    else:
        raise SystemExit(__doc__)
