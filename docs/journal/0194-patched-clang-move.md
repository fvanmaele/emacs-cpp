# 0194 - A patched clang-move: a whole-header move keeps the old header (T-270)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2
- **Decisions:** D-280 (the build and the setting), D-274 (patch clang-move), D-097
  (clang-change-namespace's build, the model), D-207 (the LLVM pin)
- **Done when:** `packaging/` builds clang-move with a patch and a case of its own,
  `C-c l M` runs that build (defaults, `make doctor`), W-2 job 12 rehearsed again with
  the includers compiling, an upstream report drafted, the Mac built and tested, Arch as
  an H item (TASKS T-270). Reached but for the Mac's install in `~/opt`, which the
  session was refused: H-59, with Arch's build.
- **Disk:** `packaging/clangd-index-nav/src/build-tests` 936224 -> 978500 KB (the
  clang-move test binary and its objects, kept with the clangd test build it belongs
  to); the scratch build 312 KB, in the session's scratchpad.

> Plain English for someone who does not read C++ or Emacs Lisp fluently.

## What + why
`C-c l M` passes `-old_depend_on_new` so the old header keeps an `#include` of the new
one and the code using the moved classes keeps compiling. clang-move honours it when
some declarations stay behind. When every declaration of the old header moves, it
takes another path, `moveAll`: both old files are replaced by nothing and their text
goes to the new files. That path ignored the option, so the old header came out empty
and every file including it stopped compiling (W-2 job 12, F17, journal 0189).

The patch makes `moveAll` leave `#include "<new header>"` in the old header when the
option is given. The old source is still emptied. `packaging/clang-move/build.sh`
builds the patched tool the way clang-change-namespace's script does, and `C-c l M`
now runs that build.

Found on the way: the script's own check first moved nothing and exited 0. It ran in
macOS's TMPDIR, under `/var`, a link to `/private/var`. LLVM takes the current folder
from `$PWD`, so the arguments were spelled through the link while the parsed files'
folders were resolved. That is D-277's fault again; the check now runs in the folder's
physical path. `C-c l M` already passes true names from a true-name folder.

## Concepts (C++ and Emacs Lisp) explained
- **A replacement.** clang's refactoring tools describe each change as "replace this
  range of this file with this text". `moveAll` replaced the old header's whole range
  with nothing; the patch replaces it with the one include line.
- **The test build.** `packaging/clangd-index-nav/src/build-tests` is the LLVM build
  that runs ClangdTests. It also knows the target `ClangMoveTests`, which builds in
  seconds there because the libraries are already built.
- **`defcustom` under the login's home.** `(concat "~" (user-login-name))` names the
  home from the user database, not from HOME, so a walkthrough copy or a test, which
  sets HOME, still finds the build in `~/opt` (T-263).

## Key files walked
- `packaging/clang-move/0001-clang-move-Keep-the-old-header-when-every-declaration-moves.patch`
  - `Move.cpp`'s `moveAll` and the case `ClangMove.MoveAllAddDependentNewHeader`.
- `packaging/clang-move/build.sh` - six files of llvm-project 23.1.7, checked by
  sha256, patched, three compiled against the installed LLVM 23; the check moves every
  declaration of a generated header and compiles its includer; installs to
  `~/opt/clang-move`.
- `lisp/emacs-cpp-refactor.el` - `emacs-cpp-move-program`,
  `emacs-cpp-refactor--move-program`; `emacs-cpp-refactor-move` uses it.
- `lisp/emacs-cpp-checks.el` - `emacs-cpp-check-move`; `make doctor`'s `move` entry,
  clang-move out of the stock clang tools' entry.
- `test/emacs-cpp-refactor-test.el`, `test/emacs-cpp-checks-test.el` - the stub as
  `emacs-cpp-move-program`; the missing tool named with its build script; the default
  under the login's home; the check's message.
- `docs/upstream/clang-move-move-all-old-depend-on-new.md` - the report, not sent.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** 23.1.7's clang-move sources build and run against MacPorts' LLVM 23.1.6.
  **Would break if:** an API the tool uses changed within 23; the build or its check
  would fail. **DESIGN bet:** D-280.
- **Assumed:** pacman's LLVM on Arch is still 23. **Would break if:** it moved to 24;
  the script stops and names both versions. UNVERIFIED; H-59 step 3.
- **Assumed:** a header holding only an include needs no guard. **Would break if:** a
  project's checks demand `#pragma once` in every header (clang-tidy's
  `llvm-header-guard`).

## How to verify
- `ClangMoveTests` in `build-tests`: the new case fails without the fix (old header
  `""`) and all 16 pass with it (2026-12-08, the Mac). The source tree was restored to
  the release's text afterwards (sums checked).
- `packaging/clang-move/build.sh --tarball ...`: its check passes; the same check with
  MacPorts' stock clang-move leaves `old.h` empty.
- `make test`: the refactor and checks cases pass.
- Done 2026-12-08 on the Mac, W-2 job 12 on a fresh copy with the scratch build:
  `rectangle.h` holds only `#include "shapes/rect.h"`, `rect_impl.cc` is empty, and
  with `src/rect.cc` added to `shapes` every target builds, `main.cc` and both tests
  among them. CTest's `perimeter` fails, as the copy writes it on purpose.
