# 0158 - T-210: `parsing` in the mode line while clangd parses the buffer

- **Date:** 2026-12-05
- **Commits:** the commit naming T-210
- **Tier:** 2
- **Decisions:** D-232 (O-103 (a)); DESIGN 7.3
- **Done when:** (agreed with the plan of 2026-12-05 (3)) clangd started by the config is
  asked for its file status; a C++ buffer's eglot mode-line part shows `parsing` while
  clangd's last state for its file is not "idle" and nothing extra at "idle"; ERT tests
  for the contact, the handler and the mode line; a batch run on S27's copy of
  RMO-drafts shows `parsing` during `metric.h`'s parse and not after; `make test` passes.

> Plain English for a reader who does not read Emacs Lisp fluently: how clangd tells
> Emacs that a file is still being parsed, and where the word appears.

## What + why
S27 showed that a header can answer from an older parse while clangd builds a new one,
8 - 20 s on RMO. The owner asked for a sign, as CLion shows, that a parse is not done.
clangd has one: asked at startup, it sends a notification each time a file's parse moves
on ("parsing includes", ..., "idle"). The config now asks for it, keeps the last state in
the file's buffer, and shows `parsing` in eglot's part of the mode line
(`[eglot:project/parsing]`) until clangd says "idle".

## Concepts (Emacs Lisp) explained
- **`cl-defmethod` on `eglot-handle-notification`**: eglot calls this generic function for
  every notification a server sends; a method specialized with `(eql <method name>)` runs
  for that one notification.
- **`(:eval FORM)` in a mode line**: a mode-line construct whose text is FORM's value at
  each redisplay; the symbol holding it is marked `risky-local-variable` so Emacs agrees
  to evaluate it.
- **`format-mode-line` in batch**: with no frame it returns "" for everything, so the
  test checks the function the construct calls, not the drawn text.

## Key files walked
- `lisp/emacs-cpp-presets.el` - `emacs-cpp-presets-clangd-contact` appends
  `:initializationOptions (:clangdFileStatus t)` to clangd's command.
- `lisp/init-lsp.el` - `emacs-cpp-lsp-file-status` (the handler's work),
  `emacs-cpp-lsp-parse-sign` (the word), eglot's form adds the method and the mode-line
  part.
- `test/init-lsp-test.el` - `init-lsp-parse-sign-from-clangd-file-status`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** every clangd the config starts honours `clangdFileStatus` (stock 23.1.6 and
  the patched 23.1.5 read it in `ClangdLSPServer.cpp`). **Would break if:** a clangd
  drops the extension; the sign then never shows, nothing else breaks. **DESIGN bet:**
  D-232.
- **Assumed:** the sign is seen in the mode line. **Would break if:** a theme or the
  owner's mode line hides `mode-line-misc-info`, where eglot's part lives. **DESIGN
  bet:** D-232 (not the header line).
- **Risk:** "idle" after a parse with a guessed command and nothing during clangd's 5 s
  wait for a header's includer (DESIGN 7.3, gaps).

## How to verify
`make test` (`init-lsp-parse-sign-from-clangd-file-status`, the contact tests). The batch
run (session's scratch directory) on S27's copy, the file opened first, the state sampled
every 0.1 s:
- `src/s26_sites.cc`, patched clangd: `parsing` 0.8 - 12.9 s, then nothing.
- `metric.h`, patched clangd: nothing to 5.9 s (the includer wait), `parsing` 5.9 -
  6.5 s (the guessed parse), then nothing.
- `metric.h`, S27's prototype (T-203's reparse): `parsing` 5.8 - 6.3 s, nothing 1.2 s,
  `parsing` 7.5 - 22.2 s (the second parse), then nothing.
In a graphical Emacs: open a source of RMO-drafts; eglot's part of the mode line should
read `[eglot:RMO-drafts/parsing]` until the parse is done (UNVERIFIED: batch draws no
mode line).
