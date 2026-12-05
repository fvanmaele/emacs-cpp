# 0157 - S27: FAIL, a header never answers from the index; S28's relations

- **Date:** 2026-12-05
- **Commits:** the commit naming S27 and S28 (spike code, results, ledgers)
- **Tier:** 3 (spike S27; S28's first step)
- **Decisions:** none; O-101 (after S27) and O-102 (S28's criteria) to the owner;
  D-228 and D-229 as ruled
- **Done when:** T-204: S27 RESULTS.md with PASS or FAIL. T-206: the relations step
  recorded and S28's criteria proposed.
- **Disk:** S27's work directory 77416 KB after indexing, 78556 KB after the runs; the
  prototype's tree 2640024 KB (an APFS clone) and build 806228 KB (`du -sk`); all in the
  session's scratch directory; the system TMPDIR gained no preamble file from S27.

> Plain English for a reader who does not read C++ or Emacs Lisp fluently: what the
> prototype changed in clangd, what the runs showed, and why a header still does not
> answer from the index.

## What + why
S26 found that a header opened first in a session (before any source file) is parsed
with a guessed compile command and answers `M-?` wrong for the whole session, and that
on RMO-drafts navigation in a header never answers from the index (O-100). The owner
ruled (c) with a spike first (D-228). S27's prototype, built from the patched tree in the
session's scratch directory, (a) parses open files again once the background index has
recorded which source includes which header, and (b) records as a header's includer the
source whose command the header's shard was written with.

Criterion 1 held in all three runs: `M-?` in the header gave all 11 references 14 - 21 s
after opening. It turned out that patch 0006's existing 5 s wait already gives the header
its includer's command when the shards load in time (3 of 6 sessions); the reparse fixed
the other 3, at the cost of a second parse of 11 - 13 s. Criterion 2 failed in all three
runs: clangd answers from a parse it already has (even one built on the older, guessed
preamble) before the index thread is consulted, so `M-.` in the header gave 0 locations
for 8 - 20 s and never came from the index. Criterion 3: every source site gave S26's
locations; two first `M-?` times were over S26's maximum, both the preamble's own time.
Part (b) never acted: stored commands keep no file name, so the prototype could not
read the shard's writer (a fault of the prototype, recorded, not retried). O-101 asks
what follows.

S28's first step (D-229): RMO's shards hold the `OverriddenBy` relations of
`MetricBase::inner` to both overrides, read with `dexp` from S27's build;
`textDocument/implementation` gives the same two (after 9.6 s, waiting for the parse).
Its criteria are proposed in `spikes/s28-method-refs/RUN.md` (O-102).

## Concepts (C++, clangd) explained
- **Preamble**: clangd compiles a file's `#include` lines once into a preamble (94 MB for
  RMO's headers, 9 - 13 s) and rebuilds the rest on top. When the command changes, it
  keeps serving reads from the older preamble until the new one is built.
- **Race (patch 0002)**: the patched clangd starts an index answer and a parse answer at
  once and takes the first; a parse already in hand always wins.
- **Relation**: the index records "B::f overrides A::f" as `A::f overridden_by B::f`,
  stored with both files' shards.

## Key files walked
- `spikes/s27-header-command/run.sh`, `nav.el`: a copy of RMO-drafts as S26's, indexed by
  the prototype, then per site a fresh Emacs and clangd; header sites ask every 2 s.
- `spikes/s27-header-command/RESULTS.md`: the table and findings 1 - 5.
- `spikes/s28-method-refs/RUN.md`: step 1's reading and the proposed criteria.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the Mac's times show the paths (which answer, how many parses), not the
  binding cost. **Would break if:** Arch's preamble times put the shard load after the
  5 s wait in every session, or before it in every session. **DESIGN bet:** D-057.
- **Assumed:** a copy indexed by the prototype stands for RMO's real index. **Would
  break if:** the writer of `metric.h`'s shard decides the result; on S26's copy (another
  writer) the header was refused the index for its flags (finding 4). **DESIGN bet:**
  D-228.
- **Assumed:** RMO's two overrides stand for method references generally. **Would break
  if:** overrides in other TUs' headers miss from the index (read: stored in both
  shards, so they should not). **DESIGN bet:** D-229.

## How to verify
```
S27_WORK=<dir> S27_CLANGD=<clangd> sh spikes/s27-header-command/run.sh 3 </dev/null
```
with a prototype built as RUN.md says; read `s27.log` and `logs/H*-r*.log` ("includers
known", "Built preamble", "command inferred from").

## Standard feedback (optional; the standard pulls it with `make feedback`)
- Helped: rule 31, the searches found clangd's own `HeaderIncluderCache` (D97351), which
  explained why a header opened after a source gets the right command.
- Hurt: none.
