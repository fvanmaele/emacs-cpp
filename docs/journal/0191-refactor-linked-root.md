# 0191 - Refactor commands under a linked root (T-264); a crash it uncovered (T-273)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2
- **Decisions:** D-277 (paths in the spelling each tool compares), D-266 (CMake's
  spelling of a linked root), D-094, D-097
- **Done when:** both commands pass each path in the spelling its tool compares, ERT
  cases with a linked root, W-2 jobs 11 and 12 rehearsed again (TASKS T-264).
  Reached but for job 11, which crashed the tool (T-273); T-264 waits on it.
- **Disk:** nothing in the repository; the rehearsal ran on a W-2 copy in the session's
  scratchpad.

> Plain English for someone who does not read Emacs Lisp fluently.

## What + why
On the Mac, `/tmp` is a link to `/private/tmp`. A project reached through such a link has
several spellings: Emacs's buffers keep the one they were opened under, projectile names
the root by its true name, and CMake writes `/tmp` into the compile database (D-266). The
rehearsal of W-2 (journal 0189) found three effects. `C-c l N` changed nothing, because
its file pattern named only the true name. `C-c l M` moved nothing, because clang-move
compares true names. And `C-c l M`'s message named the new source `../../../tmp/...`.
Now clang-move gets every path by true name, and `C-c l N`'s pattern lists every spelling
of the root it can find, the database's among them. Both commands reload the project's
changed buffers by true name.

Once the pattern matched, W-2 job 11 crashed the patched clang-change-namespace (bus
error) in the third of six sources. The pattern had hidden this: it never matched in a
`/tmp` copy. A project not reached through a link always matched, so the crash is likely
there too (UNVERIFIED on the owner's projects). Probes, without `-i`, so no file changed:
`circle.cc` then `total.cc` crashes (exit 139), `circle.cc` then `main.cc` too (138), and
every other order passes, as does `total.cc` alone. That is its own row, T-273.

## Concepts (Emacs Lisp) explained
- **True name.** `file-truename` resolves every link in a path. Two spellings of one
  file have the same true name; comparing true names says whether a buffer belongs to
  the project.
- **The database's spelling.** `emacs-cpp-refactor--root-spellings` walks up from each
  source the database lists until a directory's true name is the root's. That directory,
  as spelled, is how the tool will see the root. Sources already under a known spelling
  are skipped, so the walk runs once per spelling, not per source.

## Key files walked
- `lisp/emacs-cpp-refactor.el` - `emacs-cpp-refactor--root-spellings` (new),
  `emacs-cpp-refactor--revert` (by true name), `emacs-cpp-refactor-move` (true names,
  the message), `emacs-cpp-refactor-change-namespace` (the pattern).
- `test/emacs-cpp-refactor-test.el` - four cases through a link: the move's arguments and
  message, the spellings, the namespace pattern, the revert. The stub now splits the
  command line with sh: Emacs's `split-string-shell-command` dropped the text before a
  quoted `|` (`a -p\=\^\(x\|y\)/ b` became `("y)/" "b")`), which a pattern with two
  spellings has.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** clang-change-namespace matches `-file_pattern` against the database's
  spelling. **Would break if:** it matched true names; the true name is in the pattern
  too. **DESIGN bet:** D-277.
- **Assumed:** clang's compile database finds a source given by true name when the
  database spells it through a link. **Would break if:** the lookup compared strings.
  The rehearsal's move ran with the true name and found the command. **DESIGN bet:**
  D-277.
- **Assumed:** `C-c l N` crashes on unlinked projects too. **Would break if:** the crash
  needs something only the copy has. UNVERIFIED; T-273 finds out.

## How to verify
- `make test`: the four new cases pass.
- Done 2026-12-08 on the Mac, on a W-2 copy spelled `/tmp/...`:
  - Job 12 (`C-c l M`, `geo::Rectangle` to `include/shapes/rect.h` and `src/rect.cc`):
    clang-move ran with `/private/tmp/...` paths and wrote both files. The message read
    "Moved geo::Rectangle; add src/rect.cc to its target in CMakeLists.txt". The old
    files were emptied: F17, T-270.
  - Job 11 (`C-c l N`, `geo::util` to `geo::calc`): the tool crashed (bus error 10) in
    `isDeclVisibleAtLocation` on `src/total.cc`, the third source (T-273).
