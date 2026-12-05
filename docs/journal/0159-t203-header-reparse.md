# 0159 - T-203: a header parsed with a guessed command is parsed again once its includer is known

- **Date:** 2026-12-05
- **Commits:** the commit naming T-203 (patch 0023, PKGBUILD pkgrel 6)
- **Tier:** 2
- **Decisions:** D-230 (O-101 (a)); DESIGN 7.4; T-157 (D-214's deferral) done with it
- **Done when:** (agreed 2026-12-05, owner: "Agree as proposed") a patch written fresh
  (not the prototype) parses an open file again once the index's includers are known,
  only when its command changes; ClangdTests: a header opened before the shards load
  gets its includer's command, a source opened first is not parsed again; S27's H1 site
  on RMO gives the 11 references in three runs on the Mac; `make test` passes; pkgrel
  bumped, built in `~/opt` on the Mac; Arch on an owner item.
- **Disk:** `packaging/clangd-index-nav/src` 4484648 -> 4529200 KB (`du -sk`; the tree
  extracted again with 0001 - 0023 by `build-macos.sh`, nothing added beside it).

> Plain English for a reader who does not read C++ fluently: what clangd now does when
> its index learns which source file includes an open header, and why the request goes
> through Emacs.

## What + why
A header has no entry of its own in `compile_commands.json`; the patched clangd borrows
the command of a source file that includes it, as its background index knows (patches
0006, 0008, 0018). On RMO the index needs longer than patch 0006's 5 s wait to load its
stored shards, so a header opened first is parsed with a command clangd guesses from
file names (no fmt, no project flags) and keeps it until it is edited: `M-?` on
`MetricBase::inner` in `metric.h` answered the declaration only (S26, S27).

Patch 0023 closes that: when the index records includers for headers it did not know,
clangd looks for open files that were given a guessed command and now have an includer
with a command of its own, and parses those again with the includer's command. Source
files have their own command and are never touched.

## Concepts (C++) explained
- **A callback as a `std::function<void()>` option**: the background index gets a function
  to call (`Options::OnIncludersRecorded`), set by the server that creates it; the index
  calls it from its own threads after releasing its locks, so the function may take
  other locks without a deadlock.
- **Main-thread-only scheduler**: clangd's `TUScheduler` keeps its table of open files
  without a lock and so accepts updates only from the thread that reads Emacs's
  messages. The index's thread cannot start a parse itself; it sends Emacs a request
  (`workspace/semanticTokens/refresh`) and clangd handles Emacs's reply on that main
  thread, where the parse is started. The refresh is due anyway: the header's colours
  change with its command.
- **Destruction order**: C++ destroys members in reverse order of declaration; the
  background index is declared first and so destroyed last, after the compile database
  its callback reads. `~ClangdServer` now stops the index explicitly before the others.

## Key files walked
- `packaging/clangd-index-nav/0023-clangd-Header-flags-parse-a-header-again-once-its-in.patch`:
  - `index/Background.{h,cpp}`: `recordIncluders` counts first includers; the callback
    after a shard load and after a source is indexed.
  - `IncluderFromIndexCDB.h` (new) and `ClangdServer.cpp`: the guessed-file set,
    `wouldGetIncluderCommand`, `forget`.
  - `ClangdServer.{h,cpp}`: `Callbacks::onIncluderCommandsKnown`,
    `reparseFilesGivenIncluders`, the destructor.
  - `ClangdLSPServer.{h,cpp}`: the refresh round trip.
  - Two ClangdTests in `BackgroundIndexTests.cpp`.
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 6, patch 0023 and its checksum.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the client answers `workspace/semanticTokens/refresh` (Emacs 31's eglot
  does: every run below logs the reply). **Would break if:** eglot stops announcing
  `refreshSupport`; the header then keeps the guess until edited, as before. **DESIGN
  bet:** D-230, DESIGN 7.4.
- **Assumed:** one outstanding request is enough (a flag set until the reply's handler
  runs). **Would break if:** a client never replies; no later reparse is asked for in that
  session. **DESIGN bet:** DESIGN 7.4.
- **Risk:** a second parse of the header (12 - 13 s of preamble on RMO under load, 4.5 s
  without), answers from the guessed parse until it ends (D-230's case against); the
  mode-line word (D-232) shows it.
- **Risk:** the ClangdTests cover the index and the compile database, not a whole
  `ClangdServer`: a server with a background index stores its shards on the real disk,
  so the round trip is checked by the RMO runs only.

## How to verify
- ClangdTests in the test build (`src/build-tests`): 1439 / 1439; new
  `IncludersRecordedCallback` (one call per first includer, none for a source indexed
  again, one after a shard load) and `HeaderGuessedBeforeTheLoadGetsItsIncluderCommand`
  (a header guessed before the load is reported once the load records its includer,
  then gets the includer's `-I` flag; the source is never reported). Both fail with the
  shard load's call removed (checked).
- S27's H1 site (`metric.h` opened first, `M-?` on `inner`, asked every 2 s) with the
  installed clangd, three sessions on S27's copy of RMO-drafts (probe in the session's
  scratch directory, S27's `nav.el`): the 11 references at 22.7, 22.9 and 22.7 s from
  opening. Each clangd log: guessed command, guessed preamble 0.4 - 0.6 s, shards loaded
  2 - 3 s later, refresh, "Parsing ... again", command from `src/main.cc`, preamble
  94 MB in 12.3 - 13.4 s. Load average 23 - 30 (Spotlight indexing the extracted
  tree, about three cores); an earlier run with the test build at lighter load: 4.5 s,
  the references at 14.9 s.
- `make test` on the Mac with pkgrel 6 in `~/opt`: 224 tests, 0 unexpected, 2 skipped
  (112 s).
- Arch: the owner's item (install of pkgrel 6 and a hand check).
