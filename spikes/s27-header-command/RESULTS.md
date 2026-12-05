# S27 results - a header opened first gets its includer's command (T-204)

**Verdict: FAIL** on criterion 2 (H2 never answered from the index, all three runs) and
on criterion 3's times (2 of 18 first times over S26's patched maximum; the locations
held everywhere). Criterion 1 holds in all three runs. Next step to the owner as O-101.

## Run
2026-12-05 15:21 - 15:31 on the Mac (load 6.4 before the rounds, 5.1 after; a build had
just ended), `run.sh 3`, on a copy of RMO-drafts 5c19aeb made as S26's (preset
`port-debug`, 20 database entries), indexed once by the prototype (81 s). Prototype:
clangd 23.1.5 with patches 0001 - 0022 and the S27 edits, built in the session's scratch
directory (706 s). Every session: a fresh Emacs (shipped config) and clangd; no session
failed.

## Table (ms; first time from the query, "right" from opening)

| site | query | run 1 | run 2 | run 3 | locations |
|---|---|---|---|---|---|
| H1 header first, `inner` declaration | `M-?` | right at 14172 (first ask) | right at 15249 (first ask) | first 5478: 1 loc; right at 20784 | 11 (V1's) |
| H2 header first, `inner(v, v)` in `norm` | `M-.` | first 17474 [ast] 1 loc, never [index] | first 5446 [ast] 0 loc, never [index] | first 5554 [ast] 0 loc, never [index] | 1 from the parse with the includer's command |
| V1 | `M-.` | 3855 [index] | 4914 [index] | 4899 [index] | 1, as S26 |
| V1 | `M-?` | 8955 [ast] | 9554 [ast] | **10287** [ast] (S26 max 9460) | 11, as S26 |
| C1 | `M-.` | 3277 [index] | 4156 [index] | 4314 [index] | 1, as S26 |
| C1 | `M-?` | **10695** [ast] (S26 max 8437) | 7798 [ast] | 8825 [ast] | 13, as S26 |
| C2 | `M-.` | 3763 [index] | 3783 [index] | 3700 [index] | 1, as S26 |
| C2 | `M-?` | 3849 [index] | 4228 [index] | 3767 [index] | 2, as S26 |

Repeats: at most 4 ms everywhere. H2 asked 35 - 41 times per session (every 2 s to 90 s).

## Findings
1. **The header gets its includer's command in every session (criterion 1).** Two ways,
   from clangd's log ("ASTWorker building file ... with command inferred from"):
   - In 3 of 6 header sessions (H1 runs 1, 2; H2 run 1) the shards loaded within the 5 s
     that patch 0006 waits for a header's includer (the prototype logged "includers
     known" 2.8 - 4.7 s after clangd started): the first and only parse used
     `src/main.cc`'s command; the prototype's reparse rebuilt only the AST on the same
     preamble.
   - In the other 3 (H1 run 3; H2 runs 2, 3) the load took 6.2 - 6.5 s: the header was
     parsed first with `fmt/src/os.cc`'s guessed command (preamble 0.39 - 0.48 s), then,
     at "includers known", again with `src/main.cc`'s: this is the prototype's part (a)
     at work. Without it these sessions answer wrong to the end (S26 finding 3).
2. **The index never answers in a header with a parse in hand (criterion 2).** The
   patched clangd races the index against the AST (patch 0002); a ready AST answers at
   once (the log has no navigation line once a parse exists). While the second preamble
   builds, clangd serves reads from the AST built on the older preamble ("Read requests
   will be served with ASTs build with stale preambles", `TUScheduler.cpp`): H2 got 0
   locations in 0 - 1 ms for 8 - 20 s after opening (runs 2, 3), then the right one from
   the new parse. Before the load, the first ask waits 5 s for the shards, then goes to
   the parse: in run 1 that was the one parse with the includer's command, started at
   4.7 s, so the answer took 17.5 s (S26's patched V2 `M-.`: 5.4 - 5.7 s, from the
   guessed parse).
3. **The 5 s wait misses the load by fractions of a second.** `waitForLoadedShards` waits
   until the shards are in the rebuilt index, after the includers are recorded: H2 run
   1's request (sent 0.02 s after clangd started) gave up at 5.03 s with the includers
   known since 4.67 s and the rebuild not done. A request that gives up does not look
   for the includer again ("no source file is known to include it" with it known).
4. **Part (b) never acted, a fault of the prototype.** Stored commands keep the directory
   and the command line, not the file name (`writeCompileCommand`,
   `index/Serialization.cpp`), so the shard's writer read at load was always empty and
   the loader's includer stayed: no "S27: includer of" line in any session. A probe on
   S26's own copy (its `metric.h` shard written by another flag group) logged "its shard
   was indexed with other flags than src/main.cc's current command" every 2 s and
   answered from the parse; H1 there was right at 25.0 s (guessed parse first, then the
   includer's, preamble 15.10 s). Naming the writer would need the source file read
   from the stored command line (UNVERIFIED that every command names it alike).
5. **Source sites: no extra parse, times within the Mac's spread (criterion 3).** Every
   source session built one preamble (8.87 - 10.60 s); the prototype's reparse after
   the load left the command unchanged. Two `M-?` first times exceed S26's patched
   maximum (C1 run 1: 10695 against 8437 ms; V1 run 3: 10287 against 9460 ms), both the
   one preamble's time, which T-202 measured at 9.1 - 10.1 s for the same file; S26's
   maximum was a tighter bound than the Mac's preamble times (soft, D-057).

## Criterion 4 (recorded)
The header's second parse (the three sessions that had one): preamble 13.00, 11.35,
12.61 s wall (H1 run 3, H2 runs 2, 3). clangd's CPU time at H1's right answer: 5.04,
5.04 s (one parse, runs 1, 2), 7.86 s (two parses, run 3); on S26's copy 9.32 s.

## Probes (session's scratch directory, not kept)
One H1 session on the fresh copy before the runs (right at 18.8 s, two parses); one H1
session on S26's copy (finding 4).

## Disk
`du -sk`: the work directory (copy, index, logs) 77416 KB after indexing, 78556 KB after
the runs; the prototype's tree 2640024 KB (an APFS clone, its blocks shared with the
patched tree) and build 806228 KB; all in the session's scratch directory, removed with
it. The system TMPDIR: no preamble file from S27 (its 4 files of 14:31 - 14:34 belong
to the owner's running clangd).
