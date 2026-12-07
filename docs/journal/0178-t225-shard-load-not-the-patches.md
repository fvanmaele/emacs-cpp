# 0178 - T-225: the patched clangd's later shard load is not the patches'

- **Date:** 2026-12-07
- **Commits:** the commit naming T-225 (this entry, TASKS, DESIGN)
- **Tier:** 1 (a measurement)
- **Decisions:** D-252 (c)
- **Done when:** (the row, agreed with the plan 2026-12-07) the delay placed in a patch
  or in the build options, and a fix proposed or the cause ruled out with numbers.
  **Status:** ruled out: on the same copy and index the patched binary loads as fast as
  the unpatched one; nothing to fix.
- **Disk:** the probe's runs in the session's scratch directory, 3 directories of
  clangd logs and preamble files (`du -sk` in the commit's evidence); nothing in the
  repository.

> Plain English for a reader who does not read C++ fluently: on 2026-12-07 (0173) the
> patched clangd seemed to load its stored index 0.4 - 0.7 s later than the same LLVM
> release without the patches. Measured again with both programs on the same stored
> index, the difference is gone.

## What + why
0173's numbers compared the patched binary on the patched copy of RMO and its index
(`P`, `N`: 2.43 - 2.85 s from "Enqueueing 20 commands" to "after loading index from
disk") with the unpatched binary on stock's copy and index (`U`: 2.02 - 2.11 s), in
sessions minutes apart. Two things differed at once: the binary and the copy. A probe
(`lsp.py` from S23, one fresh clangd per run, no Emacs, the binaries alternating) ran
both binaries on one copy.

## Results
Seconds from "Enqueueing 20 commands" to "after loading index from disk" (4246 shards,
deal.II's headers among them); the first run after a pause is a cold read.

| copy | load average | U unpatched 23.1.5 | N patched, no flags | P patched, its flags |
|---|---|---|---|---|
| patched | 2.9 - 3.9 | 4.49 (cold), 2.63, 2.73, 2.66, 2.66 | 2.69, 2.73, 2.92, 2.71, 2.79 | - |
| patched | 4.8 - 7.5 | 3.69 (cold), 3.00, 2.98, 2.73, 2.81 | 2.85, 2.80, 2.86, 2.75, 2.78 | 2.97, 0.75, 2.97, 2.87, 2.75 |
| stock | 3.8 - 9.8 | 3.23, 3.06, 2.79, 3.07 | 2.35, 3.34, 2.71, 3.55 | - |

On the patched copy the warm medians are U 2.66 / N 2.73 s at the lower load and U 2.90
/ N 2.80 / P 2.87 s at the higher: no difference beyond the spread of one binary. On
stock's copy the patched binary reindexed 3 - 5 sources at every start (shards written
by MacPorts' 23.1.6 with another resource directory, D-235); the probe stops clangd
right after the load, so those reindexes never finished and came back, and their work
raised the load average to 7 - 10; those numbers are noisy for both. One `P` run (0.75
s) is unexplained (UNVERIFIED).

So 0173's gap came from the copies and the moment, not from the patches: D-252 (c)
finds no patch to change. 0173's own conclusion (the partial first `M-?` is a race of
two times of the same size) stands; D-252 (a), the hold, is T-221.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the patched and the unpatched clangd read one copy's shards alike (the
  same shard format; neither reindexed on the patched copy: 1 indexed file per run, the
  opened one). **Would break if:** one of them rewrote shards between runs; the logs
  show no reindex on the patched copy.
- **Risk:** the Mac's numbers only, under G DATA's scan and other load (D-057: budgets
  bind on Arch).

## How to verify
- `python3 -I t225-load.py <spikes/s23-index-freshness/reproduce> <S26 copy> ROUNDS
  OUTDIR U=<unpatched clangd> N=/opt/clangd-index-nav/bin/clangd` (the probe in the
  session's scratch directory; S26's `run.sh` makes the copies).
