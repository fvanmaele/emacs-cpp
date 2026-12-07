# 0174 - T-189: ClangdTests cases for the untested paths; a destructor's wrong answer

- **Date:** 2026-12-07
- **Commits:** the commit naming T-189 (`next/T-189-test.patch`, `next/T-222-test.patch`,
  `next/README.md`, TASKS, DESIGN)
- **Tier:** 2 (as the plan proposed; the cases are built with the next pkgrel)
- **Decisions:** none; O-126 asked (T-222)
- **Done when:** (the row) each path has a ClangdTests case or a reason. **Status:** met:
  five cases, one wrong answer found (T-222), four reasons below.
- **Disk:** `packaging/clangd-index-nav/next` 40 -> 60 KB (`du -sk`); `src/build-tests`
  relinked in place; the server case writes its project and shard in a temporary
  directory and removes it.

> Plain English for a reader who does not read C++ fluently: the review of 2026-12-05
> listed parts of the clangd patches no test runs. Each now has a test, or a reason why
> a test would not hold; one of the new tests showed a wrong answer.

## What + why
A path without a test can break at the next rebase or fix without anyone noticing. The
cases sit in `packaging/clangd-index-nav/next/T-189-test.patch` beside the proposals'
failing cases; unlike those, they pass on pkgrel 11 and go into the next pkgrel with the
fixes (`next/README.md` says so).

| path (review 0156) | case or reason |
|---|---|
| 0001's server option, 0002's race | `NavigationFromIndexOnlyWithItsOptionAnsweredOnce`: a real project and server; without the option the index never answers; with it, the AST worker held, the index answers and the request's callback runs once |
| 0005's includer from the index | `IncluderWithoutACommandLeavesTheGuess`: the includer the index knows left the database: the header keeps the guess, reported as one (T-156's case today) |
| 0007's order (the load's counter drops before the rebuild) | reason: only the time order shows it; a case would need a hook inside the load's rebuild, test-only code in the series; `IncludersRecordedCallback` checks the includer is known when the load reports it |
| 0009 when the file still has errors | `ShardStillWithErrorsIsReindexedAtEveryStart`: three starts, three reindexes, the shard still flagged |
| 0014's thread, cancel and join | the first case covers the thread's answer and the join after it; `WaitForLoadedShards` and `WaitForLoadedShardsStopsWhileTheDatabaseIsBusy` the cancel and stop; reason for a server destroyed mid-wait: it needs a database busy for ever and the AST held at once, and the hold then blocks the destructor itself |
| 0016's destructors and conversion functions | `ConversionFunctionPointsAreLeftToTheAST`: at a call and at the definition the index declines; destructors: T-222 |
| 0017 / 0020 at the server | reason: a changed command now queues the TU at startup (0024), and the server declines it as queued before the command check runs; the check is reached when the index's and the server's commands differ without a reindex, which is T-187's case (`next/T-187-test.patch`); the functions: `ShardOfAnotherCommandDoesNotAnswer`, `HeaderShardOfOtherFlagsDoesNotAnswer` |
| 0021's failed reindex | `FailedReindexIsDeclinedForTheSession`: the file gone when its reindex runs; declined as "its reindex failed", also when asked again |
| 0022's linear cost | reason: a time limit in a unit test fails on a loaded machine; S24 measured the walk on 1000 synthetic TUs (0148), T-190 holds the graph's cost at every load |

## Concepts (C++) explained
- **Holding a thread by its name**: clangd runs each open file's parse and requests on a
  thread named `ASTWorker:<file>`, and asks the test's context provider for the file's
  context at the start of every task there. The server case waits inside the provider
  on that thread only, until the log says the index answered; the race then has one
  winner every time, without timing.
- **Counting callbacks after the join**: the case counts the request's callback calls
  after the server is destroyed, which joins every thread, so a second, late answer
  would be counted.

## Key files walked
- `next/T-189-test.patch` - the five cases, a log collector (`T189Log`).
- `next/T-222-test.patch` - `DestructorNameAnswersTheDestructorsReferences`.
- Read: `ClangdServer.cpp` (`runNavigationFromIndex`, the first-answer wrapper),
  `IncluderFromIndexCDB` (`ClangdServer.cpp`), `index/Background.cpp`
  (`indexFileTask`, `reindexPending`), `XRefs.cpp` (the method kinds),
  `TUScheduler.cpp` (`ASTWorker::runTask`).

## Results
- ClangdTests in `src/build-tests` with every `next/` case: 1458 tests, 1449 pass; the 9
  failing are the 8 proposal cases (0170, 0172) and T-222's.
- The three cases with threads, 20 repeats each: 60 of 60 pass.
- T-222: at `~Ba|se` and `~|Derived` the index lists the class's references (5 and 7
  locations), the parse the destructor's (4 and 5).
- Every `next/` patch applies alone and all ten together on the two test files at patch
  0028 (`patch -Np1`, a copy in the session's scratch directory); the result holds the
  same 61 cases as the patched tree.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the AST worker's thread keeps its name `ASTWorker:` and asks the context
  provider for each task. **Would break if:** clangd renamed it; the hold would then
  never apply, and the case would fail when the AST answers first (the index line
  missing), not pass silently.
- **Assumed:** removing a command from the database leaves the index's includer record
  (the 0005 case checks the record first). **Would break if:** a fix for T-156 forgot
  the includer on that change; the case then shows "no source file includes it", and
  is changed with that fix.

## Open questions
O-126 (T-222).
