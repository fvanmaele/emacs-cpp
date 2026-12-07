# 0177 - T-194: the reverter's buffer state survives a major-mode change

- **Date:** 2026-12-07
- **Commits:** the commit naming T-194 (`lisp/emacs-cpp-reverter.el`,
  `test/emacs-cpp-reverter-test.el`)
- **Tier:** 2 (the owner's exception to the risk register's tier 3, D-242)
- **Decisions:** D-242 (O-112 (a))
- **Done when:** (D-242) the ERT test `emacs-cpp-reverter-state-survives-a-mode-change`
  passes unmarked, `make test` passes, a journal entry. **Status:** met.

> Plain English for a reader who does not read Emacs Lisp fluently: a buffer that
> changed its editing mode stopped following its file on disk; now it keeps following.

## What + why
The reverter (D-153) keeps three values per buffer: the project root whose fswatch
reverts it, a flag for a revert done while the buffer was hidden, and the time of a
conflict already answered. A major-mode change (`M-x c++-mode` in a header, `M-x
fundamental-mode`) runs `kill-all-local-variables`, which dropped all three: the buffer
was no longer the reverter's, auto-revert still left it alone (the reverter claims it by
its file name), so it silently stopped following its file, and killing it, the root's
last buffer, left the root's fswatch running (review 0156). The three are now marked
`permanent-local`. The reverter's hooks are global (`find-file-hook`, `kill-buffer-hook`,
`window-buffer-change-functions`), so no buffer-local hook needs the same treatment.

## Concepts (Emacs Lisp) explained
- **`permanent-local`**: a symbol property; `kill-all-local-variables`, which every major
  mode runs first, keeps a buffer-local value whose variable carries it.

## Key files walked
- `lisp/emacs-cpp-reverter.el` - `emacs-cpp-reverter--root`, `--stale`, `--answered`.
- `test/emacs-cpp-reverter-test.el` - the test no longer expected to fail; it also sets
  the stale flag and an answered time and checks both survive.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a mode change never means the buffer left its file (the file name is not
  a mode's to change). **Would break if:** a mode renamed the visited file; then
  `after-set-visited-file-name-hook` adopts the buffer again, as before.
- **Risk:** a buffer-local the reverter adds later must be weighed the same way (D-242's
  case against).

## How to verify
- `make test` on the Mac: 242 tests, 240 as expected, 0 unexpected, 2 skipped.
