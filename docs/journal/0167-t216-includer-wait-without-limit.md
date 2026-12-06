# 0167 - T-216: a header's wait for its includer without a time limit (patch 0027)

- **Date:** 2026-12-06
- **Commits:** the commit naming T-216 (patch 0027, PKGBUILD pkgrel 10)
- **Tier:** 2
- **Decisions:** D-238 (O-108 (d)); DESIGN 7.8; supersedes D-237
- **Done when:** (agreed 2026-12-06, owner: "Agree on done-when for T-216 and T-217";
  `~/opt` reads `build-macos.sh`'s prefix since D-240) a new patch 0027:
  `IncluderFromIndexCDB::getCompileCommand` waits without a deadline, the wait ending
  when the stored shards are loaded (the includer's command, else the guess) or clangd
  stops; its compile database wait in 100 ms steps that ask the same; patch 0023's
  reparse unchanged; ClangdTests: a header asked while a load is held at a gate past 5 s
  gets its includer's command when the gate opens, a stop ends the wait in under 1 s, a
  header no indexed source includes gets the guess once the load ends; ClangdTests
  whole; pkgrel 10 built; `metric.h` opened first on RMO's copy, three sessions on the
  Mac: no guessed parse in clangd's log, 0 diagnostics after the first parse; `make
  test` passes; H-42 moved to pkgrel 10. **Status:** met.
- **Disk:** `packaging/clangd-index-nav/src` 4615536 -> 4652808 KB (`du -sk`; the tree
  extracted again with 0001 - 0027 by `build-macos.sh`, `src/install` replaced); the
  session's scratch directory 412872 KB after the sessions' logs.

> Plain English for a reader who does not read C++ fluently: why a header opened first
> no longer shows wrong errors for a while on a large project, and what ends its wait.

## What + why
A header has no compile command of its own; the patched clangd borrows one from a source
file that includes it, found in the stored index (patches 0006, 0018). At startup the
index first reads its stored files; until then the includer is unknown, and clangd
waited up to 5 s before guessing a command from another file. The guess parses the header
wrongly (21 false errors on RMO's `metric.h`), and patch 0023 parses it again once the
includer is known. On a large project with a scanner slowing file opens the 5 s always
ran out (0164); on a fast load the guess never came. Patch 0027 removes the number: the
wait ends when the stored files are read, or when clangd stops (D-238).

## Concepts (C++) explained
- **A stop condition instead of a deadline**: as in patch 0026, `includerOf` takes a
  function it calls every 100 ms; the header's compile database passes one that is true
  once the server shuts down (`ShuttingDown`, set before the scheduler's threads are
  joined).
- **Who waits**: only the scheduler's thread for that header; the server's own requests
  and the index use the plain compile database (`ClangdServer.cpp`: `SchedulerCDB`), so
  the wait never blocks clangd's main thread.
- **Once per header**: a header that waited once does not wait again at its next edit
  (`WaitedFor`, unchanged).

## Key files walked
- `packaging/clangd-index-nav/0027-clangd-Header-flags-wait-for-a-header-s-includer-wit.patch`:
  - `index/Background.cpp`, `BackgroundIndex::includerOf`: no deadline; the compile
    database's `blockUntilIdle` in 100 ms steps; the stop condition asked between steps
    and while the loads are counted.
  - `index/Background.h`: its declaration and comment.
  - `IncluderFromIndexCDB.h`, `ClangdServer.cpp`: the database takes a stop function;
    the server passes `ShuttingDown`.
  - `unittests/BackgroundIndexTests.cpp`: `noWait` for asks that must not wait,
    `giveUpAfter` in place of durations, and the new
    `IncluderOfWaitsForTheLoadWithoutATimeLimit`.
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 10, patch 0027 and its checksum.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the stored shards' load ends. **Would break if:** the load stalls (a
  starved index thread, 0163's load-131 run); the header then shows nothing until it
  ends, and nothing but closing clangd ends the wait (D-238's case against; T-217's
  `waiting` sign shows it).
- **Risk:** a waiting header holds one of clangd's parse slots; as many headers opened
  first as slots would hold back the sources too (D-238, UNVERIFIED in use).
- **Gap:** the tests run `includerOf` on the background index with stop conditions that
  stand for the server's; the server's own wiring (`ShuttingDown`) is not tested at the
  server level.

## How to verify
- ClangdTests in the test build: 1442 / 1442. `IncluderOfWaitsForTheLoadWithoutATimeLimit`
  (5.8 s): with the load held at a gate, a stop after 300 ms ends the wait in under 1 s
  with no includer; the gate opened after 5.5 s: the includer, and a header no source
  includes gets none at the same moment (asked from a second thread). Mutation (scratch
  probe): the old 5 s put back inside `includerOf` fails the test (no includer).
- Three sessions on the Mac, RMO's copy in the session's scratch directory (scanned by
  G DATA), `metric.h` opened first, pkgrel 10 from `src/install` with pkgrel 9's resource
  directory (the stored commands' own), 13:59 - 14:02, load 9 - 42 after the build: the
  includer known after 7.45, 11.05 and 11.20 s; one parse, with `staging/test/operator.cc`'s
  command; 0 diagnostics at 11.30, 13.98 and 14.97 s; no "no source file includes it" line.
  pkgrel 9 on the same copy: the guess at 5.5 s, 0 diagnostics at 19.0 - 21.3 s (0164).
- `make test` on the Mac with `EMACS_CPP_PATCHED_CLANGD` at `src/install`: 228 tests, 0
  unexpected, 2 skipped.
- Arch: the owner's item H-42 (pkgrel 10); the Mac's `/opt`: H-48.
