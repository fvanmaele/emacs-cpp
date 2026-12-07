# 0185 - multi-agent review and refutation of be8b8d4..9c1e784, folded in

- **Date:** 2026-12-07
- **Commits:** the commit with this entry (docs only; no fix is in it)
- **Tier:** 1 (doc corrections and rows)
- **Decisions:** none new; D-234 and D-256 amended in text (what the code does), D-245
  and D-246 annotated; O-136 opened
- **Done when:** the plan's line: this entry (taken / not taken, each with a reason),
  every confirmed finding a TASKS row with its size; fixes go to the owner first.

> Plain English: what four reviewers found in the 121 commits since be8b8d4, what four
> refuters made of each finding, which were corrected in the docs at once, which became
> rows, and which were set aside.

## What + why
The owner asked for a "multi-agent review/refute since be8b8d4" (2026-12-07, in the
middle of the plan for O-93 and S29). One workflow ran eight read-only agents: four
reviewers, each with its own scope, and behind each a refuter whose task was to break
every finding of that reviewer (reproduce it, find the row or decision that already
names it, or show it wrong) and to name the smallest fix.

| Scope | Covers | Findings | Confirmed |
|---|---|---|---|
| N | clangd navigation (patches 0029 - 0036, 0043 and what they changed) | 7 | 7 |
| B | clangd's background index, the header wait, the build scripts | 5 | 5 |
| L | Lisp, the package patches, the tests | 5 | 5 |
| D | docs and owner steps against the code | 10 | 8 |

