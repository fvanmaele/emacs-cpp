# 0163 - T-214: the navigation wait for the stored shards without a time limit (patch 0026)

- **Date:** 2026-12-06
- **Commits:** the commit naming T-214 (patch 0026, PKGBUILD pkgrel 9)
- **Tier:** 2
- **Decisions:** D-236 (O-106 (d)); DESIGN 7.7; amends D-212 (1)
- **Done when:** (agreed 2026-12-06, owner: "agree to done when") a new patch 0026:
  navigation from the index waits for the stored shards with no time limit, the wait
  ending when they are loaded and checked, the parse has answered, the request is
  cancelled or the server stops; the compile database's wait checks the same conditions
  every 100 ms; ClangdTests: the wait ends in each of those four cases; ClangdTests
  whole; pkgrel 9 built to `~/opt`; S28's V1 and C1 sites, three cold runs on the Mac:
  stock's locations, from the index in every run where the load and check end before
  the parse; `make test` passes; H-42 moved to pkgrel 9. **Status:** met; the server's
  own combination of the conditions is not tested at the server level (below).
- **Disk:** `packaging/clangd-index-nav/src` 4476800 -> 4530488 KB (`du -sk`; the tree
  extracted again with 0001 - 0026 by `build-macos.sh`, the test build relinked);
  `~/opt/clangd-index-nav` 135344 KB before and after; the check's copy of RMO-drafts
  in the session's scratch directory, 77404 KB after its index.

> Plain English for a reader who does not read C++ fluently: why the first `M-.` or
> `M-?` after clangd starts no longer gives up on the index after 5 s, and what ends the
> wait instead.

## What + why
Navigation from the index answers only once clangd has loaded the shards it stored in
an earlier session and checked them for files changed since (D-212 (1), patch 0021).
Patch 0014 gave that wait 5 s. On RMO on the Mac the load and check take 3.4 - 6.5 s
(0162), so in about half the sessions the first query fell to the file's parse, 9.9 -
12.5 s after it was asked. Raising the number (O-106 (a)) or making it a setting was
ruled out: any fixed limit depends on the project and the machine (the owner,
2026-12-06). Patch 0026 removes the limit. The wait now ends on events: the shards are
loaded (the index answers), the parse answered first (the index lost the race), the
request was cancelled, or clangd stops.

The same patch fixes a smaller fault found while reading the wait: before counting the
loads it waited for the compile database to finish announcing projects, through a call
that takes only a deadline and never asked whether the request was answered, cancelled
or the server stopping. A stopping clangd could wait out the whole limit there. That
wait is now taken in 100 ms steps, each followed by the same question.

## Concepts (C++) explained
- **A stop condition instead of a deadline**: `waitForLoadedShards` takes a function
  it calls every 100 ms; when it returns true, the wait gives up. The server's function
  is `ShuttingDown || isCancelled() || Answered()`, unchanged from patch 0014.
- **Cancellation through the context**: clangd gives each request a context holding a
  shared cancel flag; `$/cancelRequest` (eglot sends it on `C-g`) sets the flag. The
  thread that waits for the index holds a copy of the request's context, so it sees the
  same flag (`Context::clone` shares the data; `isCancelled` reads the flag).
- **Why no hang**: Emacs asks `M-.` and `M-?` with no timeout of its own and waits until
  clangd answers or `C-g`; a waiting clangd thread therefore lives no longer than Emacs
  waits.

