# S25 - input lag while typing, eglot on and off: results

Verdict: FAIL (2026-12-03, session, the Mac; recorded there, binding on Arch, D-057):
criterion 1 fails on two causes, neither of them eglot's per-key work. Criterion 2
(eglot's share at the median) passes. Graphical runs not judged: the harness's window
was never focused and macOS slowed the whole process in most runs. The two causes and
their measured remedies go to the owner as O-98.

Environment: MacBook Pro M3 Pro, macOS 27.2.1, Emacs 31.1 (NS), load average 2.2 - 5.8
during the runs (the owner's Emacs and two clangd of theirs running; not idle), patched
clangd pkgrel 5. Project: a copy of RMO-drafts at HEAD (branch `port/refactor`), preset
`port-debug`, 19 sources; file `src/main_positive.cc`, 665 lines. 1062 keys a run.

## Terminal runs (real key bytes; write to the redisplay that drew the key), ms

| run | keys | p50 | p90 | p99 | max | over 16 | over 50 | over 100 | collections |
|---|---|---|---|---|---|---|---|---|---|
| `tty-off` | all | 8.5 | 14.4 | 51.0 | 65.6 | 72 | 11 | 0 | 34, 1222 ms |
| `tty-idle` run 1 | all | 9.3 | 20.0 | 57.5 | 434.1 | 231 | 24 | 5 | 107, 2923 ms |
| `tty-idle` run 2 | all | 7.3 | 15.4 | 49.7 | 121.2 | 95 | 9 | 1 | 106, 2625 ms |
| `tty-idle` run 3 | all | 7.5 | 15.3 | 44.9 | 144.3 | 95 | 7 | 1 | 107, 2597 ms |
| `tty-busy` | all | 7.3 | 18.6 | 55.6 | 305.9 | 165 | 14 | 4 | 233, 5519 ms |
| `tty-idle`, threshold 32 MB | all | 6.3 | 12.5 | 23.4 | 114.9 | 51 | 1 | 1 | 5, 115 ms |
| `tty-idle`, 32 MB + preload | all | 7.9 | 16.4 | 24.3 | 62.7 | 114 | 1 | 0 | 5, 147 ms |

Insert phase alone (686 keys), p50 / p99 / max: `tty-off` 11.2 / 52.7 / 65.6;
`tty-idle` 11.8 / 63.6 / 434.1 (run 1), 8.3 / 50.6 / 121.2 (run 2), 7.9 / 48.5 / 144.3
(run 3); 32 MB + preload 8.8 / 27.3 / 43.1. Line motion with eglot idle: p99 13.8 - 48.3,
max 52.7. Every phase and the slowest keys: `report.txt` (run 1 of `tty-idle` and
`tty-busy` were taken before the probe named replies and loaded files; `report.txt`
holds run 2 as `tty-idle`).

Where a median key's time goes (`tty-idle` run 2): wait 0.4, command with change hooks
0.7, `post-command-hook` 0.6, redisplay 4.9 ms. What runs per key: `hooks.txt`.

## Against the criteria
1. FAIL. p50 7.3 - 9.3 ms (limit 16): holds. Insert p99 48.5 - 63.6 ms (limit 50): over
   in two runs of three. Keys over 100 ms: 5, 1, 1 (limit none).
2. PASS. Insert p50 with eglot 7.9 - 11.8 ms, without 11.2 ms (a dry run without eglot:
   6.2 ms; the spread between runs is the machine's load, larger than eglot's share).
3. Line motion PASS (p99 under 50, max 52.7 in one run of three: one collection). Pages
   (16 keys a run): max 63.1, 50.0, 27.2 ms; one key over 50 in run 1, a collection.
4. Recorded: `tty-busy` p50 7.3, p99 55.6, max 305.9 ms.

## The two causes
- **First hover reply, once a session.** eldoc asks `textDocument/hover` after 0.5 s
  idle; rendering the first reply loads `markdown-mode` and, for the C++ code block in
  it, `cc-mode` (12 files). The receive took 475, 150, 705 (graphical) ms; the 2 - 6 keys
  typed meanwhile waited up to 434 ms. Later hover replies: 17 - 48 ms (terminal). With
  both packages loaded before the keys: no key over 63 ms, no file loaded but
  `yank-media`.
- **Garbage collection.** 23 - 45 ms a collection here; at Emacs's default threshold
  (800 kB, or a tenth of the heap) one every 30 keys without eglot (34 a run), three
  times as many with it (106), seven times while clangd indexes (233). Of the keys over
  16 ms a quarter to a half follow one, and every key between 40 and 66 ms looked at
  did. With `gc-cons-threshold` 32 MB: 5 collections a run, 23 - 55 ms each, p99 45 - 58
  -> 23 - 24 ms. D-038 restored the default after startup because a larger one "gained
  nothing measurable on a large language-server reply"; typing was not measured then.
- Not a cause: eglot's change tracking, inlay hints, semantic tokens, flymake. In
  `tty-busy` breadcrumb's imenu request blocked its own timer up to 1.5 s without
  delaying a key (eglot cancels such a request on input).

## Graphical runs (not judged)
The window the harness opens does not take focus (`frame-focus-state` nil). The keys
come from Emacs's own timers, which fired a median 9 - 13 ms late even without eglot
(`gui-off` wait p50 11.9 ms), and in 6 of 13 runs with eglot the whole process ran about
three times slower, collections included (65 - 80 ms each; p50 70 - 143 ms). A first
bisect blamed semantic tokens and flymake (`variants-run1.txt`); repeats did not hold:
the unchanged configuration ran fast twice (p50 18.6, 17.8 ms), flymake off slow once
(70.3 ms). Cause not established (App Nap or efficiency cores for a background window,
UNVERIFIED). The profile of one slow run (`profile-gui-idle.txt`): 64 % inside C
redisplay, 13 % collection.
Usable from the fast runs: command + hooks + redisplay per key, p50 about 7 ms with
eglot (0.5 + 0.7 + 5.5) and 7.3 ms without (0.2 + 0.8 + 6.3): no eglot share in
drawing either. A focused run is the owner's (H-43).

## Decision
None here: O-98 (DESIGN open questions).

## Gotchas
- SIGUSR2 enters Emacs's debugger (`debug-on-event`); the harness uses SIGUSR1 twice.
- `ps -o comm=` is cut to 16 characters on the Mac: clangd was never seen as quiet
  until the reader used `command=`.
- A file visited from `-l` is hidden by the startup screen, and `eglot-ensure` waits for
  a command: a graphical Emacs nobody types into never starts the server.
- Emacs 31.1 (NS) crashed twice (SIGSEGV in `font_find_for_lface` under
  `char-displayable-p`, eglot's load) when the probe called `set-frame-size` right
  before visiting the file; with `--geometry` it did not. Not reproduced outside the
  probe (eglot loaded by hand in the same HOME: no crash). Not pursued.
- One variant run ended with "clangd not quiet within 1200 s"; not looked into.
- Self-injected keys never count as pending input: work Emacs gives up for a real key
  runs to its end. Only the terminal mode shows what a typist gets.

## With D-221 (2026-12-03, O-98 ruled (e), T-167)
The configuration as shipped after D-221, `repeat.sh d221 tty-idle 3`
(`report-d221.txt`), load 2.2 - 3.7:

| run | p50 | p90 | p99 | max | over 50 | over 100 | collections | insert p99 |
|---|---|---|---|---|---|---|---|---|
| 1 | 8.4 | 17.8 | 30.4 | 67.8 | 2 | 0 | 6, 235 ms | 30.4 |
| 2 | 8.7 | 17.4 | 28.0 | 59.2 | 2 | 0 | 6, 250 ms | 29.1 |
| 3 | 8.5 | 17.3 | 26.3 | 61.4 | 1 | 0 | 6, 239 ms | 27.3 |

No file loaded during a run but `yank-media`. Criterion 1's limits hold in all three on
the Mac (recorded); the verdict above stands for the configuration it measured, and
the binding runs are Arch's (H-43).

## Follow-ups
T-167 (D-221, built); H-43 (Arch, and a focused graphical run).
