# 0168 - T-217: a header's wait and its guessed command in the mode line (patch 0028)

- **Date:** 2026-12-06
- **Commits:** the commit naming T-217 (patch 0028, PKGBUILD pkgrel 11, `lisp/init-lsp.el`)
- **Tier:** 2
- **Decisions:** D-238 (O-108 (d)); DESIGN 7.8, 7.3
- **Done when:** (agreed 2026-12-06, owner: "Agree on done-when for T-216 and T-217";
  `~/opt` reads `build-macos.sh`'s prefix since D-240) clangd's file status says while a
  header waits for its includer and, after a parse with a guessed command, which file
  the guess came from; D-232's part of eglot's mode line shows `waiting` or `guessed`
  in the `warning` face, clangd's state in the tooltip; ClangdTests for both states; ERT
  cases from a faked status; a header no source includes shows `guessed` with the
  borrowed file on RMO's copy; built in T-216's pkgrel or the next; `make test` passes;
  H-42 moved to it. **Status:** met.
- **Disk:** `packaging/clangd-index-nav/src` 4624524 -> 4619328 KB (`du -sk`; the tree
  extracted again with 0001 - 0028 by `build-macos.sh`, `src/install` replaced); the
  session's scratch directory 416004 KB.

> Plain English for a reader who does not read C++ fluently: how the mode line now tells
> a header that waits for the index from one parsed with a borrowed, guessed command.

## What + why
Since patch 0027 a header opened first waits, without a time limit, until the stored
index says which source includes it (D-238). Nothing showed during that wait: the
header had no diagnostics and no sign why. And when no source includes the header,
clangd guesses a command from a nearby file; the diagnostics can then be wrong, again
without a sign. Patch 0028 puts both into clangd's file status, and the mode line's
parse sign (D-232) shows them: `waiting` while the header waits, `guessed` after a parse
with a guessed command, with clangd's own words in the tooltip.

## Concepts (C++) explained
- **A report in the request's context**: clangd passes per-request values through a
  `Context`; the scheduler puts an empty `CompileCommandReport` there before it asks for
  the header's command, and the includer database fills it in (`Waiting` when it really
  waits, `Guessed` and the borrowed file when it guessed). A command's own `Heuristic`
  string could not tell an includer's command from a guess; the report can.
- **Where the note goes**: clangd's state reads `running Update` while a parse runs;
  the waiting note is added after it (`running Update, waiting for the index`), the
  guess last (`guessed command: inferred from <file>`). clangd sent no status while an
  action runs; it now sends one when the waiting note is set.
- **The mode line reads words, not codes**: `emacs-cpp-lsp-parse-sign` looks for the
  waiting note first, then for actions before the guess (`parsing`), then the guess
  alone (`guessed`); `idle` and an empty state show nothing.

## Key files walked
- `packaging/clangd-index-nav/0028-clangd-Header-flags-show-a-header-s-wait-for-its-inc.patch`:
  - `GlobalCompilationDatabase.h/.cpp`: `CompileCommandReport`, its context key.
  - `TUScheduler.h/.cpp`: the update task wraps `getCompileCommand` with the report;
    `TUStatus` carries the note; the guess is forgotten when the scheduler's own
    includer lookup then finds a reliable command.
  - `index/Background.h/.cpp`: `includerOf` calls `OnWait` once, when it starts waiting.
  - `ClangdServer.cpp`: the includer database fills the report.
  - `ClangdLSPServer.cpp`: the status filter lets the waiting note through.
  - `unittests/`: the two states.
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 11, patch 0028 and its checksum.
- `lisp/init-lsp.el` - `emacs-cpp-lsp-parse-sign`: `waiting`, `guessed`, `parsing`.
- `test/init-lsp-test.el` - `init-lsp-parse-sign-waiting-and-guessed`: a table of
  states and words, the face and the tooltip.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** clangd's wording ("waiting for the index", "guessed command: ") stays as
  patch 0028 writes it; the mode line matches the text. **Would break if:** a rebase
  changes the words; the ERT table and ClangdTests name both, so either side's change
  fails a test, but not the pair together.
- **Assumed:** a guessed parse stays guessed until patch 0023's reparse with the
  includer's command; the sign then goes. **Would break if:** a header's includer never
  appears in the index (a header no source includes): `guessed` stays, which is right.
- **Gap:** the `waiting` sign only shows when the header's own worker sends a status; a
  wait that never ends (D-238's case against) shows `waiting` until clangd stops.

## How to verify
- ClangdTests in the test build: 1444 / 1444. New: `IncluderOfSaysWhenItWaits`
  (`OnWait` once while stored shards load, never for an answer at once) and
  `TUSchedulerTests.CompileCommandNoteInStatus` (the status shows the wait, then the
  guess with its file); `HeaderGuessedBeforeTheLoadGetsItsIncluderCommand` now checks
  the report too (a guess first, the includer's command after the load).
- On the Mac, RMO's copy in the session's scratch directory, pkgrel 11 from
  `src/install`, 23:41 - 23:44, load 11 - 69 (another job was running): `metric.h` opened
  first showed `waiting` from 0.90 s to 12.20 s, `parsing` to 15.81 s, then no sign; a
  new header no source includes (`t217_unused.h`), two sessions: `waiting` from 0.66 and
  0.69 s, `guessed` from 8.05 and 6.55 s, the tooltip "clangd: guessed command: inferred
  from .../fmt/src/os.cc".
- `make test` on the Mac with `EMACS_CPP_PATCHED_CLANGD` at `src/install`: 229 tests, 0
  unexpected, 2 skipped. `make leftovers-check`: none.
- Arch: the owner's item H-42 (pkgrel 11); the Mac's `/opt`: H-48.
