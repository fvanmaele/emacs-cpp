# 0170 - Five wrong answers of the patched clangd proposed with tests (T-178 - T-182)

- **Date:** 2026-12-07
- **Commits:** the commit naming T-178 - T-182 (test patches in `next/`, DESIGN, TASKS)
- **Tier:** 1 (proposals; the fixes come after the rulings, in one pkgrel)
- **Decisions:** none yet; O-113 - O-117 asked
- **Done when:** (each row, review 2026-12-05) proposed with a ClangdTests case that
  fails today. **Status:** met for all five.
- **Disk:** `packaging/clangd-index-nav/next` 24 KB (new); `src/build-tests` 941416 KB
  after the relink (`du -sk`; not measured before, the objects of two test files
  rebuilt in place).

> Plain English for a reader who does not read C++ fluently: five places where the
> patched clangd's fast answer from its stored index differs from the answer stock
> clangd gives from a parse, each now shown by a test that fails.

## What + why
The review of 2026-12-05 (0156) found answers of the patched clangd that are wrong but
look right: nothing tells the owner the index answered, so a wrong line or a missing
target goes unnoticed. Each finding now has a ClangdTests case that states the right
answer (stock's, or the parse's) and fails on pkgrel 11. The tests sit in
`packaging/clangd-index-nav/next/` as patches on top of 0001 - 0028; the build reads
only the numbered patches, so nothing changes in the shipped clangd until the owner
rules O-113 - O-117 and the fixes are written.

## Concepts (C++) explained
- **A test against the parse**: where stock's answer comes from a parsed file, the test
  builds the same file with `TestTU` and compares the index path's answer with
  `locateSymbolAt` on that parse; "no answer" is allowed (the parse then answers in
  clangd), a different answer fails.
- **The merged index**: clangd asks a `MergedIndex` of the dynamic index (files parsed
  this session) over the background index (the stored shards); the dynamic one wins for
  a file it holds, which is why the last parse's lines leak into an index answer (T-180).
- **Shards rewritten by digest**: after a TU is indexed, `BackgroundIndex::update`
  writes a file's shard only when that file's content changed (and the main file's
  always); a header whose own text did not change keeps references resolved against the
  old version of a header it includes (T-179).

## Key files walked
- `packaging/clangd-index-nav/next/README.md` - what the directory holds and when a test
  leaves it.
- `next/T-178-test.patch` - `FindSymbolsTests.cpp`:
  `MiddleMatchKeepsDestructorsAndTemplateArguments`.
- `next/T-179-test.patch` .. `T-182-test.patch` - `BackgroundIndexTests.cpp`:
  `HeaderShardFollowsAChangedHeaderItIncludes`,
  `DraftBackAtTheStoredContentAnswersItsLines` (with `index/Merge.h`),
  `ConstructorCallsMatchTheAST`, `PureVirtualDeclarationListsItsOverrides`.
- Read for the options: `FuzzyMatch.cpp` (`identifierOf`, `workspaceSymbolMatch`),
  `index/Background.cpp` (`BackgroundIndex::update`), `XRefs.cpp` (stock's pure virtual
  case), `ClangdServer.cpp` (`navigationShard`).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the parse's answer in a `TestTU` is what stock clangd answers in the
  editor. **Would break if:** stock's server adds results the test's direct call does
  not (the pure virtual case goes through the same `locateSymbolAt`).
- **Assumed:** each patch applies alone and all apply together on 0001 - 0028 (checked
  with `patch` on a copy of the two test files at 0028). **Would break if:** a fix
  patch moves the anchors; the fix then carries its test itself.
- **Risk:** T-181's test checks three call forms; `make_unique` and a variable's
  implicit construction are named in the finding but not tested (O-116's case against).

## How to verify
- ClangdTests built in `src/build-tests` (incremental relink) with all seven new cases
  (these five, T-184's and T-185's): 1451 tests, 1445 pass; the 6 failing are these
  five and T-185's (proposed later with T-184 and T-187); T-184's case passes: it does
  not reproduce its finding yet.
- The failures: T-178: `~Vector` and `Holder<Vec` give an empty list with mid-word
  matches on, one result each without; T-179: mid.h's shard names the old `f(long)`;
  T-180: the definition at 3:8 (the previous draft's line), the file's 2:8; T-181: two
  targets at `Abc(1)`, `new Abc` and `Abc{}`, the parse's one (the class); T-182: one
  target, the parse's two.
- Each patch: `patch --dry-run -Np1` on the two files at 0028; then all five in order.

## Open questions
O-113 (T-178), O-114 (T-179), O-115 (T-180), O-116 (T-181), O-117 (T-182) in the DESIGN
ledger, each with its options and the case against each.
