# S25 - input lag while typing, eglot on and off

## Risk
Owner 2026-12-03: "Verify input lag, especially in eglot mode with C++ files". Typing
lag was never measured (journal 0023: "Not measured: typing lag (the owner reports
none)"). Since then every C++ buffer got eglot with inlay hints, flymake, breadcrumb,
diff-hl, the tool bar, the fswatch readers and the reverter. A key waits for whatever
Emacs's one thread is doing: a command's change hooks, `post-command-hook`, redisplay,
and any timer or process filter (clangd's replies) that started before the key arrived.

## Prior art (searches in DESIGN 1, 2026-12-03)
- typometer (its README read on GitHub): posts synthetic key presses and reads the
  screen back; covers the whole chain to the pixels. Needs the Accessibility and Screen
  Recording permissions on macOS (UNVERIFIED: its README names none; macOS asks them of
  any program that posts keys and reads the screen) and a Java runtime; not used here.
- "Typing with pleasure" (typometer's author, 2015): Emacs on Linux 7.5 - 46.3 ms,
  mean 20.3 ms, keyboard and screen included.
- kinX `measure-emacs` (R): a keyboard LED set from Emacs Lisp at each insertion;
  hardware.
- Advice on eglot's own lag (two blog posts, the eglot manual 8.1): on-type formatting
  (off here, D-065), the JSON event log (off here, `eglot-events-buffer-config` size 0),
  inlay hints (on here, eglot's default).

## Method (spike code, never promoted)
`setup.sh` copies a project's committed files (default RMO-drafts at HEAD, preset
`port-debug`, 19 sources including deal.II) to `TMPDIR/s25-work/project` with its
compile database rewritten, as its own git repository, and makes a HOME holding the two
symlinks, the patched clangd's path, the owner's font on the Mac, the user's clangd
configuration and a copy of the native-code cache. The owner's tree is only read.

`s25.py run MODE` starts the shipped configuration with `s25-probe.el` loaded, which
opens `src/main_positive.cc` (665 lines), puts point at the end of line 307 and records
per command: start of `pre-command-hook`, end of the command, end of
`post-command-hook`, return of the redisplay after it; and every timer or jsonrpc filter
call over 2 ms, and the seconds spent in garbage collection. The same 1062 keys every
run:
- insert: 12 statements (686 keys, RET between them), 50 - 90 ms a key, every 15th key
  after a pause of 0.52 - 2.5 s (eglot sends changes after 0.5 s idle, so its replies
  arrive among the next keys);
- delete: 60 DEL; line-down / line-up: 150 `C-n`, 150 `C-p` at 30 a second (key
  repeat); page: 8 `C-v`, 8 `M-v`.

Modes:
- `tty-*`: `emacs -nw` in a pty, 160 x 50; the driver writes each key's bytes and notes
  the time of the write. Real input: Emacs sees it pending and gives up what it gives
  up for a key. Latency = write to the return of the redisplay that drew the key.
- `gui-*`: a graphical Emacs plays the schedule from its own timers; a key's arrival is
  its scheduled time. Work a real key would interrupt runs to its end here, so the wait
  is an upper bound. Latency ends when Emacs's redisplay returns, not at the pixels.
- `*-off`: no eglot. `*-idle`: typing starts once clangd has been quiet for 9 s.
  One signal (SIGUSR1) starts the recording, a second ends it.
  `*-busy`: the copy's index removed, typing starts when the server is connected.

## Pass criteria (written before the runs; the session's proposal, owner to confirm)
Limits: 16 ms is one frame at 60 Hz; 50 ms the upper end of what typometer's author
measured for editors people call responsive; 100 ms the usual limit for "instant".
1. Typing with eglot, clangd idle (`tty-idle`, `gui-idle`; insert and delete): p50 <=
   16 ms, p99 <= 50 ms, no key over 100 ms.
2. eglot's share: the p50 of `*-idle` is within 5 ms of `*-off` (insert and delete).
3. Motion with eglot, clangd idle (line-down, line-up, page): p99 <= 50 ms, no key over
   100 ms.
4. Recorded, not judged: `*-busy` (the machine's cores are clangd's then).
The verdict binds on Arch (D-057); the Mac's numbers are recorded against the same
limits.

## Run
`sh spikes/s25-input-lag/run.sh` (the three `tty-*` modes), then
`sh spikes/s25-input-lag/run.sh gui-off gui-idle gui-busy` (a window opens three times:
keep the hands off the keyboard until it closes). Idle machine. Logs: `logs/MODE.json`.

Options (environment): `S25_EVAL`, one Lisp form evaluated in the buffer before the keys
(a variant); `S25_KEYS`, only the first N keys; `S25_PROFILE`, a file for a CPU profile;
`variants.sh` runs several short variants; `repeat.sh NAME MODE COUNT` one mode
several times.

## Hand back
`RESULTS.md` with a Verdict line.
