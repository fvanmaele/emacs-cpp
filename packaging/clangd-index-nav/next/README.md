# Waiting for the next pkgrel

Patches here are not built: `build-macos.sh` and the PKGBUILD read only the numbered
patches one level up. Each `T-nnn-*.patch` applies on top of 0001 - 0028 (`patch -Np1`
in the extracted LLVM tree, 23.1.5 or 23.1.7), alone or with the others and with the
numbered patches from 0029 on:

- `T-nnn-test.patch`: the ClangdTests case a review finding was proposed with; it fails
  on today's clangd until the owner rules on the finding's open question and its fix is
  written.
- `T-nnn-fix.patch`: a fix that needed no ruling, with its cases (they fail without it).

The fixes go into one pkgrel together (23.1.7-1, D-248), as new numbered patches;
T-190's fix is 0029, T-189's cases 0030; a test here moves into the patch that fixes it,
and a file here is removed once its content is in a numbered patch.
