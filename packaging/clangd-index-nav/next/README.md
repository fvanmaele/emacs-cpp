# Waiting for the next pkgrel

Patches here are not built: `build-macos.sh` and the PKGBUILD read only the numbered
patches one level up. Each `T-nnn-*.patch` applies on top of 0001 - 0028 (`patch -Np1`
in the extracted LLVM tree), alone or with the others:

- `T-nnn-test.patch`: the ClangdTests case a review finding was proposed with; it fails
  on today's clangd until the owner rules on the finding's open question and its fix is
  written.
- `T-189-test.patch`: cases for paths of the series no test reached; they pass today.
- `T-nnn-fix.patch`: a fix that needed no ruling, with its cases (they fail without it).

The fixes go into one pkgrel together, as new numbered patches; a test here moves into
the patch that fixes it, and a file here is removed once its content is in a numbered
patch.
