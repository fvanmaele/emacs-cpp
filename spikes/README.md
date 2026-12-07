# spikes/

Throwaway prototypes that turn one DESIGN risk into a measured PASS/FAIL verdict BEFORE app
code is written for it. Each spike is a self-contained directory with its own build files.

## Rules
- One spike answers one risk from the DESIGN risk register. It produces a verdict, not code.
  A spike split in two keeps its number and adds a lowercase letter to it; the checks read
  both.
- Two docs per spike: `RUN.md` (which risk, prerequisites, what the session runs and what
  the owner does, or the script and its report; a spike that leaves files records `Disk:
  <before, after, the tool that measured it>`, rule 35; ends by pointing at RESULTS.md) and
  `RESULTS.md` (opens with `Verdict: PASS/FAIL`, then environment,
  measurements against the stated budget, Decision, gotchas, follow-ups folded elsewhere).
- Spike code is NEVER promoted into app code. Lift patterns and numbers into DESIGN and a
  journal entry, then write app code fresh.
- Anything on the owner's real data or real devices is the owner's to run.
- A spike that finds a defect in existing code records it; it does not fix it.

## Blocking spikes (must PASS before the first app code of v0.1)
- **S1 compile-db discovery** - with a CMake preset building into `build/<preset>/`, which
  of `.clangd` CompilationDatabase / root symlink / `--compile-commands-dir` makes clangd
  resolve includes and cross-file references, with no manual step after each configure?
  Decides DESIGN 7 (O-1).

## Later spikes (each gates its feature)
- **S5 preamble warm-up** - does opening every project source in the background when
  eglot starts make the first `M-.` instant, and at what memory and time cost on RMO?
  Also observes cold headers (O-5). Gates T-012 (DESIGN 11).
- **S6 ccls** - can ccls replace clangd (O-8)? Measures first `M-.` with an empty and a
  persisted cache, indexing time, memory, cache size, references, and a header opened
  first (O-5), against clangd on the same copy.
- **S7 sharded pre-index** - does `clangd-indexer --index-type=sharded` from the
  unmerged LLVM PR 175209 (built by `spikes/s7-clangd-indexer/PKGBUILD`) produce shards
  the system clangd 23.1.1 loads without re-indexing, and how long does it take on RMO?
  Addresses index build time (first start, preset switch), not the per-file parse.
- **S8 clangd navigation from the index** - does a clangd patched to answer `M-.` /
  `M-?` from the file's stored index shard (D-025, O-11) make the first `M-.` after a
  restart fast on RMO, with the same answers?
- **S9 header opened first** - does a header opened as the first file after a restart
  get guessed flags because it asks before the project reaches the background index
  (O-21, D-028)? Owner ruled spike first (tier 3) before patch 0006.
- **S12 change signature** - can a clangd code action add, reorder and remove a
  function's parameters at every call across the project's files, from the index,
  without wrong edits and in under 2 s (O-43 (b))? FAIL (runs 1, 2): no wrong edit,
  calls in templates left to the user (T-069, `s12-change-signature/RESULTS.md`).
- **S13 symlinked paths** - does a clangd patch naming the background index's main
  files by their real directory restore the references a project reached through a
  symlink loses, with shards still loading on a restart and header flags from an
  includer (O-50 (c))? PASS: criteria 1 - 4 on Arch, 5 (macOS under `/tmp`) on the Mac
  (T-077, `s13-symlinked-paths/RESULTS.md`).
- **S14 symbol matches** - do CLion's mid-word (`ector`) and abbreviated-qualifier
  (`geom::vert`) symbol matches work in clangd on deal.II's index without changing
  today's fuzzy replies or slowing them (O-57 (b), (c))? PASS (owner's run on
  step-1, 2026-10-15; T-103, `s14-symbol-matches/RESULTS.md`).
- **S15 mid-word rank** - does rule R4 in clangd (contiguous fuzzy matches first,
  then scattered fuzzy and mid-word ones by how much of the name they cover) put
  `Vector` first for `ector` within `C-c l s`'s 100, without changing the order of
  good fuzzy matches or slowing replies (O-67 (a), D-119)? PASS (owner's run on RMO,
  2026-10-19; T-107, `s15-mid-word-rank/RESULTS.md`).
- **S10 deal.II sources index** - does an offline index of deal.II's sources make
  `M-.` reach definitions and `M-?` uses inside the library on RMO, with the patched
  clangd, at what memory (O-12)?
- **S11 go to anything** - are project files, filtering and clangd's
  `workspace/symbol` fast enough on RMO and the deal.II tree for one combined prompt
  (D-074)? Gates T-049.
