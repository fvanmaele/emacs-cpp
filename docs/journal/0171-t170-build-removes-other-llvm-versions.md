# 0171 - T-170: build-macos.sh removes other LLVM versions' trees and tarballs

- **Date:** 2026-12-07
- **Commits:** the commit naming T-170 (`build-macos.sh`, `test/build-clangd-test.el`)
- **Tier:** 2
- **Decisions:** D-222 (leftovers measured and checked), rule 35
- **Done when:** (the row, agreed with the plan 2026-12-07) after a pin change and a
  build, `make leftovers-check` passes; a test or a dry-run shows the removal names only
  `packaging/clangd-index-nav` paths. **Status:** met on the Mac with a stand-in old
  version; Arch's `makepkg` is T-220.
- **Disk:** `packaging/clangd-index-nav/src` 4616736 -> 4618920 KB (`du -sk`; the
  rerun's CMake step regenerated build files; the stand-in old tree and tarball, 4 KB
  each, removed by the script).

> Plain English for a reader who does not read shell fluently: why a change of the LLVM
> version no longer leaves 2.8 GB of the old one behind.

## What + why
The Mac's build extracts the pinned LLVM release under `src/` and keeps its tarball next
to the PKGBUILD. Before, it removed only the pinned version's tree, when the sources
changed; after a pin change (T-177) the old tree (about 2.6 GB) and its tarball (175
MB) stayed, and `make leftovers-check` failed until someone removed them by hand. Now,
once the new sources' checksums match, the script removes every other version's tree
and tarball, and the ClangdTests build when its CMake cache names one of those trees
(it can no longer build). `--dry-run` lists them and stops.

## Concepts (shell) explained
- **Listing before removing**: one function, `others`, prints the paths, one a line;
  the dry run prints them, the build reads the same list with `while read`. The pinned
  names are skipped by an exact `case` match, so only `llvm-project-*.src` and
  `llvm-project-*.src.tar.xz` under this directory are ever named.
- **The order of checks**: `--dry-run` runs before the macOS and tool checks, so the
  test runs it on Arch too; the build removes nothing until the tarball and every
  patch match the PKGBUILD's checksums.
- **CMake's cache**: `CMAKE_HOME_DIRECTORY` in `build-tests/CMakeCache.txt` says which
  tree the test build was configured from.

## Key files walked
- `packaging/clangd-index-nav/build-macos.sh` - `others`, `--dry-run`, the step "Other
  LLVM versions" after "checksums match"; its help text.
- `test/build-clangd-test.el` - `build-clangd-macos-dry-run-names-other-versions`: the
  script copied next to a stub PKGBUILD (pkgver 2.0.0) in a temporary directory with
  trees and tarballs of 1.0.0 and 2.0.0; the dry run names 1.0.0's two paths, and
  `build-tests` only when its cache names 1.0.0's tree; every named path lies under the
  directory and still exists.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** nothing else in `src/` or next to the PKGBUILD is named
  `llvm-project-*.src` or `llvm-project-*.src.tar.xz` but versions of LLVM. **Would
  break if:** a hand-made copy were named so; it would be removed at the next build.
- **Assumed:** the test build's cache names a tree under `src/`. **Would break if:** it
  were configured elsewhere; it is then left alone (not listed).
- **Gap:** Arch builds with `makepkg`, which extracts into the same `src/` and leaves the
  old version's tree and tarball the same way: T-220.

## How to verify
- `make test` on the Mac: 237 tests, 0 unexpected, 2 skipped (with the dry-run test).
- A pin change simulated on the Mac, 2026-12-07: a stand-in `src/llvm-project-23.1.4.src`
  and `llvm-project-23.1.4.src.tar.xz` made; `make leftovers-check` named both and
  failed; `build-macos.sh --dry-run` named the same two and nothing else;
  `build-macos.sh` then printed "removing" for both, built and installed (the clangd
  identical to `/opt/clangd-index-nav/bin/clangd`, `cmp`), and `make leftovers-check`
  printed "none".
