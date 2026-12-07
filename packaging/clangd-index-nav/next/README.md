# Waiting for the next release or pkgrel

Empty since 23.1.7-1 (2026-12-07): every case and fix that waited here is in a numbered
patch (0029 - 0043, journal 0180).

Patches here are not built: `build-macos.sh` and the PKGBUILD read only the numbered
patches one level up. A `T-nnn-*.patch` here applies on top of the numbered patches
(`patch -Np1` in the extracted LLVM tree), alone or with the others:

- `T-nnn-test.patch`: the ClangdTests case a review finding was proposed with; it fails
  on today's clangd until the owner rules on the finding's open question and its fix is
  written.
- `T-nnn-fix.patch`: a fix that needed no ruling, with its cases (they fail without it).

Fixes go into the next release or pkgrel together (D-248), as new numbered patches; a
test here moves into the patch that fixes it, and a file here is removed once its content
is in a numbered patch.
