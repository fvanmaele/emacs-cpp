# 0150 - S25: input lag while typing, eglot on and off (FAIL on the Mac)

- **Date:** 2026-12-03
- **Commits:** this entry's commit (the spike, no configuration change)
- **Tier:** 3 (spike S25)
- **Decisions:** none; O-98 opened
- **Done when:** (T-166) RESULTS.md with a verdict against RUN.md's criteria, on the Mac
  and on Arch. The Mac is in; Arch is H-43.
- **Tag:** none

> Plain English for an owner who reads Emacs Lisp only in part.

## What + why
The owner asked whether typing lags, above all in C++ buffers with eglot. Nobody had
measured it (0023). S25 types the same 1062 keys into a copy of RMO-drafts and records,
for each key, when it arrived and when Emacs had drawn it.

Result on the Mac, in a terminal with real key bytes: a key takes 7 - 12 ms at the
median with eglot and the same without; eglot's per-key work (change tracking, inlay
hints, semantic tokens, flymake) does not show. Two things do make keys late. Once a
session, the first hover reply that eldoc asks for loads `markdown-mode` and `cc-mode`
to colour the text it shows: 150 - 705 ms during which the keys typed wait. And garbage
collection: 23 - 45 ms each time, every thirtieth key without eglot, three times as
often with it, seven times while clangd indexes. Both have a measured remedy (a 32 MB
threshold: 5 collections a run in place of 107, the slowest 1 % of keys at 23 ms in place
of 45 - 58; both packages loaded beforehand: no key over 63 ms). Changing the
configuration is the owner's ruling (O-98): the threshold was set back to Emacs's
default on purpose (D-038), from a measurement that did not include typing.

The graphical runs are not judged. The harness cannot post keys to another program on
macOS without a system permission, so Emacs plays them to itself from timers; its
window never had focus, and in 6 of 13 runs macOS ran the whole process about three
times slower. A first bisect of those runs blamed semantic tokens and flymake; repeats
refuted it before it reached a ledger.

## Concepts explained
- **Why a key waits:** Emacs has one thread. A key is read only when the command
  before it, its hooks, the redisplay and any timer or process filter that started
  earlier have returned. The spike records each of these per key.
- **pty:** a pseudo-terminal; the driver holds one end and `emacs -nw` the other, so a
  byte written is a key typed. Emacs then knows input is pending and gives up
  interruptible work, as with a person typing; keys Emacs gives itself do not do that.
- **Garbage collection threshold:** Emacs collects after `gc-cons-threshold` bytes of
  new objects (or a tenth of the heap). A collection's length follows the live heap,
  not the garbage, so a larger threshold makes pauses rarer, hardly longer (23 - 55 ms
  at 32 MB against 23 - 45 ms).
- **`debug-on-event`:** SIGUSR2 enters the debugger by default; the harness signals
  with SIGUSR1.

## Key files walked
- `spikes/s25-input-lag/s25-probe.el` - the recorder: `s25--pre`, `s25--post` around
  each command; `s25--timed` around timers and jsonrpc receives.
- `spikes/s25-input-lag/s25.py` - `schedule` (the keys), `run` (pty or graphical),
  `report`.
- `spikes/s25-input-lag/setup.sh` - the project copy and the HOME.
- `spikes/s25-input-lag/RESULTS.md`, `report.txt`, `hooks.txt`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the terminal's numbers stand for the graphical Emacs the owner types
  into, apart from drawing. **Would break if:** drawing with eglot's overlays costs
  more in a window; the fast graphical runs say no (about 7 ms either way), but they
  are unfocused runs. H-43 step 6.
- **Assumed:** a machine at load 2 - 6 does not change which keys are late. **Would
  break if:** the collections are shorter on an idle machine or on Arch; then (a)'s
  gain shrinks. H-43 step 4.
- **Assumed:** one file of 665 lines in a 19-source project stands for the owner's
  editing. **Would break if:** a file of several thousand lines, or deal.II's headers,
  make per-key work (tree-sitter, inlay hints) show.
- **Not measured:** completion popups (corfu is manual), the minibuffer, Python buffers,
  latency beyond Emacs's redisplay (terminal emulator, compositor, screen).
- **Risk:** the two remedies were each measured in one run.

## How to verify
`sh spikes/s25-input-lag/run.sh` on an idle machine; compare the `all` and `insert`
lines with RESULTS.md. A variant: `S25_EVAL='(setq gc-cons-threshold (* 32 1024 1024))'
S25_LOGS=/tmp/s25-gc sh spikes/s25-input-lag/run.sh tty-idle`.

## Standard feedback
- Helped: rule on grounded findings: the bisect was repeated before being recorded and
  did not hold.
- Hurt: none.
