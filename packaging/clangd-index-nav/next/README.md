# Waiting for the next pkgrel

Patches here are not built: `build-macos.sh` and the PKGBUILD read only the numbered
patches one level up. Each `T-nnn-*.patch` applies on top of 0001 - 0028 (`patch -Np1`
in the extracted LLVM tree), alone or with the others, and holds the ClangdTests case a
review finding was proposed with; the case fails on today's clangd until the owner rules
on the finding's open question and its fix is written. `T-189-test.patch` is the
exception: cases for paths of the series no test reached, which pass today and go into
the next pkgrel with the fixes. The fixes go into one pkgrel together, as new numbered
patches; a test here moves into the patch that fixes it and is removed from here then.
