# LLVM issue draft: clang-change-namespace crashes on two or more source files

Draft for https://github.com/llvm/llvm-project/issues (component clang-tools-extra).
Not sent; the owner sends it (D-094, T-070). Checked 2026-10-14 and again 2026-12-08:
`main`'s `ChangeNamespace.cpp` (identical to 23.1.7's) still clears none of the state
below. The fixes ship as `packaging/clangd-index-nav/0053-...patch` (D-097) and
`0054-...patch` (T-273, the second part, found 2026-12-08), built with the patched
clangd since D-283.

---

**Title:** [clang-change-namespace] use-after-free crashes when given two or more
source files (per-translation-unit state kept across translation units)

### Environment
clang-change-namespace from LLVM 23.1.3 (MacPorts, arm64 macOS); the code in
question is unchanged in 23.1.1 and on `main`.

### Reproduction
```
include/geom/shapes.h:  namespace geom { class Circle { ... }; class Square { ... }; }
src/shapes.cc:          #include "geom/shapes.h"  namespace geom { ...definitions... }
src/main.cc:            #include "geom/shapes.h"  int main() { geom::Circle c(1.0); ... }

clang-change-namespace -old_namespace=geom -new_namespace=shapes \
    -file_pattern='.*' -p build src/main.cc src/shapes.cc
```
Exit 139 (SIGSEGV). With one source file it runs.

### Stack
```
#4 clang::SourceManager::getBufferData(clang::FileID, bool*) const
#5 clang::change_namespace::ChangeNamespaceTool::onEndOfTranslationUnit()
#6 clang::ast_matchers::MatchFinder::matchAST(clang::ASTContext&)
#7 clang::ParseAST(clang::Sema&, bool, bool)
```

### Cause
`moveOldNamespace` stores, per file, a `MoveNamespace` with `SourceMgr =
Result.SourceManager` and a `FileID` into the member map `MoveNamespaces`.
`onEndOfTranslationUnit` loops over every entry of `MoveNamespaces` and calls
`SM.getBufferData(NsMoves.begin()->FID)` through the stored `SourceMgr`; the map (and
`InsertFwdDecls`) is never cleared. At the end of the second translation unit the
entries of the first one are still there, and their `SourceManager` was destroyed
with the first translation unit's AST: a dangling pointer.

### Fix
Clear `MoveNamespaces` and `InsertFwdDecls` at the end of
`onEndOfTranslationUnit`; their replacements are merged into `FileToReplacements` by
then.

```diff
--- a/clang-tools-extra/clang-change-namespace/ChangeNamespace.cpp
+++ b/clang-tools-extra/clang-change-namespace/ChangeNamespace.cpp
@@ -1003,6 +1003,13 @@
   for (auto &Entry : FileToReplacements)
     if (!FilePatternRE.match(Entry.first))
       Entry.second.clear();
+
+  // The moves and insertions above refer to this translation unit's
+  // SourceManager and FileIDs; they are merged into FileToReplacements now and
+  // must not be replayed at the end of the next translation unit, whose
+  // SourceManager is a different one (the previous one is gone).
+  MoveNamespaces.clear();
+  InsertFwdDecls.clear();
 }
 
 } // namespace change_namespace
```

Tested (2026-10-14): the tool built from 23.1.1's sources with this change, linked
against MacPorts' LLVM 23.1.3 libraries, on the reproduction above with two and with
three sources (a third one also defining code in `geom`): exit 0, the header and each
source moved to `namespace shapes` once, no duplicated edits, the changed sources
compile. (Uses outside the old namespace, `geom::Circle` in `main()`, are not changed,
which is the tool's documented scope, not part of this report.)

### Second part: the AST nodes collected in run()
`run()` also collects nodes of the current translation unit's AST in members that are
never cleared: `UsingDecls`, `UsingNamespaceDecls`, `NamespaceAliasDecls`,
`BaseCtorInitializerTypeLocs` and `ProcessedFuncRefs`. With the fix above in place,
a source with an anonymous namespace inside the old namespace's parent still crashes
the next source: the anonymous namespace gives its parent an implicit
using-directive, the `using_namespace` matcher records it, and in the next translation
unit `replaceQualifiedSymbolInDeclContext` passes the dangling directive to
`isDeclVisibleAtLocation`.

```
shapes.h:   #include <memory>  #include <vector>
            namespace geo { struct Shape { ... }; struct Circle : Shape { ... }; }
shapes.cc:  #include "shapes.h"
            namespace geo { namespace { constexpr double pi = 3.14159265358979323846; }
                            double Circle::area() const { return pi * r * r; } }
total.cc:   #include "shapes.h"
            namespace geo::util {
            double total(const std::vector<std::unique_ptr<Shape>> &shapes) { ... } }

clang-change-namespace -old_namespace=geo::util -new_namespace=geo::calc \
    -file_pattern='.*' shapes.cc total.cc -- -std=c++17
```
Exit 139 or 138 (SIGSEGV, SIGBUS) in 5 of 5 runs on the Mac (2026-12-08); with
`total.cc shapes.cc` exit 0 in 5 of 5. Stack: `isDeclVisibleAtLocation`, inlined into
`replaceQualifiedSymbolInDeclContext`, from `fixTypeLoc` and `run`. A stale
`ProcessedFuncRefs` entry whose address is reused does not crash; it makes a new
reference look processed, so it is not fixed.

Fix: clear the five members in `onEndOfTranslationUnit` too.

```diff
@@ -1010,6 +1010,18 @@
   // SourceManager is a different one (the previous one is gone).
   MoveNamespaces.clear();
   InsertFwdDecls.clear();
+
+  // The declarations, expressions and type locations below are nodes of this
+  // translation unit's AST, which is destroyed before the next one is parsed.
+  // Kept, the next translation unit read them through dangling pointers: the
+  // implicit using-directive of an anonymous namespace crashed
+  // isDeclVisibleAtLocation, and a reused address could make a new reference
+  // look processed already.
+  UsingDecls.clear();
+  UsingNamespaceDecls.clear();
+  NamespaceAliasDecls.clear();
+  BaseCtorInitializerTypeLocs.clear();
+  ProcessedFuncRefs.clear();
 }
```

Tested (2026-12-08): the tool built from 23.1.1's sources (byte-identical to 23.1.7's)
with both changes, linked against MacPorts' LLVM 23.1.6: 10 of 10 runs exit 0 in both
orders, `geo::util` moved; the first reproduction above still exit 0.
