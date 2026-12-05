# S26 results - M-. and M-? on virtual methods (T-176)

**Verdict: FAIL** on criterion 2 (the patched first `M-.` within 1 s: 3.9 - 10.8 s at
every site; advisory on the Mac, D-057); criterion 1 holds in all three runs. Criterion
3 recorded below. Two slow or wrong paths go to the owner as O-99 and O-100.

## Run
2026-12-05 01:21 - 01:30 on the Mac (load 4.6 before, 4.3 after), `run.sh 3`, on a copy
of RMO-drafts 5c19aeb (committed files, fmt's sources, `src/s26_sites.cc`), preset
`port-debug`: 20 database entries, 4246 index shards per clangd (index sessions: patched
84 s, stock 78 s). Patched: 23.1.5 pkgrel 5, `~/opt/clangd-index-nav/bin/clangd`; stock:
MacPorts' 23.1.6. Every session opens the site's file in a fresh Emacs and clangd and asks
at once after eglot connects (0.7 - 0.8 s); no session failed.

## Table (first query, runs 1 / 2 / 3, ms; a repeat right after it: at most 5 ms everywhere)

| site | query | patched | path | stock | locations (both) |
|---|---|---|---|---|---|
| V1 virtual call | `M-.` | 4611 / 4931 / 4420 | index | 6518 / 7677 / 6442 | 1 |
| V1 virtual call | `M-?` | 7784 / 9460 / 7127 | AST | 6352 / 6926 / 6397 | 11 |
| V2 pure virtual declaration (header) | `M-.` | 5389 / 5559 / 5746 | AST | 209 / 306 / 380 | 1 |
| V2 pure virtual declaration (header) | `M-?` | 5304 / 5578 / 5638 | AST | 292 / 280 / 214 | 1 |
| V3 override (header) | `M-.` | 5618 / 5386 / 5455 | AST | 291 / 182 / 277 | 1 |
| V3 override (header) | `M-?` | 5629 / 5570 / 5471 | AST | 198 / 277 / 206 | 1 |
| C1 non-virtual member | `M-.` | 9310 / 4668 / 3932 | AST, index, index | 6153 / 6609 / 6168 | 1 |
| C1 non-virtual member | `M-?` | 7764 / 7427 / 8437 | AST | 6087 / 6528 / 8286 | 13 |
| C2 free function | `M-.` | 4463 / 4661 / 10760 | index, index, AST | 6475 / 6320 / 7896 | 1 |
| C2 free function | `M-?` | 4918 / 4649 / 10891 | index, index, AST | 7217 / 6173 / 7239 | 2 |

Criterion 1: the same distinct locations from both clangds at every site, query and run.

## Findings
1. **Virtual adds nothing measurable.** At a call site the virtual method (V1) and the
   non-virtual member (C1) behave alike: `M-.` from the index once the shards load
   (about 4.5 s after opening, the load of 4246 shards), `M-?` from the file's parse,
   which on RMO (a 94 MB preamble of deal.II) takes 6 - 10 s. Repeats take 1 - 5 ms.
2. **`M-?` on any instance method waits for the parse** (patch 0016, D-212 (4)); the
   patched clangd logs "the index has no reference to the symbols there" or "needs the
   AST". Its first answer was 0.15 - 2.5 s later than stock's in all 6 pairs. One logged
   probe: the same preamble built in 10.55 s (patched) and 6.44 s (stock) inside a
   session, but `clangd --check` on the file builds it equally fast (patched 14.0 - 15.0
   s, stock 14.7 - 15.2 s, three each, alternating): the gap's cause is UNVERIFIED.
3. **A header opened first is parsed with a guessed command, by both clangds, for the
   whole session.** V2 / V3 answer only the declaration itself (`M-?` misses the 10
   other references that V1 finds for the same method). Stock guesses the command from
   `fmt/src/os.cc` (no `-I include`, so `rmo/lac.h` is not found) and answers in 0.2 s;
   the patched clangd waits 5 s for the shards ("not loaded within 5 s"), then "no source
   file includes it in the index", the same guess. Asked again 20 s after opening (the
   shards loaded): still 1 location, and the patched clangd now declines the index: "its
   shard was indexed with other flags than src/main.cc's current command".
4. **On RMO a header's shard and its includer often differ in flags.** RMO's 18 TUs fall
   in four flag groups (the mains, two groups of tests, `exact_coarse.cc`); `metric.h`'s
   shard was written by one group, its recorded includer is `src/main.cc` (review
   finding R2#1, T-183), so navigation in that header never answers from the index.
5. **A header opened after a source** (`s26_sites.cc` first, 20 s wait): the header gets
   the source's command, both clangds find all 11 references, but the first `M-?` there
   takes 18.8 s (patched) and 15.3 s (stock): the header's own parse.
6. Three queries of the patched clangd answered from the AST after 9.3 - 10.9 s
   instead of the index (C1 `M-.` run 1, C2 both queries run 3); the log was not kept,
   cause UNVERIFIED.

## Probes (session's scratch directory, not kept)
`nav.el` with clangd's log written out, a delay before the query, a source opened
first; `clangd --check` alternating patched and stock.

## Disk
`du -sk` of the work directory: 153984 KB after the index sessions, 154036 KB after the
three runs (logs); the system TMPDIR's preamble files unchanged (22, none from S26). The
work directory sits in the session's scratch directory, removed with it.
