# 0195 - eglot's code-action menu can miss a quickfix: reproduced, reported (T-266)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 1 (a measured result and a report; no code)
- **Decisions:** none new; D-068 (eglot's diagnostics), D-094 (clang-tidy through clangd)
- **Done when:** reproduced by hand in a copy or withdrawn; if it holds, a report drafted
  for Emacs's eglot, which the owner sends (TASKS T-266). Reproduced with keys sent
  through the command loop, not typed by hand; the cause is read from eglot's source.
- **Disk:** nothing in the repository; `src/repro.cc` in a W-2 copy in the scratchpad.

> Plain English for someone who does not read Emacs Lisp fluently.

## What + why
W-2 job 4 asks `C-c l a` on `NULL` for clang-tidy's "use nullptr" fix. In the rehearsal
(journal 0189, F6) the menu lacked it until point left `NULL` and came back.

Emacs's eglot (1.24.31 in Emacs 31.1) asks the server for the code actions at point
whenever point arrives somewhere, to show a hint, and keeps the answer on an overlay.
`C-c l a` (`eglot-code-actions`) reuses that answer, without asking again, when the
overlay covers the same text. If point arrived on `NULL` before clangd had published its
diagnostics, the kept answer has no quickfix: clangd attaches a fix to a code-action
answer only for the diagnostics the request carries. The diagnostic arrives a moment
later, but nothing renews the kept answer until point moves.

In a W-2 copy, `src/main.cc` opened afresh and point moved onto `NULL` by commands:
the kept answer (three actions: expand the macro, extract, swap) was made in the same
half second the diagnostic arrived, and `C-c l a` five seconds later offered those three.
Asked fresh for the same range, clangd answered with "change 'NULL' to 'nullptr'" first;
after point left and came back, `C-c l a` offered it as the default. A four-include file
showed the same in 3 of 3 runs; with `<cstddef>` alone clangd's diagnostics came first
and the fault did not show.

When the kept answer holds exactly one action, `C-c l a` runs it without asking (eglot's
`shortcut`), so the key can run an action other than the fix the diagnostic names.

No config change: the fault is in Emacs's eglot, not a package this repository patches.
The report is `docs/upstream/eglot-code-action-suggestion-stale.md`; sending it is H-60.
W-2 job 4 now says to move point off `NULL` and back if the menu lacks the fix.

## Concepts (Emacs Lisp) explained
- **eldoc.** Emacs's way of showing information about the thing at point in the echo
  area after a short pause; eglot hooks its code-action hint into it.
- **An overlay as a cache.** An overlay marks a stretch of text and can carry values;
  eglot stores the code actions on one and compares its start and end with the range
  `C-c l a` would ask about.

## Key files walked
- Emacs's `lisp/progmodes/eglot.el` (1.24.31): `eglot-code-actions` (its `shortcut`),
  `eglot-code-action-suggestion`, `eglot--code-action-bounds`,
  `eglot--code-action-params` (the request's `context.diagnostics`).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a person moving point with the keyboard triggers the same eldoc request
  as queued keys. **Would break if:** eldoc's timing differs by hand; the race window
  (point on `NULL` before the diagnostics) would still exist. UNVERIFIED by hand.
- **Assumed:** the walk meets this only right after a file opens or is reparsed.
  **Would break if:** the owner reaches `NULL` during a reparse; job 4 now names the way
  out.

## How to verify
- Open a file whose first parse takes about a second, move point onto `NULL` at once,
  wait for the "Use nullptr" diagnostic, `C-c l a`: the fix is missing. Move away and
  back, `C-c l a`: it is offered first.
