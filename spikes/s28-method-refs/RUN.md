# S28 - method references from the index with overrides through its relations (T-206)

**Question.** Can the patched clangd answer `M-?` on an instance method from the index,
adding its overrides and the methods it overrides through the index's relations, with
stock's locations and without waiting for the file's parse (D-229, O-99 (a); S26
findings 1 - 2)?

## Step 1: relations in RMO's shards (2026-12-05, done)
On S26's patched copy of RMO-drafts (preset `port-debug`, 4246 shards written by the
patched clangd 23.1.5 pkgrel 5), read with `dexp` built from the same tree (S27's
scratch build):
- `metric.h`'s shard (`metric.h.8F37D40335AF674F.idx`: 18 symbols, 82 references, 8
  relations) holds `rmo::MetricBase::inner` (`EE47A372EB7EE830`) `overridden_by`
  `rmo::OperatorMetric::inner` (`metric.h` line 52) and `rmo::EuclideanMetric::inner`
  (line 77), and `rmo::MetricBase` `base_of` both classes. A `grep` of the copy finds
  no other override of `inner` and no other class derived from these three.
- Cross-check through eglot, `textDocument/implementation` at V1 (`m.inner(u, u)` in
  `src/s26_sites.cc`), the patched clangd: the same two locations; asked at once after
  opening it took 9.6 s (it waits for the parse, as `M-?` does), 25 s later 3 ms.
- Where clangd keeps them (read in `index/FileIndex.cpp`, `FileShardedIndex`): a
  relation is stored in the shard of its subject's file and of its object's file, so an
  override's shard carries it even when the base's header shard was written by a TU that
  never saw that override. The index answers both ways: `relations` (base to overrides)
  and `reverseRelations` (override to base, `OverriddenBy` only; `index/Index.h`,
  implemented by `Dex` and `MergedIndex`).

## Criteria (agreed 2026-12-05, owner: "O-102 (a)", D-231)
Prototype: in the patched clangd's references path (patch 0016, D-212 (4)), an instance
method answers from the index once its shards have loaded: its own references, those of
its overrides (`relations`, recursively) and of the methods it overrides
(`reverseRelations`, recursively), as stock's `findReferences` gathers them from the
parse. Sites: S26's V1 and C1 (`src/s26_sites.cc`, the source opened first), S26's V2
and V3 (`metric.h`, opened after the source). Three runs on the Mac.
1. Locations: every site gives stock's distinct locations (V1, V2, V3: 11; C1: 13) in
   every run.
2. Path and time: V1 and C1's first `M-?` is answered from the index ("answered from
   the index shard") at most 1.5 s after the shards have loaded (clangd's log), not
   after the parse (6 - 10 s after opening in S26).
3. A call to `inner` typed into the open source and not saved is in the answer (the
   unsaved file falls back to the parse: patch 0001 answers only while the shard's
   digest equals the file's text).
4. Recorded: the time the relation lookups take; `textDocument/implementation` stays
   with the parse (not in scope).
PASS: criteria 1 - 3 in all three runs.

## Run
S27's work directory (its indexed copy of RMO-drafts), the prototype built in a scratch
directory, `S28_RESOURCE_DIR` the resource directory of the clangd that wrote the copy's
shards (RESULTS.md finding 1):
```
S28_WORK=<S27 work dir> S28_CLANGD=<prototype>/bin/clangd \
    S28_RESOURCE_DIR=<S27 build>/lib/clang/23 sh spikes/s28-method-refs/run.sh 3 </dev/null
```
With `S28_STOCK=<stock clangd> S28_STOCK_WORK=<S26 stock work dir>` and `RUNS` 0, the
stock answers of V2 and V3 only. The prototype's edit, on patches 0001 - 0023:
`prototype.diff` (spike code, never promoted). Results: RESULTS.md.
