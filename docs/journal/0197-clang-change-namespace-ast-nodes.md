# 0197 - clang-change-namespace: the second crash on two sources, patch 0002 (T-273)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2 (a patch to a tool this repository builds; owner: "work T273 after")
- **Decisions:** D-097 (the patched tool and `C-c l N`; patch 0002 added to it), D-069
  (fixes as patch files)
- **Done when:** the cause found in the tool's source, patch 0002 in
  `packaging/clang-change-namespace` with `build.sh`'s check running the crashing pair,
  installed in `~/opt` on the Mac, W-2 job 11 rehearsed again; Arch's build an H item.
  Met but the install, which is the owner's (H-59, steps 2 and 5).
- **Disk:** none in the repository; a 384 KB build in the scratchpad.

> Plain English for someone who does not read C++ fluently.

## What + why
Rehearsing walkthrough W-2 job 11 (journal 0191), `C-c l N` crashed the patched
clang-change-namespace when `src/circle.cc` was processed before `src/total.cc`. Patch
0001 (2026-10-14) had fixed one crash of this kind: the tool kept per-file moves from
one source file's analysis and replayed them in the next, after the first one's data
was gone.

The second crash has the same shape. While it walks a source file, the tool collects
five kinds of things it finds there (using-declarations, using-directives, namespace
aliases, base-class initializer types, function references) in sets that live as long
as the tool. Each is a pointer into that file's syntax tree, which is freed when the
file is done. Nothing emptied the sets, so the next file's analysis read freed memory.
`circle.cc` opens an anonymous namespace (`namespace {`) inside `geo`; C++ gives every
anonymous namespace an implicit using-directive in its parent, the tool records it, and
in `total.cc` it checks whether that freed directive is visible at a location: a crash
(SIGSEGV or SIGBUS, exit 139 or 138). Whether it crashes depends on whether the freed
memory was reused, which is why a tiny pair ran clean and a pair with `<vector>` and
`<memory>` (a large syntax tree) crashed 5 of 5 times.

Patch 0002 empties the five sets at the end of each file, next to 0001's two. Built
from the three source files (the same bytes in 23.1.1 and 23.1.7) against MacPorts' LLVM
23.1.6, the reduced pair exits 0 in 10 of 10 runs, both orders, and moves `geo::util`.
`build.sh` now applies both patches and runs that pair as a second check; its generated
sources are byte-identical to the probe's that crashed the unpatched tool.

The rehearsal of job 11 with this build no longer crashed: the tool rewrote the files,
the list showed the one `geo::util::` use left in `main.cc`, `C-x s !` saved it. The
build then failed on a different defect: the tool rewrote `namespace geo::util {` (a
C++17 nested namespace definition) as `namespace calc {`, dropping `geo::`. The same
happens with patch 0001 alone, and upstream `main` has the same code: T-277, for the
next plan. MANUAL 8 warns about it meanwhile.

## Concepts (C++) explained
- **Translation unit.** One source file with everything it includes, parsed into one
  syntax tree (the AST). A tool given several sources parses them one after another
  and frees each tree before the next.
- **Anonymous namespace.** `namespace { ... }` makes names private to the file; the
  compiler adds an invisible `using namespace <unnamed>;` to the enclosing namespace
  so the names can be used there.
- **Use-after-free.** Reading memory through a pointer after the memory was given
  back; it crashes only if the memory was reused meanwhile, so it looks random.

## Key files walked
- `packaging/clang-change-namespace/0002-...patch` - the five `clear()` calls in
  `onEndOfTranslationUnit`.
- `packaging/clang-change-namespace/build.sh` - both patches, the second check.
- LLVM's `ChangeNamespace.cpp`: `run` (lines 510 - 520 record the nodes),
  `replaceQualifiedSymbolInDeclContext` (777 - 827 walk them),
  `isDeclVisibleAtLocation` (256).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the five sets are all the per-file state left. **Would break if:** another
  member holds AST nodes; the other members are strings, regexes and the merged
  replacements (`ChangeNamespace.h` 108 - 169, read). **DESIGN bet:** D-097.
- **Assumed:** the tool's unit tests need no run: each runs one file through a new tool,
  and the clears happen after that file's work. **Would break if:** a unit test reuses
  one tool for several files (none does in 23.1.7).
- **Assumed:** Arch's build passes the new check the same way. **Would break if:**
  libstdc++'s headers parse differently; H-59 step 5 shows it. UNVERIFIED.

## How to verify
- `bash packaging/clang-change-namespace/build.sh --prefix <a scratch dir>`: both
  checks print `exit 0, namespace moved`.
- In a W-2 copy, job 11 with the built tool: no crash; the build fails on T-277 until
  it is fixed.