## Key files walked
- `packaging/clangd-index-nav/0026-clangd-Index-navigation-wait-for-the-stored-shards-w.patch`:
  - `index/Background.cpp`, `BackgroundIndex::waitForLoadedShards`: no deadline; the
    compile database's `blockUntilIdle` in 100 ms steps; the stop condition asked
    between steps and while the load is counted.
  - `index/Background.h`: its comment.
  - `ClangdServer.cpp`, `ClangdServer::waitForNavigationIndex`: `NavigationIndexWait`
    and its log line removed; the four callers pass only the answered check.
  - `unittests/BackgroundIndexTests.cpp`: `WaitForLoadedShards` rewritten, a new
    `WaitForLoadedShardsStopsWhileTheDatabaseIsBusy`, a `giveUpAfter` stop condition
    so that a failing test gives up instead of hanging.
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 9, patch 0026 and its checksum.
- Read, not changed: Emacs 31.1's `eglot.el` (`eglot--request`: no timeout,
  `:cancel-on-quit` sends `$/cancelRequest` while `eglot-advertise-cancellation`, default
  t) and `jsonrpc.el` (no timer when the timeout is nil); clangd's
  `support/Cancellation.cpp` and `support/Context.cpp`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a navigation request always ends: the parse answers (also with an
  error), the user cancels, or clangd stops. **Would break if:** a client sent
  navigation requests with a timeout and no cancel (jsonrpc sends no cancel on its own
  timeout); the thread would then wait until the shards load or the parse ends. eglot's
  `M-.` and `M-?` have no timeout. **DESIGN bet:** D-236.
- **Gap:** the tests run the wait on the background index with stop conditions that
  stand for the server's three (answered, cancelled, stopping); the server's own
  combination is patch 0014's code, not tested at the server level (no server-level
  test of navigation from the index exists; the server's shards are on disk).
- **Left:** `includerOf`'s own 5 s for a header's flags (patches 0006, 0018) is the same
  kind of fixed number, and its compile database wait the same unstoppable one; not in
  T-214 (DESIGN 7.7, put to the owner).

## How to verify
- ClangdTests in the test build: 1441 / 1441. `WaitForLoadedShards`: no project, no
  wait; a load held at a gate: a stop after 300 ms ends the wait in under 1 s, a stop
  already true at once, a cancel of the request's context after 300 ms ends it in under
  1 s, and the gate opened after 300 ms ends it with the shards in the index.
  `WaitForLoadedShardsStopsWhileTheDatabaseIsBusy`: a busy compile database and a stop
  after 300 ms: under 1 s. Mutations (scratch probe): the database's wait in one call
  of 2 s fails the busy-database test (2002 ms); the stop not asked while loading hangs
  `WaitForLoadedShards` (its only exit), stopped by hand.
- `make test` on the Mac with pkgrel 9 in `~/opt`: 224 tests, 0 unexpected, 2 skipped
  (117 s at a load average of about 50).
- S28's sites on a fresh copy of RMO-drafts (made as S27's `run.sh` makes it, indexed
  by pkgrel 9 in 98 s), probes in the session's scratch directory:
  - 03:05, load 16 - 33, three rounds: V1 and C1 from the index with stock's locations
    (11 and 13) in all six, 3.9 - 4.6 s after the query, 1.01 - 1.23 s after the shards
    loaded; none past 5 s, so pkgrel 8 would have answered them too.
  - 03:06, 16 busy loops added at normal priority (load 131 with Spotlight and G DATA
    scanning the newly extracted LLVM tree): the first session connected after 30 s and
    got the parse's 1 location after 378 s, the shards never loaded (clangd's index
    runs at macOS's background priority and starved); stopped, not counted.
  - 03:17, load 105 (Spotlight, G DATA), no busy loops, three rounds: V1 and C1 from the
    index with stock's locations in all six, 4.2 - 5.7 s after the query, 1.04 - 1.29 s
    after the shards loaded. Round 1's V1: request at 03:17:14.130, shards served
    03:17:18.561, answer from the index at 03:17:19.852 (5721 ms): pkgrel 8's wait would
    have ended about 03:17:19.13 and left it to the parse.
  - 03:20, load 8 - 67, three rounds of S28's other sites: V2 and V3 (in `metric.h`,
    opened 20 s after the source) from the index with stock's 11 locations in 14 - 26
    ms; U (a call typed into the source, not saved) from the parse with stock's 12
    locations, the unsaved call among them, in 9.4 - 9.7 s.
- T-213's criteria (0162) with pkgrel 9: 1 (stock's locations) at all five sites in all
  15 sessions; 2 (V1 and C1 from the index at most 1.5 s after the shards load) in all
  12 sessions of V1 and C1 (1.01 - 1.29 s); 3 (the unsaved call) in all three U
  sessions. T-213 is done with this entry.
- Arch: the owner's item H-42 (pkgrel 9).
