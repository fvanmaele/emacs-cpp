# 0161 - T-212: a TU indexed with another compile command is reindexed at startup

- **Date:** 2026-12-05
- **Commits:** the commit naming T-212 (patch 0024, PKGBUILD pkgrel 7)
- **Tier:** 2
- **Decisions:** D-235 (T-212 (b)); DESIGN 7.5
- **Done when:** (agreed 2026-12-05, owner: "Agree as proposed") a patch written fresh
  reindexes at startup every TU whose stored command differs from its current command
  and rewrites its headers' shards with that command; ClangdTests: a TU indexed with
  one command and loaded with another is reindexed, its shard and its header's carry
  the new command, a TU with the same command is not reindexed; on the Mac, S28's V1
  site on S27's copy (shards written by another clangd) answers from the index in the
  session after the reindex; `make test` passes; a new pkgrel built in `~/opt`; Arch on
  an owner item.
- **Disk:** `packaging/clangd-index-nav/src` 4478976 -> 4525400 KB (`du -sk`; the tree
  extracted again with 0001 - 0024 by `build-macos.sh`, the test build relinked, nothing
  added beside them); S27's copy in the scratch directory 79412 KB before, its shards
  rewritten in place.

> Plain English for a reader who does not read C++ fluently: what clangd now does at
> startup when a stored shard was written with another compile command, and what the
> check on RMO showed.

## What + why
Patch 0017 (D-212 (5)) lets a source's stored shard answer navigation only while the
command it was indexed with equals the file's current command. That command includes
what clangd adds itself: `-resource-dir` (the path of its builtin headers, with the
LLVM version) and on the Mac `-isysroot` with the SDK's versioned path. The loader
reindexed a file only when its content changed or its indexing had errors, so after an
SDK or LLVM update, a clangd at another path or a preset switch every source answered
from its parse until the file itself changed (S28 finding 1).

Patch 0024 compares, at startup, each loaded source shard's command with the compile
database's current one and reindexes the sources that differ. Their headers' shards are
rewritten too, each header once, by the first such source to reach it, so a header's
stored command follows its includer's (patch 0020 compares those).

## Concepts (C++) explained
- **Context per file**: clangd reads a project's `.clangd` settings through a "context"
  set up for the file at hand; the settings' `CompileFlags` edits are applied while the
  compile database answers. The comparison asks the database under each source's
  context, as the indexing itself does, so a `.clangd` edit is seen the same way by both.
- **A snapshot shared by the filter and the writer**: the indexer decides per file
  whether to collect its symbols (the file filter), and `update()` decides which
  shards to write. Both read the same copy of "headers already rewritten" taken when
  the source's indexing starts: a header written without its symbols would erase them.

## Key files walked
- `packaging/clangd-index-nav/0024-clangd-Index-reindex-a-TU-whose-stored-command-diffe.patch`:
  - `index/Background.cpp`: `loadProject` (the comparison through `shardCommandMatches`,
    the log line "Reindexing N files indexed with another compile command"), `index()`
    (`takeCommandChanged`, the file filter), `update()` (the rewrite, the set of
    rewritten files).
  - `index/Background.h`: `CommandChanged`, `RewrittenForCommand`, `update()`'s new
    parameter.
  - `unittests/BackgroundIndexTests.cpp`: the new test, a store counter in the test
    storage, patch 0021's test holding the third context call (the load asks two now).
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 7, patch 0024 and its checksum.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the compile database answers at load time with the command the indexer
  will use (same database, same context). **Would break if:** a command depended on
  something read later (a `.clangd` file created after the load); that TU is reindexed
  at the next start. **DESIGN bet:** DESIGN 7.5.
- **Risk:** one reindex of every source after an SDK or LLVM update; on RMO-drafts 18
  TUs in 77 s at a load average of 58, sources answering from their parse meanwhile
  (patch 0021). UNVERIFIED on a real Command Line Tools update (the check used shards
  written by a clangd at another path, the same mechanism).
- **Risk:** a header reached only by sources whose command did not change keeps its
  old command; 27 of 4273 shards on RMO were not rewritten.

## How to verify
- ClangdTests in the test build: 1440 / 1440; new `ShardOfAnotherCommandIsReindexed`
  (A and C loaded with `-DTWO` after `-DONE`: each stored once, their header once, all
  three with `-DTWO`, the header's symbols kept; B with its command unchanged not
  stored). It fails with the comparison turned off (A, C and the header not stored) and
  with the rewrite turned off (the header not stored, `-DONE` kept); checked.
- On the Mac, S27's copy of RMO-drafts (its shards from the S27 prototype, another
  resource directory), S27's `nav.el` through a probe in the session's scratch
  directory:
  - pkgrel 6: V1 `M-.` 27.6 s and C2 `M-?` 15.4 s, both from the parse ("the shard was
    indexed with another compile command");
  - pkgrel 7, one session until the index's progress ended (116 s): "Reindexing 18 files
    indexed with another compile command", indexed 17:55:36 - 17:56:53; 4246 of 4273
    shards rewritten, `metric.h`'s and `s26_sites.cc`'s naming the installed
    `-resource-dir`;
  - pkgrel 7, the sessions after: V1 `M-.` 4.1 and 4.5 s, C2 `M-?` 4.3 s, all from the
    index (the shard load's time), no shard declined.
  S28's V1 site is `M-?` on a method, sent to the parse by patch 0016 until patch 0025
  (T-213); it is checked on these rewritten shards with that patch (0162).
- `make test` on the Mac with pkgrel 7 in `~/opt`: 224 tests, 0 unexpected, 2 skipped
  (108 s).
- Arch: the owner's item H-42 (install and its checks).
