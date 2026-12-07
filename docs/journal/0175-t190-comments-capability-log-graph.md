# 0175 - T-190: stale comments, the capability, the reindex log, the graph when stale

- **Date:** 2026-12-07
- **Commits:** the commit naming T-190 (`next/T-190-fix.patch`, `next/README.md`, DESIGN,
  TASKS)
- **Tier:** 2 (as the plan proposed; the fix is built with the next pkgrel)
- **Decisions:** D-213 (workspace symbols), D-214 (its case against corrected), D-219
  (every includer reindexed, patch 0022)
- **Done when:** (the row) fixed in the patches or each ruled out with a reason.
  **Status:** all fixed in `next/T-190-fix.patch`; D-214's text corrected in DESIGN.
- **Disk:** `packaging/clangd-index-nav/next` 60 -> 76 KB (`du -sk`).

> Plain English for a reader who does not read C++ fluently: small repairs the review of
> 2026-12-05 found in the clangd patches: comments that describe an older behaviour, a
> setting announced with the wrong kind of value, a log line that counts too many files,
> and work done at every start that is needed only when a file changed.

## What + why
- **Comments.** Since D-119 a mid-word query ranks in two tiers: matches that run
  contiguously from a word start, then the rest (fuzzy matches scattered over word
  starts and matches inside a word). Three comments (`FindSymbols.h`, `index/Index.h`,
  `Protocol.h`) still said "after every fuzzy match", which is wrong for the scattered
  fuzzy matches. `FuzzyMatch.h`'s example of a scattered match used template arguments,
  which D-213 stopped searching (found while reading, not in the review). The options'
  struct sat between `getWorkspaceSymbols` and its own comment. A query with a leading
  `::` names its scope exactly, so `looseScope` does not apply; now said where the
  option is described.
- **The capability.** clangd announced `workspaceSymbolMatchesProvider.middleMatch:
  true` for a field that takes a number; it now announces `3`, the least threshold.
  emacs-cpp tests only that the key is set (`lisp/init-lsp.el`), so either works there.
- **The log line.** "Reindexing N files that include changed files" counted a changed
  source file itself. The walk now returns only translation units reached through an
  include; a changed source is still reindexed (its own shard is stale), as before.
- **The graph.** The reverse include graph (about 8 ms per 1000 TUs, T-190's row) was
  built at every load; it is now built only when a shard is stale.
- **D-214's case against** said a header given a guess while its project loads keeps it
  until the file is reopened; clangd asks the database again at every edit, so it held
  until the first edit after the load (and since T-203 not even that). Corrected in
  DESIGN with the date.

## Concepts (C++) explained
- **Marking nodes in a graph walk**: the walk starts from every stale file and follows
  include edges backwards; a separate flag marks the files reached through an edge, and
  the translation units among them are collected after the walk, so each is listed once.
- **The initialize answer in a test**: the LSP test fixture now keeps the server's answer
  to `initialize`, so a case can read the capabilities.

## Key files walked
- `next/T-190-fix.patch` - `ClangdLSPServer.cpp` (the capability), `FindSymbols.h`,
  `FuzzyMatch.h`, `Protocol.h`, `index/Index.h` (comments), `index/Background.cpp`
  (`tusReaching`), the cases `ReindexLogCountsTheIncludersOfChangedFiles` and
  `WorkspaceSymbolMatchesProviderAnnouncesTheLeastThreshold`.
- Read: `TUScheduler.cpp` (`ASTWorker::update` asks the database at every update), for
  D-214.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a changed source file's own shard queues it for reindexing (its
  DependentTU is itself), so leaving it out of the walk's list changes no reindex.
  **Would break if:** a source's shard named another TU; the existing cases
  (`EveryIncluderOfAChangedHeaderIsReindexed`, `StaleTUWaitsForItsServedReindex`) and the
  new one pass with the change.
- **Assumed:** no client of this clangd needs `middleMatch: true`. **Would break if:** a
  client compared it with `true`; emacs-cpp tests only that the key is there.

## How to verify
- ClangdTests in `src/build-tests` with every `next/` patch: 1460 tests, 1451 pass, the 9
  failing are the proposal cases (0170, 0172, 0174). Without the fix's two source files
  (`index/Background.cpp`, `ClangdLSPServer.cpp` at 0028) both new cases fail: the log
  counted 1 for a changed source alone; the capability had no integer.
- All eleven `next/` patches apply alone and together on the files at 0028 (`patch
  -Np1`, a copy in the session's scratch directory); together they give the patched
  tree's files.