27 findings, 26 distinct (B#4 is D#5): 24 confirmed, 1 unverified (D#3), 1 refuted
(D#9). The probes ran against the installed clangd 23.1.7-1 and the pinned packages, in
fresh directories under the session's scratchpad.

Three findings are defects in work of the same day or week that reached the owner's
machine or steps: L#1 (the breadcrumb patch of T-211, in the daily config since
46d8d4f), L#5 (T-232's prefixes) and B#1 (T-220's `make clangd` on Arch). L#1 is the
only one rated high.

No fix is in this entry. The plan covered the review and its fold-in; the owner rules
which fixes run.

## Key files walked
- `patches/breadcrumb/0001-Ask-again-after-a-scan-that-left-no-Imenu-index.patch` and
  `lib/breadcrumb/breadcrumb.el` (`bc--ipath-alist`): after a scan that left no index the
  patch resets the tick, so the next redisplay arms the idle timer again; armed from
  inside an idle timer while Emacs is already idle longer than `bc-idle-time`, that timer
  is ripe at once (L#1). Read by the session.
- `packaging/clangd-index-nav/build-arch.sh` line 21 and pacman's `makepkg.sh.in`
  (`check_build_status`): `--verifysource` meets the already-built check first (B#1).
  Read by the session.
- `lisp/emacs-cpp-presets.el` (`C-c l P`'s reconnect, L#2), `lisp/init-debug.el` (the
  configuration's `fn` called twice by dape, L#5): the refuters' evidence, not re-run by
  the session.
- clangd's `XRefs.cpp` (`symbolsAtFromShard`, `locateIndexedSymbols`), `ClangdServer.cpp`
  (`removeDocument`), `Background.cpp` (`loadProject`), `TUScheduler.cpp` (the `Guessed`
  set): the findings N#1 - N#6, B#2, B#3; reviewers' and refuters' probes, not re-run.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a finding a reviewer reproduced and a refuter reproduced again in its own
  directory is real. The session read the code of L#1 and B#1 and checked each docs
  finding it applied against the file it names; the clangd findings rest on the two
  probes each. **Would break if:** both probes shared a wrong setup (both used the
  installed 23.1.7-1 and stubs of the same shape). **DESIGN bet:** none.
- **Assumed:** the refuters' "smallest fix" lines are starting points, not designs; each
  clangd row's done when is marked PROPOSED and gets its failing ClangdTests case first
  (D-248's pattern). **Would break if:** a fix is built from the line alone.
  **DESIGN bet:** D-248.
- **Assumed:** H-49's 31 files being gone means the item is void. clangd keeps no
  preamble file open, so the item's "no process held them" never showed a leak; the files
  may have belonged to clangds still running then and gone when those ended
  (UNVERIFIED; the owner was asked whether step 1 was run, no answer).
  **Would break if:** another list of leaked preambles exists; `make leftovers-check`
  does not look in the temporary directory. **DESIGN bet:** D-222.

## How to verify
`grep -n 'review 2026-12-07' TASKS.md` lists the 14 rows; `grep -n 'O-136' DESIGN.md`
the question. The raw reports are not in the repository.

## Open questions
O-136 (DESIGN): a header above a header changed on disk (N#3).

## Review fold-in
Source: eight workflow agents of this session (reviewers N, B, L, D and their refuters),
2026-12-07, over be8b8d4..9c1e784. Their structured reports were read from the session's
scratchpad; nothing is kept in the repository.

Taken, corrected in the docs with this entry:
- **D#1, H-51 step 2's `tail -5` cut the `Ran ...` line and the FAILED names.** Now
  `grep -E '^Ran |FAILED'`.
- **D#2, H-42 step 6 waited for a second `parsing`** that 23.1.7-1 never shows (patch
  0041's wait shows `waiting`). Now `waiting`, then `parsing`.
- **D#4, H-51 ran the tests on Arch before H-45 rebuilds `lib/`.** H-51 now says after
  H-45's steps 4 and 5.
- **D#5 = B#4, DESIGN 7.7 and 7.8 described the waits as before patches 0040 and 0041.**
  Both passages marked amended (D-252) and superseded (D-241, D-263).
- **D#6, DESIGN 5.1 listed a doctor test that does not exist** (a complete machine,
  exit 0). The text now says what the test does; the missing tests are T-237.
- **D#7, the manual named pyright as the Mac's Python server.** ty on both (D-182).
- **D#8, H-49 was stale:** none of its 31 files exists (two probes). Deleted; see the
  ledger above.
- **D#10, README named a `make check` target.** Now the targets that exist.
- **N#7, DESIGN 7.6 and D-234 said destructors and conversion functions answer `M-?`
  from the index.** A destructor declines by D-256, a conversion function has no spelled
  reference in the index (0174). Both texts amended, D-256 marked as amending D-234. The
  two dead case labels in `XRefs.cpp` stay until a patch touches the function (T-245).
- **D#3 (UNVERIFIED), H-42 step 4 expects `leftovers-check: none`,** and an old
  `packaging/fswatch-no-loss` archive on Arch would be named. Arch's disk cannot be read
  from the Mac; the step now says such a line is the check doing its job.

Taken as rows (confirmed, not fixed; sizes in TASKS):
- L#1 T-238 (the breadcrumb idle loop; high), L#2 T-239 (`C-c l P` from another buffer),
  L#3 T-240 (a second `C-c l N`), L#4 T-241 (a finding in a narrowed buffer), L#5 T-242
  (D-266's prefixes after the build).
- B#1 T-243 (`makepkg --verifysource` on a built pin), B#5 T-244 (a `.part` download),
  B#2 T-249 (an unlisted source's stale shard), B#3 T-250 (a header reopened during the
  wait).
- N#1 + N#4 + N#6 T-245 (symbols declared at the cursor's range), N#2 T-246 (the digest
  forgotten at a close), N#3 T-247 (waits on O-136), N#5 T-248 (the cursor at an
  identifier's end).
- The clangd rows T-245 - T-250 go into T-236's pkgrel (23.1.7-2) with T-155, T-233 and
  T-234.

Not taken:
- **D#9, CLAUDE.md gives the suite as 266 tests, the tip has 268.** Refuted: the line
  dates a timing run at 266 tests; writing 268 beside that time would be the wrong
  statement.
- **N#6 (2), a call through a using-declaration omits the using-declaration stock
  adds.** The shard holds no reference to it at the call, so the index cannot tell; a
  limit, to be written into DESIGN with T-245.

## Standard feedback
- Helped: rule 29's "premises verified first": the refuters' pass turned one docs
  finding (D#9) into a non-finding and marked one (D#3) as unreachable from this machine
  before either reached the owner.
- Hurt: none.
- Never applied: rule 34 (a gap in another tool): every finding is in this repository's
  own code, patches or docs.
