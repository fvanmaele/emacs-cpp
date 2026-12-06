# 0166 - T-219: the Mac's patched clangd copied to /opt by `make clangd-install`

- **Date:** 2026-12-06
- **Commits:** the commit naming T-219
- **Tier:** 2
- **Decisions:** D-240 (O-110 (d)); DESIGN 7.9; amends D-052, D-239
- **Done when:** (agreed 2026-12-06 with the session's plan) `build-macos.sh` installs to
  `packaging/clangd-index-nav/src/install` by default; a new `make clangd-install`
  (macOS) says what it copies where, asks y/N, then runs a new
  `packaging/clangd-index-nav/install-macos.sh` with `sudo`: copies that build to
  `/opt/clangd-index-nav` (root:wheel, 755), beside the old one first, then swapped in
  whole, the old one removed; refuses a build missing `bin/clangd`, `bin/clangd-indexer`,
  `lib/clang/*/include` or the patched flags, leaving the installed one; non-root only
  with an explicit `--dest`; on Linux the target names `make clangd MAKEPKG_FLAGS=-si`;
  `/opt/clangd-index-nav` the default on both systems in `build-library-index.sh` and
  `init-cpp-test--patched-clangd`; tests in `test/build-clangd-test.el`; README
  updated; `make test` passes; owner item H-48. **Status:** met; the copy into `/opt`
  itself was the owner's, done 2026-12-07 (H-48).
- **Disk:** `packaging/clangd-index-nav/src` 4477144 -> 4615204 KB (`du -sk`; the new
  `src/install`, 135344 KB, from the existing build tree, nothing recompiled);
  `~/opt/clangd-index-nav` 135344 KB removed by the owner on 2026-12-07 (H-48).

> Plain English for a reader who does not read shell fluently: where the Mac keeps the
> patched clangd now, and how one command moves a new build there.

## What + why
G DATA's on-access scan excluded `~/opt/clangd-index-nav`, a folder the owner's user can
write; scanning it costs about 0.2 s per preamble build (0165). The owner ruled the
Arch path instead, `/opt/clangd-index-nav`, which only root can write through every
parent, and asked for a make target that does the copy. The session keeps building
without `sudo`: its builds go to `src/install` in the repository, which the scan already
skips with `~/source/repos`; the owner copies a build to `/opt` when it should become the
daily one.

## Concepts explained
- **Swapped in whole**: the new build is copied next to the old one (`.new`), then two
  renames put it in place; a failure before the renames leaves the old installation
  untouched, and nothing from the old build survives in the new one.
- **`--check`**: the same script, run as the owner without changes, tells what it would
  copy where and what is installed there now; `make clangd-install` shows that, asks,
  and only then runs the copy with `sudo`.

## Key files walked
- `packaging/clangd-index-nav/install-macos.sh` - new: checks the build (two programs,
  the builtin headers, the patched flags), `--check`, the copy and the swap; refuses the
  default destination without root.
- `Makefile` - `clangd-install`: `--check`, `Go on? [y/N]`, `sudo`; on Linux it names
  `make clangd MAKEPKG_FLAGS=-si`.
- `packaging/clangd-index-nav/build-macos.sh` - default prefix `src/install`, its last
  message names `make clangd-install`.
- `scripts/build-library-index.sh`, `test/init-cpp-test.el` - `/opt/clangd-index-nav`
  on both machines.
- `test/build-clangd-test.el` - four tests with a stand-in build (a shell-script
  clangd) in a temporary directory.
- `README.md` - the Mac's steps and the tests' path.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** root can read the build under the owner's home (`~/source/repos` is not
  a folder macOS guards). **Would break if:** the repository moved into `Documents`;
  `cp` would then fail and the script stop with it.
- **Assumed:** `make`'s recipe reads the answer from the terminal. **Would break if:**
  `make clangd-install` ran with stdin redirected; it then stops ("stopped").
- **Not tested:** the `sudo` path itself (the tests run without root, with `--dest`);
  `chown root:wheel` runs only as root.

## How to verify
- `emacs -Q --batch -L scripts -L lisp -L test --eval "(require 'build-clangd-test)" -f
  ert-run-tests-batch-and-exit`: 7 / 7 (the four new: copy and whole replacement; a
  build without `clangd-indexer`, `clangd`, the builtin headers or the patched flags
  refused with its reason, the installed one unchanged and nothing beside it; `--check`
  changes nothing; the default destination refused without root).
- `make test` on the Mac: 228 tests, 0 unexpected, 3 skipped without a patched clangd at
  the new default; with `EMACS_CPP_PATCHED_CLANGD` at `src/install`: 0 unexpected, 2
  skipped (`init-cpp-patched-clangd-navigates` ran).
- `make leftovers-check`: none.
- The owner's part, H-48, done 2026-12-07: `make clangd-install` put pkgrel 11 into
  `/opt/clangd-index-nav` (root:wheel; `cmp` with `src/install`: the same `clangd` and
  `clangd-indexer`); `custom.el` names `/opt/clangd-index-nav/bin/clangd`; G DATA's
  `common.ExcludePaths` holds `/opt/clangd-index-nav` and no home-folder `opt` entry;
  `ps` shows clangd running from `/opt` with `--navigation-from-index
  --header-flags-from-index`; `~/opt/clangd-index-nav` is gone.
