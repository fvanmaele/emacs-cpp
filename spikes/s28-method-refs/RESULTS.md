# S28 results - method references from the index with overrides from its relations (T-209)

**Verdict: PASS.** Criteria 1 - 3 hold in all three runs of the second round (17:07);
criterion 4 recorded. The first round (16:57) is discarded: a setup fault in the
harness (finding 1), not the prototype. Next step to the owner as O-105.

## Runs
On the Mac, `run.sh 3`, on S27's copy of RMO-drafts 5c19aeb (preset `port-debug`, its
shards written by the S27 prototype), every session a fresh Emacs (shipped config) and
clangd, the source `src/s26_sites.cc` opened first. Prototype: clangd 23.1.5 with patches
0001 - 0023 and the S28 edit in `findReferencesToIndexedSymbols` (`XRefs.cpp`), built in
the session's scratch directory (683 s).
- 16:57 - 17:03 (load 24 before, 4 after; Spotlight indexing the clangd trees):
  discarded, finding 1. V1 and C1 answered from the parse (7222 - 9794 ms), V3
  "differed" from an expected list that was wrong (finding 2).
- 17:05: stock clangd 23.1.6 (MacPorts) on S26's stock copy, V2 and V3 once each: the
  reference answers of the header sites (finding 2).
- 17:07 - 17:11 (load 4.4 before, 4.5 after), with `S28_RESOURCE_DIR` set: the table.

## Table (17:07; ms from the query, path in brackets)

| site | run 1 | run 2 | run 3 | locations |
|---|---|---|---|---|
| V1 `m.inner` (source) `M-?` | 4930 [index] | 3874 [index] | 4358 [index] | 11, as stock |
| V1 index answer after the shards loaded | 1.05 s | 0.99 s | 1.03 s | |
| C1 `m.norm` (source) `M-?` | 3998 [index] | 3882 [index] | 4586 [index] | 13, as stock |
| C1 index answer after the shards loaded | 1.13 s | 1.06 s | 0.99 s | |
| V2 pure virtual in `metric.h`, opened 20 s after the source | 15 [index] | 16 [index] | 17 [index] | 11, as stock |
| V3 override in `metric.h`, likewise | 18 [index] | 20 [index] | 17 [index] | 11, as stock |
| U unsaved call to `inner` in the source | 8023 [ast] | 8570 [ast] | 9410 [ast] | 12: V1's and the unsaved call |

Repeats: 3 - 5 ms everywhere. "As stock": the same distinct locations as stock clangd
(V1, C1: S26's lists; V2, V3: the 17:05 stock session). The index answer times are
clangd's log, from "BackgroundIndex: serving version 1" after "loading index from disk"
to "References in ... answered from the index shard".

## Criteria
1. **Locations: PASS.** Every site gives stock's distinct locations in every run.
2. **Path and time: PASS.** V1 and C1's first `M-?` comes from the index 0.99 - 1.13 s
   after the shards loaded (limit 1.5 s), 3.9 - 4.9 s after the query; from the parse
   it took 7.2 - 9.8 s (the discarded round) and 6 - 10 s in S26.
3. **Unsaved call: PASS.** The inserted, unsaved `(void)m.inner(u, u);` is in every U
   answer (`src/s26_sites.cc:18:12`): the file's text differs from its shard, so the
   parse answers (patch 0001), with stock's code.
4. **Recorded:** the prototype's relation lookups (the method's kind, `relations` down,
   `reverseRelations` up, recursively) take 11 - 69 us per query. V1, V2: 2 override
   locations (`OperatorMetric::inner`, `EuclideanMetric::inner`), V3: 1 overridden
   method (`MetricBase::inner`), C1: none.

## Findings
1. **A shard written by a clangd at another path never answers navigation for its
   source, and is not reindexed.** The stored compile command keeps the command line
   clangd ran, with its own `-resource-dir`; patch 0017 compares it with the current
   one. The copy's shards name the S27 prototype's build, the S28 binary another: in the
   first round every source shard was declined ("the shard was indexed with another
   compile command", `s26_sites.cc` read with a decoder of the shard's string table).
   The loader checks only digests and errors (`index/Background.cpp`, `loadProject`),
   so no session rewrites the shard. The second round passes `--resource-dir` with S27's
   build directory (the builtin headers are identical, `diff -rq`). The installed clangd
   keeps its path across pkgrel bumps (`~/opt`, `/opt`); an LLVM version bump
   (`lib/clang/23` to `24`) or a clangd at another prefix declines every source until
   the file changes: T-212.
2. **V3's answer differs from V1's, in stock too.** On an override stock gives its own
   references and those of the method it overrides, not the sibling override:
   `lumping.cc:389:45` (a call through `OperatorMetric`) instead of `metric.h:77:25`
   (`EuclideanMetric::inner`). The first round's expected list was V1's (RUN.md's "V1,
   V2, V3: 11" counted, not listed); the stock session gave the list, the prototype
   matches it.
3. **Headers opened after the source answer from the index too.** V2 and V3, asked 20 s
   after the source opened, answered in 15 - 20 ms with stock's locations while the
   header's own parse was still running (S26: 15.3 s stock, 18.8 s patched, from the
   parse).

## Disk
The session's scratch directory, `du -sk`: 4231380 KB before the clone, 6871412 KB after
it (the clone shares its blocks on APFS; `du` counts them), 7721744 KB after the build;
`s28/` is 3433996 KB. The copy's directory grew from 78556 to 79412 KB (clangd's logs).
