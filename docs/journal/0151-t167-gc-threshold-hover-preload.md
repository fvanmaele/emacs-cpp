# 0151 - T-167: collections every 32 MB, hover's packages loaded ahead

- **Date:** 2026-12-03
- **Commits:** this entry's commit
- **Tier:** 2 (after spike S25, 0150)
- **Decisions:** D-221 (O-98 (e)), superseding D-038's default after startup
- **Done when:** (O-98 (e), ruled 2026-12-03) S25 `tty-idle` with no key over 100 ms and
  insert p99 <= 50 ms in three runs of three, on the Mac and on Arch; startup within
  D-057's budget on Arch; `make test` passes. The Mac holds; Arch is H-43.
- **Tag:** none

> Plain English for an owner who reads Emacs Lisp only in part.

## What + why
S25 (0150) found two reasons a key is drawn late, neither of them eglot's own work per
key. Both are removed here, as the owner ruled.

Emacs pauses to collect unused memory after a set amount of new allocation. The amount
was Emacs's default (800 kB, in practice about 2 MB here), so a pause of 23 - 45 ms came
every thirtieth key, three times as often in a C++ buffer with eglot. It is now 32 MB:
6 pauses in a run of 1062 keys in place of 107. A pause is not longer for it, because
its length follows what is kept, not what is thrown away.

The first time clangd answers eldoc's question "what is under the cursor", eglot
formats the answer as Markdown, and the code in it as C++, which loaded two packages
(`markdown-mode`, `cc-mode`) while the keys typed waited, up to 0.4 s. Both are now
loaded at the first idle moment after eglot takes a buffer, typically right after the
file opens.

The Mac's three runs: the slowest 1 % of keys at 26 - 30 ms (before 45 - 58), the
slowest key 59 - 68 ms (before 121 - 434).

## Concepts (Emacs Lisp) explained
- **`emacs-startup-hook` at depth 100:** runs last once startup is over; startup
  itself keeps its 64 MB (D-038's first half, unchanged).
- **Idle timer:** `run-with-idle-timer 0.1 nil f` calls `f` once Emacs has waited
  0.1 s for input. One timer loads every feature asked for until then.
- **`eglot-managed-mode-hook`:** runs when eglot starts and when it stops managing a
  buffer; the functions check `eglot-managed-p`.
- **`featurep`:** whether a package is loaded; a loaded one schedules nothing.

## Key files walked
- `early-init.el` - `emacs-cpp-gc-cons-threshold`, `emacs-cpp-gc-after-startup`.
- `lisp/init-lsp.el` - `emacs-cpp-lsp-preload` (any module may ask for a feature),
  `emacs-cpp-lsp-preload-markup`.
- `lisp/init-cpp.el` - `emacs-cpp-cpp-preload-hover` (`cc-mode`, C++ buffers only).
- `test/init-lsp-test.el` - `init-lsp-gc-threshold-after-startup`, `init-lsp-preload`,
  `init-lsp-preload-hooks`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** Emacs is idle for 0.1 s between a file's opening and the first key.
  **Would break if:** the owner types at once; those keys wait for the load, as
  before, but at a moment they chose less often. **DESIGN bet:** D-221.
- **Assumed:** a collection after 32 MB is no longer than one after 2 MB. Measured on
  the Mac: 39 - 42 ms a collection (235 - 250 ms over 6) against 24 - 27 ms; one of 55 ms
  in S25. So somewhat longer, far rarer. **Would break if:** Arch shows pauses over
  100 ms; H-43 step 4.
- **Risk (accepted, D-221):** up to 32 MB more memory in use between collections.
- **Assumed:** `M-o`'s own 64 MB binding (init-go-to-anything.el) still holds; it is
  above 32 MB and its test passes.
- **Not measured:** the graphical Emacs with focus; Python buffers.

## How to verify
`make test` (209 tests, 2 skipped on the Mac); `sh spikes/s25-input-lag/repeat.sh d221
tty-idle 3`: `garbage collections during the run: 6`, the `insert` line's p99 under 50,
its max under 100, `files loaded during the run: yank-media.elc`. In Emacs: `C-h v
gc-cons-threshold` shows 33554432.
