# 0179 - T-223: a header shard's staleness, O-114's (a) and (b) measured on RMO

- **Date:** 2026-12-07
- **Commits:** the commit naming T-223 (this entry, TASKS, DESIGN); the prototype was
  never committed
- **Tier:** 1 (a measurement; prototypes in a scratch build)
- **Decisions:** D-244 (measure first), O-114 (asked again with these numbers)
- **Done when:** (the row, agreed with the plan 2026-12-07) on RMO's copy, three practical
  header changes (a leaf header, a mid-level one, a widely included one); for (a) the
  extra shards a reindex rewrites and the reindex's time with and without them; for (b)
  the closure's size per opened header and the check's time per query (median of 20);
  O-114 asked again. **Status:** measured; O-114 asked again (DESIGN).
- **Disk:** the probe's runs in the session's scratch directory, 500 MB by `du -sk`
  (each run's used index kept, 22 MB each); nothing in the repository.

> Plain English: clangd stores one index file (a shard) per source and header. A
> header's shard records what its names meant when it was indexed, which depends on the
> headers it includes. When one of those changes, the next start reindexes every source
> that includes it, but rewrites only the changed header's shard and the sources' own,
> so a header between them keeps answering with the old meaning (T-179). Option (a)
> rewrites those in-between headers' shards during that reindex; option (b) checks, on
> every query from a header, whether anything it includes changed. Both were built as
> throwaway prototypes and timed.

## What + why
D-244 had (a) and (b) measured before the ruling. The prototype (scratch only, removed
after the runs, the build rebuilt without it) sat in pkgrel 11's tree, gated by
environment variables so one binary ran both ways:
- **(a)** at the shard load, every header above a stale file (walked backwards over the
  stored include edges) is marked; a reindexed TU collects and writes a marked header,
  the first TU to meet it only (`BackgroundIndex::index()`, `update()`).
- **(b)** in `ClangdServer::navigationShard`, after the header's command check: the
  header's include closure (the stored edges, in memory) walked, then each file read and
  hashed and compared with the digest the index holds for it (`digest` serial, `pdigest`
  with `llvm::parallelFor` as the shard load's own check does, or `stat` only, the floor
  of a check by file times).

The cases, from the include graph the shards store (read with a script in the session's
scratch directory; 18 TUs, 42 of RMO's own headers): a leaf header (`ropt/observer.h`,
includes no project header), a mid-level one (`ropt/oracle.h`) and the most included one
(`option_types.h`, 16 of 18 TUs); the change added one inline function after the include
guard. Driver: S23's `lsp.py`, one clangd per run with the config's flags, the index
restored from a copy before each run.

## Results
**(a)**, 3 runs each, off and on alternating; "reindex" is the time from "Enqueueing 20
commands" to the last TU's end (the 8, 11 or 16 TUs reaching the change are reindexed
either way, D-219); "index" the sum of the TUs' own times; medians:

| changed header | headers above | their shards | reindex off | reindex on | index off | index on | load |
|---|---|---|---|---|---|---|---|
| `ropt/observer.h` | 3 | 33 KB | 14.8 s | 15.1 s | 77.2 s | 78.6 s | 6.3 - 7.9 |
| `ropt/oracle.h` | 8 | 98 KB | 18.7 s | 19.1 s | 131.5 s | 133.1 s | 7.5 - 13.2 |
| `option_types.h` | 25 | 254 KB | 27.5 s | 30.6 s | 193.2 s | 245.4 s | 11.8 - 14.7 |

Runs: reindex off 14.8 / 14.2 / 16.7, 18.7 / 18.9 / 18.3, 24.6 / 27.5 / 29.8 s; on 15.1 /
14.4 / 15.2, 19.1 / 17.2 / 20.2, 28.6 / 33.4 / 30.6 s. The shard writes themselves take at
most 3.0 s summed over 16 TUs, either way. The extra index time for `option_types.h` (+27 %
summed, +11 % in wall time) is mostly the prototype's: every TU started with the whole mark
set collects all 25 headers, though only the first writes them; a patch that gives each
marked header to one TU collects each once (UNVERIFIED). The load average rose from 6 to 15
during the batch (other work on the Mac); the last case is noisy.

**(b)**, 20 definition queries from the opened header, one at a time, medians (range):

| opened header | above | closure | read + hash | parallel | `stat` |
|---|---|---|---|---|---|
| `ropt/observer_table.h` | `observer.h` | 1402 files | 270 ms (264 - 313) | 104 ms (89 - 125) | 92 ms (87 - 108) |
| `ropt/fas.h` | all three | 2777 files | 547 ms (539 - 604) | 185 ms (172 - 236) | 169 ms (165 - 203) |
| `gpe/residual.h` | `oracle.h` | 3127 files | 648 ms (617 - 750) | 260 ms (216 - 292) | 192 ms (183 - 236) |

The walk over the stored edges is 0.5 - 1.3 ms; the rest is the files. Each file gets its
own file-system view, as the shard load's check does; S23 timed a bare `stat` of 2629 -
3902 files at 2.6 - 15.4 ms (0145), so the `stat` column is mostly that overhead. A first
batch sent the queries back to back: after the parse the AST answers at once and the 19
checks ran together, 2.3 - 4.7 s each; discarded.

Found on the way:
- **(b) needs new stored data to be right.** The prototype compares with the digests the
  index holds, and the startup reindex updates the changed header's digest while the
  header above keeps its old shard: after that reindex (b) finds nothing changed, which is
  T-179's case. A correct (b) stores, per header shard, what its closure was (each file's
  digest, or one hash over them), S23's finding ("a shard records only its direct
  includes, without their digests"). What (b) catches that (a) does not: a header saved
  during the session (S23's case 1c), which clangd never reindexes before the next start
  (`ClangdServer::onFileEvent` is empty).
- **Two of the five headers tried never reach either check:** `ropt/solver.h` and
  `ropt/manifold.h` answer from the parse, "its shard was indexed with other flags than
  `staging/test/positive.cc`'s (`operator.cc`'s) current command", T-183's mismatch of
  recorded includer and shard writer (dropped, D-230). On RMO, T-179's wrong answers reach
  only the headers whose shard writer is their recorded includer.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a change made while clangd is stopped is the case that matters; clangd
  reindexes only when shards load. **Would break if:** a reindex on file events is built
  (D-217's (e), open): (a) would then have to mark at that reindex too.
- **Assumed:** one added inline function stands for a practical header change; the
  reindex cost depends on which TUs include the header, not on the edit.
- **Risk:** the Mac's numbers only, under load 4 - 15 and G DATA's scan (D-057: budgets
  bind on Arch).

## How to verify
- `python3 -I t223-graph.py <index dir> <project>/` lists RMO's headers with the TUs and
  headers above each; with header paths, the headers above it.
- `python3 -I t223-run.py <lsp.py dir> <copy> <clangd> <pristine index> <out> a 3
  <header> ...` and `... b 20 <header> ...` (both in the session's scratch directory)
  rerun the measurements with a clangd built from the prototype diff kept there
  (`t223-tree-with-proto.diff`, over pkgrel 11 with T-190's fix and T-189's cases).
