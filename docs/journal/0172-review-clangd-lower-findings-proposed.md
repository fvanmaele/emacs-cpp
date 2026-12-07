# 0172 - Three lower clangd findings proposed with failing tests (T-184, T-185, T-187)

- **Date:** 2026-12-07
- **Commits:** the commit naming T-184, T-185, T-187 (test patches in `next/`, DESIGN,
  TASKS)
- **Tier:** 1 (proposals; the fixes come after the rulings, with 0170's in one pkgrel)
- **Decisions:** none yet; O-119 - O-121 asked
- **Done when:** (each row, review 2026-12-05) proposed with a ClangdTests case that
  fails today. **Status:** met for all three.
- **Disk:** `packaging/clangd-index-nav/next` 24 -> 40 KB (`du -sk`); the T-187 case
  writes its project and shards in a temporary directory and removes it.

> Plain English for a reader who does not read C++ fluently: three places where the
> patched clangd's index does needless work or quietly stops answering fast.

## What + why
The review of 2026-12-05 (0156) found, beside 0170's wrong answers, three defects that
cost time rather than correctness: a changed header makes clangd index files the build
no longer compiles (T-184); a project reached through a symlinked folder never answers
from the index (T-185); any `CompileFlags` line in clangd's `.clangd` config turns
navigation from the index off for every file (T-187). Each now has a ClangdTests case
in `packaging/clangd-index-nav/next/` that fails on pkgrel 11.

## Concepts (C++) explained
- **A TU flag in a shard**: each stored shard records whether its file was indexed as
  a translation unit; patch 0022 walks include edges from a changed header to every
  shard flagged so. A file indexed alone first keeps the flag when a unity build later
  includes it (its content, so its shard, did not change), which is how the test sets
  the finding's case up.
- **Config context**: clangd evaluates `.clangd` per file and puts the result into the
  request's `Context`; the compile database's `CommandMangler` applies `CompileFlags`
  only inside that context. The background index runs inside it, the server's
  navigation check does not.
- **Capturing the log in a test**: the T-187 case installs a `Logger` through a
  `LoggingSession` and looks for clangd's own lines ("indexed with another compile
  command", "answered from the index shard"), since which path answered is not part of
  the server's interface.

## Key files walked
- `next/T-184-test.patch` - `InferringCDB` (a database that infers a command for an
  unlisted file, as clangd's does) and `ChangedHeaderReindexesOnlyTheDatabasesTUs`.
- `next/T-185-test.patch` - `ShardOfAFileNamedThroughASymlink` (real files, a symlinked
  folder, the shard looked up by both spellings).
- `next/T-187-test.patch` - `NavigationFromShardWithConfigCompileFlags`: a temporary
  project with `compile_commands.json`, two server sessions (the first writes the shard
  under the project's `.cache`), a config provider adding `-DFROM_CONFIG=1`.
- Read for the options: `index/Background.cpp` (`tusReaching`, the load's reindex
  list), `ClangdServer.cpp` (`navigationShard`).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the first version of the T-184 case did not reproduce the finding
  because B.cc and U.cc were indexed in parallel and U.cc wrote B.cc's shard without
  the TU flag; indexing B.cc first sets the case up (its shard checked for the flag
  before the second session). **Would break if:** the background index's write rule
  changed (O-114's (a) rewrites more shards; the case's set-up assertion would then
  say so).
- **Assumed:** the server-level case exercises the shipped path (the server's own
  background index and storage). **Would break if:** the storage fell back to the
  user's cache directory (no `compile_commands.json` found); the case writes one.

## How to verify
- ClangdTests in `src/build-tests` with all eight proposal cases (0170's five, these
  three): 1452 tests, 1444 pass, the 8 failing are exactly the proposal cases.
- The failures: T-184: "Reindexing 2 files that include changed files", B.cc stored
  again; T-185: no shard by the link's spelling; T-187: the second session logs
  "indexed with another compile command" and no "answered from the index shard".
- All eight patches apply alone and together on the two test files at patch 0028
  (`patch -Np1`, a copy in the session's scratch directory).

## Open questions
O-119 (T-184), O-120 (T-185), O-121 (T-187) in the DESIGN ledger.
