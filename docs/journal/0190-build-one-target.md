# 0190 - Build one CMake target: `C-c p c b` (T-254)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2
- **Decisions:** D-272 (O-141 (a): the picker on `C-c p c b`), D-056 (targets from
  CMake's file API), D-035 (build commands run from the root over the preset's build
  directory)
- **Done when:** `C-c p c b` offers the active preset's targets from the file API with
  their types, the last pick first; RET runs `cmake --build DIR --target NAME` in a
  compilation buffer from the project root, the project's buffers saved first as
  `C-c p c c` saves them; the refusals of 8.1 (no preset, no build directory, no file API
  reply: configure with `C-c p c o`; a multi-config generator); ERT cases on
  `test/fixtures/file-api` (candidates, annotation, command string, last pick first); one
  target built in a walkthrough copy; README, MANUAL and CHEATSHEET lines; `make test`.
- **Disk:** nothing in the repository; the check's walkthrough copy, built, is 6268 KB in
  the session's scratchpad (`du -sk`).

> Plain English for someone who does not read Emacs Lisp fluently.

## What + why
`C-c p c c` builds the whole preset. Building one target meant typing `--target NAME`
at its prompt from memory (DESIGN's feature map: "no target picker UI"). The target list
was already read from CMake's file API for the debug presets and the CTest commands
(`emacs-cpp-presets-targets`, D-056). `C-c p c b` now asks for one of those targets by
name, shows each one's type beside it, and builds only that one. `C-c p c c` and the tool
bar's Build button are unchanged: they still build everything (option (b), a remembered
"current target", was not taken).

## Concepts (Emacs Lisp) explained
- **A completion table as a function.** `completing-read` accepts a function instead of
  a list. Called with the action `metadata`, it returns properties of the candidates; an
  `annotation-function` there gives the text shown beside each one (here the type,
  `executable`, `static library`). Every other action is passed on to
  `complete-with-action` over the plain list of names.
- **History and default.** The prompt's history variable
  (`emacs-cpp-presets--target-history`) holds the names picked before, the last first. The
  first of them that is still a target is the default, which vertico shows first, so RET
  on an empty prompt builds the same target again.
- **Saving first.** `save-some-buffers` with a predicate saves only the buffers whose
  file is under the project root, as projectile's `C-c p c c` does. `compile` then asks
  about other changed buffers as usual. `file-in-directory-p` compares true names, so a
  file opened through a link to the project counts as inside it.

## Key files walked
- `lisp/emacs-cpp-presets.el` - `emacs-cpp-presets-read-target` (the prompt),
  `emacs-cpp-presets-build-target-command` (the command text),
  `emacs-cpp-presets-build-target` (the command on the key).
- `lisp/init-project.el` - the key in `projectile-command-map`, beside `c n`, `c f`, `c F`.
- `test/emacs-cpp-presets-test.el` - `emacs-cpp-presets-build-target`: the refusal and its
  query file, the candidates in the file API's order, their annotations, the default from
  the history, the command run from the root, the save predicate, a reply without targets.
- `test/init-project-test.el` - `init-project-build-target-key`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** every target the file API lists can be built with `--target`. **Would
  break if:** a listed target has no build rule (an interface library without sources is
  the candidate; UNVERIFIED whether CMake lists one). cmake then fails in the
  compilation buffer, loudly. **DESIGN bet:** D-272.
- **Assumed:** the multi-config refusal of `emacs-cpp-presets-targets` holds here too.
  **Would break if:** a multi-config preset gets supported; the command would then need
  `--config`. **DESIGN bet:** D-056.

## How to verify
- `make test`: the two new tests pass.
- Done 2026-12-08 on the Mac, in a fresh W-3 walkthrough copy
  (`scripts/walkthrough-copy.sh W-3`), keys sent through `emacsclient`:
  - `C-c p c o`, `RET` configured the preset.
  - `C-c p c b` offered `shapes` (static library), `shapes-demo`, `test_area` and
    `test_perimeter` (executables).
  - `shapes-demo` then `RET` ran `cmake --build build/debug --target shapes-demo` from the
    root: 6 steps, 1.15 s; `test_area` was not built.
  - A second `C-c p c b` showed `shapes-demo` first.
