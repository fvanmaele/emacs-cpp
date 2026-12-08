# 0198 - clang-move and clang-change-namespace built in the clangd package (T-278)

- **Date:** 2026-12-09
- **Commits:** this entry's commit
- **Tier:** 2 (owner: "(a)"; the plan's done when approved 2026-12-08)
- **Decisions:** D-283 (supersedes D-097's and D-280's `build.sh` and `~/opt`), D-207 (the
  one pin), D-240 (the Mac's `/opt` install)
- **Done when:** the package builds clang-move and clang-change-namespace from its pin
  with the three patches as 0053 - 0055 and pkgrel 3; the PKGBUILD's `check()` and
  `build-macos.sh` both run the three reproductions on the built tools; `make
  clangd-install` copies them with clangd to `/opt/clangd-index-nav/bin` and refuses a
  build without them; `emacs-cpp-move-program` and `emacs-cpp-namespace-program` default
  to those paths and `make doctor`'s messages name `make clangd`; `packaging/clang-move/`
  and `packaging/clang-change-namespace/` removed. Met when the Mac build passes its
  checks, ClangMoveTests and ChangeNamespaceTests pass, `make test` passes, W-2 jobs 11
  and 12 are rehearsed with the session's build; the installs are the owner's (H-59 on
  the Mac, H-55 on Arch). (ChangeNamespaceTests' target is ClangChangeNamespaceTests.)
- **Disk:** `packaging/clangd-index-nav/src/build` 846944 -> 961356 KB, `src/install`
  135368 -> 216084 KB (`du -sk`); `/opt/clangd-index-nav` grows by the same 80 MB once
  installed.

> Plain English for someone who does not read shell or C++ build files fluently.

## What + why
The patched clangd is built from one pinned LLVM release (23.1.7) and installed to
`/opt/clangd-index-nav`. The two other patched clang tools, clang-move (`C-c l M`) and
clang-change-namespace (`C-c l N`), were built differently: a small script per tool
compiled the tool's own source files against the LLVM that MacPorts or pacman had
installed, and put the program under `~/opt` in the home folder. The owner asked for
them to sit beside clangd (D-283).

They are now two more programs of the same package. Their three patches became the
package's 0053 - 0055 (unchanged bytes), and the build asks for two more targets.
`install-macos.sh` refuses a build that lacks either of them. The Emacs defaults point at
`/opt/clangd-index-nav/bin/clang-move` and `.../clang-change-namespace` on both machines.
The fixes' three reproductions, until now inside the two scripts, are one shell function
in the PKGBUILD, `_check_tools`. makepkg's `check()` calls it on Arch, and
`build-macos.sh`, which already reads the PKGBUILD for the pin, calls it on the Mac. So
both machines check the same three cases:
- two sources in one run;
- a source with an anonymous namespace first;
- every declaration of a header moved.

The Mac build compiled LLVM and clang again, because a changed patch set re-extracts the
tree. It took 24 min 14 s, the three checks passed, and the tools came to 41 MB each,
linked statically like clangd. In the test build, ClangMoveTests passed 16 of 16 (the
patch's own case among them) and ClangChangeNamespaceTests 73 of 73. `make test` passed:
301 tests, 0 unexpected, 3 skipped (gdb, which the Mac lacks).

W-2 was rehearsed on a fresh copy, with both settings pointing at the build in
`src/install/bin`:
- **Job 12:** `rectangle.h` holds only `#include "shapes/rect.h"`, and `rect_impl.cc` is
  empty. With `src/rect.cc` added to `add_library(shapes ...)`, `C-c p c c` built every
  target.
- **Job 11:** no crash. The list showed the one `geo::util::` use left in `main.cc`, and
  `C-x s !` saved it. The build failed on T-277 (`namespace calc {`), as expected.

## Concepts explained
- **A PKGBUILD function beside the standard ones.** makepkg runs `prepare`, `build`,
  `check` and `package`. Other functions are allowed when their names start with `_`.
  Sourcing the file, as `build-macos.sh` does, defines them in that shell too.
- **Static linking.** LLVM's default build puts its libraries inside each program, so the
  tools need no LLVM installed beside them (D-207). That is why each is about 41 MB.
- **Builtin headers.** A clang-based tool finds `stddef.h` and the like in `../lib/clang`
  next to itself. Beside clangd these are the package's own, at the same version.

## Key files walked
- `packaging/clangd-index-nav/PKGBUILD`: the sources and sums of 0053 - 0055,
  `_check_tools` and `_check_tools_in` (the three cases), `check()`, `package()`.
- `packaging/clangd-index-nav/build-macos.sh`: the targets, the call to `_check_tools`,
  the install lines.
- `packaging/clangd-index-nav/install-macos.sh`: the files a build must hold.
- `lisp/emacs-cpp-refactor.el`: the two `defcustom`s. `lisp/emacs-cpp-checks.el`:
  `emacs-cpp-check-move`, `emacs-cpp-check-change-namespace`.
- `test/build-clangd-test.el`: the scripts build, check and install the tools;
  `_check_tools` fails on stand-in tools that crash or leave the old header.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** makepkg's `check()` on Arch passes the three cases as the Mac did (the
  standard library from GCC, `c++` being g++). **Would break if:** libstdc++'s
  `<vector>` or `<memory>` parse differently in 0054's case. H-55 step 5 shows it.
  UNVERIFIED. **DESIGN bet:** D-283.
- **Assumed:** a later fix to either tool (T-277's patch for nested namespace
  definitions next) is worth a full LLVM rebuild. **Would break if:** fixes to the tools
  come often. **DESIGN bet:** D-283's case against.
- **Assumed:** between this commit and the owner's `make clangd-install`, a refusal of
  `C-c l M` and `C-c l N` that names the install is acceptable. **Would break if:** the
  owner needs either command before H-59.

## How to verify
- `make clangd` on the Mac ends with three lines starting `clang-change-namespace,` and
  `clang-move,`, then `clangd version 23.1.7`.
- `cmake --build packaging/clangd-index-nav/src/build-tests --target ClangMoveTests
  ClangChangeNamespaceTests`, then run both programs: every test passes.
- After H-59: `make doctor`'s `move` and `change-namespace` lines pass.

## Standard feedback (optional; the standard pulls it with `make feedback`)
- Helped: rule 26, the install and the window on the screen were written into the plan
  as yeses, so nothing was asked mid-plan.