- **S16 match function** - does D-120's tier rule written as a function
  (`string-search` plus a word-start predicate, D-124) give the regexps' tier for
  every name of a large tree, keep the spec rows, and sort a prompt's candidates
  faster than the regexps, in which compilation state? Gates D-124 (T-112).
- **S17 compiled lisp/** - does byte-compiling `lisp/` keep startup within 10 ms of
  interpreted, and do the modules then run as native code (D-125)? Gates D-125 and,
  through it, D-124 (T-113).
- **S18 fswatch backend** - does one patched fswatch per server and root, read by config
  Lisp over the built-in eglot, deliver every change of a 20000-change burst on an
  LLVM-sized tree to pyright while Emacs is blocked, on the Mac and on Arch, at an
  acceptable CPU cost? Gates D-127 (T-116).
- **S20 fswatch reverter** (written 2026-10-29) - does one patched fswatch per project
  root revert every unedited buffer of a `git checkout` across about 190 files within
  a second, on the Mac and on Arch, without blocking Emacs or costing more than one
  idle fswatch (D-127's 8 descriptors, 6 MB)? Gates T-128 (D-147). Since 2026-11-03
  judged in mode `fswatch-shown` (D-153): VC state and diff-hl refreshed for shown
  buffers only, diff-hl loaded, a deleted file in the checkout.
- **S22 pdf-tools** (written 2026-11-08) - does pdf-tools 1.3.0's `epdfinfo` build
  against the system poppler on Arch and on the Mac (MacPorts), and does its viewer
  scroll a long PDF continuously (`pdf-view-roll-minor-mode`), fit the window's
  width, and follow a re-export? Gates replacing DocView for the Markdown PDF (D-190).
- **S25 input lag** - how long does a key take from arrival to the redisplay that
  shows it, in a C++ buffer with and without eglot, clangd idle and indexing (owner
  2026-12-03)? Real key bytes through a pty; a graphical mode with self-injected keys.
  FAIL on the Mac: eglot's own share none; the first hover reply and garbage collection
  (O-98, T-166, `s25-input-lag/RESULTS.md`).
- **S26 virtual-method navigation** - how long do the first and a repeated `M-.` and
  `M-?` take on a virtual method (base declaration, override, call through a base
  reference) against a non-virtual control, patched clangd against stock, and which path
  answers (owner 2026-12-05, T-176)? Patch 0016 leaves methods' references to the parse
  (D-212). Measurement only.
- **S27 header command after the shards load** - with a header opened first, does the
  patched clangd give it its includer's command once the index shards load and answer
  as from a source opened first, and does a header's shard keep its recorded includer's
  command so that `M-.` in RMO's headers answers from the index (D-228, T-204)? A
  prototype on S26's copy of RMO-drafts; criteria agreed with the plan.
- **S28 method references from the index** - can the patched clangd answer `M-?` on a
  method from the index, adding its overrides and overridden methods through the
  index's relations, with stock's locations and without waiting for the parse (D-229,
  T-206)? First: do RMO's shards hold the `OverriddenBy` relations?
- **S29 reverter name forms** - which file name forms (letter case, decomposed Unicode,
  a link inside or out of the root) make the reverter take a buffer it never reverts, and
  does one remedy revert them all within S20's time without slowing the filter (T-195,
  review 0156 R5#2)?
- **S4 cold-header flags** - DROPPED 2026-10-08: replaced by D-028 (patched clangd
  takes an includer from its index; owner ruled tier 2, toy reproduction as evidence).
  Was: which mechanism gives a header opened first (no including
  file open) the flags of a translation unit that includes it: (a) header entries added
  to a generated database from `ninja -t deps` after a build, (b) Emacs opens an
  including source file in the background, (c) accept and document. Gates T-011
  (DESIGN 7, O-5).
- **S2 dape gdb launch** - can dape start `gdb -i dap` on a preset-built debug binary,
  stop at a source breakpoint, step, and show locals / stack? Gates v0.3 (DESIGN 9).
- **S3 treesit grammars** - DROPPED 2026-10-07: the owner installed `tree-sitter-cpp`
  (D-008) and CMake editing uses the system `cmake-mode` (O-4), so no grammar is built.

## Status
Status words: `not started`, `ready` (RUN.md written, the owner runs it; no RESULTS.md yet),
`running` (being run, no RESULTS.md yet; docs-check notes its age), `PASS`, `FAIL` (copied
from RESULTS.md).
| Spike | Status | RESULTS |
|---|---|---|
| S1 | PASS (run 2) | s1-compile-db/RESULTS.md |
| S5 | FAIL, closed by owner ruling (D-021) | s5-preamble-warmup/RESULTS.md |
| S6 | PASS | s6-ccls/RESULTS.md |
| S7 | ready (PKGBUILD built here; owner to build and run) | |
| S10 | FAIL run 2 (first `M-.` before the index loads); config fix confirmed | s10-library-index/RESULTS.md |
| S8 | PASS (run 2) | s8-clangd-index-navigation/RESULTS.md |
| S2 | PASS (run 1) | s2-dape-gdb/RESULTS.md |
| S11 | runs 2, 3 PASS; run 4 recorded; run 1 FAIL in part | s11-go-to-anything/RESULTS.md |
| S12 | FAIL (runs 1, 2); owner rules O-43 (b) | s12-change-signature/RESULTS.md |
| S16 | PASS compiled, FAIL interpreted; not built (D-134) | s16-match-function/RESULTS.md |
| S17 | PASS run 3; run 4: little gain, `lisp/` stays interpreted (D-134) | s17-compiled-lisp/RESULTS.md |
| S18 | PASS on Arch (`dedup`); the Mac's cost misread 41.7 times too small, measured 61 - 64 ms per 1000 records, over 50, recorded, not judged (D-165); next T-119 | s18-fswatch-backend/RESULTS.md |
| S21 | PASS 2026-11-05 with `m2` (D-177, T-133): plain check FAIL on editing (lock files), names re-read PASS; built and reverted (D-179: the first call, unbounded by S21, 4 times today's on large trees) | s21-projectile-cache/RESULTS.md |
| S19 | FAIL (2026-11-04, hp-elitedesk): criterion 6, 16 of 26 `M-o` keys on RMO-drafts over twice pkgrel 1 with the field (D-174); criteria 1 - 5 PASS (D-172, D-173); not built (D-175) | s19-gap-trigrams/RESULTS.md |
| S20 | `fswatch-shown` (D-153): PASS on the Mac (0103), FAIL on Arch criterion 3 (D-166, 0115; `shipped` too), `fswatch-chunked` (D-167) PASS on Arch (0116) and the Mac (0117); `shipped` (T-128) after the rewrite (D-168) PASS on the Mac (0118) and on Arch (0119), with refresh first (D-169) on Arch (0122) and the Mac (0123); eglot's share PASS on the Mac, O-79 closed (D-161); was FAIL: Mac criterion 3, VC steps (runs 4 - 6); PASS on Arch (runs 1 - 3) | s20-fswatch-reverter/RESULTS.md |
| S26 | FAIL 2026-12-05 on the Mac (0155): criterion 2, the patched first `M-.` 3.9 - 10.8 s (advisory, D-057); criterion 1 PASS; virtual methods cost nothing extra; a header opened first answers wrong in both clangds (O-100); `M-?` on methods waits for the parse (O-99) | s26-virtual-nav/RESULTS.md |
| S27 | FAIL 2026-12-05 on the Mac (0157): criterion 2, a header never answers from the index while a parse exists; criterion 3 times 2 of 18 over S26's maximum (the preamble's spread); criterion 1 PASS: the header gets its includer's command (patch 0006's wait, else the reparse); O-101 | s27-header-command/RESULTS.md |
| S28 | PASS 2026-12-05 on the Mac (0160): `M-?` on methods from the index with stock's locations at every site, V1 and C1 1.0 - 1.1 s after the shards load, relation lookups 11 - 69 us; a shard written by a clangd at another path never answers (T-212); O-105 | s28-method-refs/RESULTS.md |
| S29 | PASS 2026-12-07 on the Mac (0184) with R1c + R2: the shipped reverter never reverts 8 of 11 name forms (letter case, NFD names, links); one normalized key per buffer plus the predicate reverts all, +3.5 ms per 5000 records; Arch's link forms H-52; O-135 | s29-reverter-names/RESULTS.md |
| S25 | FAIL 2026-12-03 (session, the Mac; binding on Arch, H-43): criterion 1, first hover reply up to 434 ms once a session, collections 23 - 45 ms; eglot at the median none; O-98 (0150) | s25-input-lag/RESULTS.md |
| S24 | PASS 2026-11-23 (session, the Mac): criteria 1 - 3; criterion 4 recorded: a header all 1000 TUs include reindexes them all (359.5 s); O-97 (0148) | s24-reindex-includers/RESULTS.md |
| S23 | FAIL 2026-11-22 (index answers stale where stock clangd is right: cases 1a, 3), closure hash 3.4 - 15.1 s per request on the Mac; O-95 (0145) | s23-index-freshness/RESULTS.md |
| S22 | PASS on both machines, criteria 1 - 5, 2026-11-08 (0134; criterion 4 amended by D-192; Arch's run 1 FAIL as first written) | s22-pdf-tools/RESULTS.md |
