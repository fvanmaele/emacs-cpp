# LLVM issue draft: clang-move ignores -old_depend_on_new when every declaration moves

Draft for https://github.com/llvm/llvm-project/issues (component clang-tools-extra).
Not sent; the owner sends it (D-274). Checked 2026-12-08: `main`'s `Move.cpp` has the
same `moveAll` as 23.1.7, and its only use of `OldDependOnNew` is in
`removeDeclsInOldFiles`. The fix below ships as
`packaging/clangd-index-nav/0055-clang-move-Keep-the-old-header-when-every-declaration-.patch`
(D-280, built with the patched clangd since D-283).

---

**Title:** [clang-move] -old_depend_on_new is ignored when every declaration of the
old header moves: the old header is emptied

### Environment
clang-move from LLVM 23.1.7 sources, built against MacPorts' LLVM 23.1.6 (arm64
macOS); `moveAll` is the same on `main`.

### Reproduction
```
old.h:    #pragma once
          namespace geom { struct Circle { double area() const; double r; }; }
old.cc:   #include "old.h"
          namespace geom { double Circle::area() const { return r * r; } }
main.cc:  #include "old.h"
          int main() { geom::Circle c{1.0}; return c.area() > 0; }

clang-move -names=geom::Circle -old_header=old.h -old_cc=old.cc \
    -new_header=new.h -new_cc=new.cc -old_depend_on_new old.cc -- -std=c++17
```
`old.h` and `old.cc` come out empty; `new.h` and `new.cc` hold their text.
`main.cc`, which includes `old.h`, no longer compiles. With a second struct left in
`old.h`, the same command leaves `old.h` holding that struct and
`#include "new.h"`, as `-old_depend_on_new` promises.

### Cause
When no supported declaration is left in the old header,
`ClangMoveTool::onEndOfTranslationUnit` calls `moveAll` for the old header and the old
source and returns. `moveAll` replaces each old file's whole text with nothing. Only
the other path, `removeDeclsInOldFiles`, adds the `#include` of the new header to the
old one when `Spec.OldDependOnNew` is set.

### Fix
In `moveAll`, replace the old header's text with `#include "<new header>"` when
`OldDependOnNew` is set; the old source is still emptied. Test:
`ClangMove.MoveAllAddDependentNewHeader` (fails before the fix with the old header
`""`; all 16 `ClangMoveTests` pass after it).

```diff
--- a/clang-tools-extra/clang-move/Move.cpp
+++ b/clang-tools-extra/clang-move/Move.cpp
@@ -852,8 +852,15 @@
   FileID ID = SM.getOrCreateFileID(*FE, SrcMgr::C_User);
   auto Begin = SM.getLocForStartOfFile(ID);
   auto End = SM.getLocForEndOfFile(ID);
+  // With -old_depend_on_new the old header stays, holding only an #include of
+  // the new one, as it does when some declarations stay behind: the files that
+  // include the old header keep compiling.
+  std::string Remaining;
+  if (Context->Spec.OldDependOnNew && OldFile == Context->Spec.OldHeader &&
+      !Context->Spec.NewHeader.empty())
+    Remaining = "#include \"" + Context->Spec.NewHeader + "\"\n";
   tooling::Replacement RemoveAll(SM, CharSourceRange::getCharRange(Begin, End),
-                                 "");
+                                 Remaining);
   std::string FilePath = RemoveAll.getFilePath().str();
   Context->FileToReplacements[FilePath] = tooling::Replacements(RemoveAll);
```

A side note for the report, not part of the fix: the tool compares its arguments,
made absolute from `$PWD`, with the parsed files' resolved directories
(`MakeAbsolutePath`, `Move.cpp` 73 - 108). Run from a folder reached through a
symbolic link (macOS's `/tmp`, or `$TMPDIR` under `/var`), it matches nothing, moves
nothing and exits 0.
