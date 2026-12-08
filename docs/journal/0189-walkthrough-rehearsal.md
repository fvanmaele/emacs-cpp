# 0189 - Walkthroughs W-1 - W-5 rehearsed (T-253): 19 findings

- **Date:** 2026-12-08
- **Commits:** this entry's commit (docs only: rows, the W table's statuses, O-137 - O-140)
- **Tier:** 1 (a measurement; no code changed)
- **Decisions:** D-271 (where copies live), D-191 (the reverter's question), D-094, D-097
- **Done when:** T-253: each job run in a graphical Emacs on its group's copy (keys
  through `emacsclient`, results read back), each finding a row the walk waits on, each W
  row's status `ready` or `waits on T-nnn`; a group with no open row gets its H-n.
- **Disk:** the copies and their logs: 99260 KB in the session's scratchpad
  (`du -sk .../scratchpad/rehearse`), nothing in the repository.

> Plain English: before the owner tries each group of features by hand, the session ran
> every step itself on the same kind of throwaway copy, the way a person would press the
> keys. Each thing that did not behave as the step says became a task row. No group is
> ready yet: every one waits on at least the corrected step texts.

## What + why
The standard's rule 38 has the session rehearse every job before the owner walks it. Each
group got a fresh copy (`scripts/walkthrough-copy.sh W-n DIR`, DIR in the scratchpad) and
its own Emacs (`start.sh`, server `walk-W-n`). Keys went in through `emacsclient --eval`:
first as keyboard macros, which hung when a prompt read outside the minibuffer, then queued
into `unread-command-events` one prompt at a time, the state read back between them
(window, prompt, candidates, messages, files, git).

Results per group:
- W-1: all jobs pass but job 14 (F2); job 17 checked by its settings.
- W-2: jobs 1 - 12 run; findings F5 - F17.
- W-3: jobs 1 - 17 pass on their commands; four job texts corrected (F5).
- W-4: jobs 1 - 4 and 6 - 8 pass; job 5 fails (F18 - F20); job 9 fails on F9.
- W-5: jobs 1 - 6 and 8 pass; job 7 checked by its bindings only (it opens Preview and
  the browser on the owner's screen).

A tool bar press or a click ran its command instead; those jobs are UNVERIFIED by hand.
The copies' Emacs frames never had focus, so the reverter's question (asked on focus,
D-191) was asked by calling `emacs-cpp-reverter--ask-one`, as the focus would.

## Findings
| id | where | what | row |
|----|-------|------|-----|
| F1 | every copy | `custom.el` has no lexical-binding cookie: `*Warnings*` at startup | T-259 |
| F2 | W-1.14, all | `/tmp` and `/private/tmp` mixed: "are the same file", a breadcrumb `project/./././...` | T-260, O-137 |
| F5 | W-2, W-3, W-4 | job texts that differ from what the keys do (listed in T-259) | T-259 |
| F6 | W-2.4 | the quickfix offered only after point moved (UNVERIFIED by hand) | T-266 |
| F7 | W-2.6 | `C-c l T` leaves inserted braces unformatted (no `-format`) | T-261 |
| F8 | W-2.10 | `M-;` adds an end-of-line comment; the docs say it comments the line | T-262 |
| F9 | W-2.11, W-4.9 | `emacs-cpp-namespace-program` follows HOME: `make doctor` 1 FAIL | T-263 |
| F10 | W-2.11 | `C-c l N`'s file pattern misses the database's spelling of a linked root | T-264 |
| F11 | W-2.12 | `C-c l M`'s message names the new source as `../../../tmp/...` | T-264 |
| F12 | W-2.12 | an unqualified class name writes two empty files and says "Moved" | T-265 |
| F13 | W-2.12 | To header equal to From header is accepted: the header is emptied | T-265 |
| F14 | W-2.12 | `RET` on a new name takes a matching file (`rect.h` -> `rectangle.h`) | T-269, O-139 |
| F15 | W-2.12 | clang-move compares true names: `/tmp/...` paths move nothing | T-264 |
| F16 | W-2.12 | new files in clang-move's default style, not `.clang-format` | T-265 |
| F17 | W-2.12 | a whole-file move empties the old header, no include: 3 files break | T-265, O-138 |
| F18 | W-4.5 | after `d` and quitting ediff the question comes again (`window-live-p` error) | T-267 |
| F19 | W-4.5 | first attempt: the unsaved edit gone, buffer reloaded (cause not found) | T-267 |
| F20 | W-4.5 | after `C-/` the buffer holds the other branch's text, nothing reloads it | T-267 |
| F21 | W-4.5 | auto-save files in the project, untracked in magit | T-268, O-140 |

F3 and F4 were withdrawn during the rehearsal: the session's own helper had shadowed
Emacs's `walk-windows`, and `emacsclient` started from the repository made treemacs show
it. Neither is the config's.

## Concepts explained
- **Keys queued against a prompt.** Vertico computes candidates only when no input is
  pending; keys queued in one batch (`shapes-demo RET`) can take the candidate list from
  before the typed text. The rehearsal therefore typed a prompt's text, waited, then sent
  `RET`. A person typing does not meet this.
- **clang-move's whole-file move.** When every declaration of the old header moves,
  clang-move moves the files instead of the declarations (`Move.cpp` 924 - 929) and
  writes no include into the emptied header, whatever `-old_depend_on_new` says.

## Key files walked
- `lisp/emacs-cpp-refactor.el` - `emacs-cpp-refactor-move` (prompts, paths, message).
- `lisp/emacs-cpp-reverter.el` - `emacs-cpp-reverter--ask-one` (load / keep / diff).
- `packaging/clangd-index-nav/src/llvm-project-23.1.7.src/clang-tools-extra/clang-move/Move.cpp`
  - `MakeAbsolutePath` (true names of the file, not of the argument), the whole-file case.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** keys queued through `unread-command-events` behave as typed keys.
  **Would break if:** a command reads input differently when keys are pending (vertico
  does, see above); each such result was rerun one prompt at a time.
- **Assumed:** the reverter asked by a direct call behaves as when asked on focus.
  **Would break if:** the focus path differs (F18 and F19 are marked UNVERIFIED by hand).

## How to verify
- `sh scripts/walkthrough-copy.sh W-4 DIR`, `sh DIR/start.sh`, then W-4 job 5 by hand.
- `HOME=DIR/home make doctor` - the `change-namespace` line FAILs until T-263.
