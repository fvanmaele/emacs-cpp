# CLAUDE.md - emacs-cpp

Standard: llm_vibecoding_standard v2.17.1

Guidance for LLM sessions in this repo. **New session: if any `*_handoff.md` exists in the
root, apply it first, delete it, commit.** A pending handoff never blocks a commit and is
never deleted unapplied: it carries data nothing else holds. Then read `DESIGN.md` sections
1-3 and the open questions ledger, `JOURNAL.md` (newest entries), `TASKS.md` (over 50 KB:
its ready rows first, `grep -E '^[|] *T-[0-9]+ *[|] *(next|open)[^a-z]' TASKS.md`, then the
rows they name) and `TODO_human.md`.

## Project
An Emacs 31 configuration giving the owner a CLion-like C++ environment (navigation,
refactoring, diagnostics, CMake presets, debugger, git, jump-to-anything) on an Arch
Linux workstation and a macOS machine (D-050). It will never be an Emacs distribution, a
Windows config or a CLion keymap emulation (DESIGN 2).
**Status:** v1.1.0 tagged 2026-11-09 on 26b62e4 (owner: "New tag"; not pushed; no
`v1.0.0` tag in this clone), design ruled through D-200;
v1.0.0 tagged 2026-11-04 on 8c35210 (owner), design ruled through D-176;
the repository's first tag (v0.4.1, journal 0033, was recorded but never created).
At 2026-10-10: v0.4.1 (navigation, build, debug, polish), design ruled through D-073.
clangd stays (T-004); a locally patched clangd
(`packaging/clangd-index-nav`, pkgrel 7 with patches 0008, 0009, selected by
`emacs-cpp-clangd-program`) answers navigation from its index and gives headers an
includer's flags, also when opened first (D-026 .. D-028, D-046, D-047, D-059), and
re-indexes sources whose shards had errors (D-060). Python rides along (D-045). macOS
supported, MacPorts only (D-050, D-053): starts and tests there (T-021, D-054),
`lldb-preset` (D-051), patched clangd from `build-macos.sh` (D-052; one pin, D-207);
per-platform defaults files (D-055, T-031); debug targets from CMake's file API (D-056,
T-030). Budgets bind on
Arch only (D-057); `make test` on the machine at hand (D-058). Owner runs left: S10
(O-12), build-macos.sh to ~/opt (T-023); owner sends the eglot watch report (T-032)
and the three c-ts-mode reports (T-036, T-037, T-039). RET and TAB indent by Emacs's
rules (D-065, superseding D-061), from plain `.dir-locals.el` values (D-062).
Tree follow options, not into library files (D-067, D-070); eglot refused loudly on
any preset or database error (D-018), a warning for a source missing from the
database (D-068); fixes to vendored packages as patch files (D-069). which-key after
3 s (D-071), narrow keys 0.2 s after `<` in prompts (D-080, 0054). `# %%` cells in
Python (D-072, 0047).
Go to anything: one consult prompt (D-074) on `M-o` (D-076); S11 (0048): one letter
over deal.II accepted (D-075); speed settings (D-077), S11 run 2 PASS (0049); built
(T-049, 0050, no `#`: D-078), runs and hand check pass; narrowed to symbols: consult
patch 0001 (D-079, 0052), confirmed with deal.II's files (0053). `C-c p ?` over
projectile's files, ripgrep on macOS (D-081, 0055). `M-o` symbols: the project's, all
on `< l` (D-082, 0056), capped at 10000 (D-083, 0057), any server's URIs (D-085);
`< l` as `C-c l s` (D-086),
preview after a pause (D-088); macOS PATH from MacPorts at startup (D-089); eglot in
init-lsp.el (D-091).
Rename without file limit (D-092); CLion's navigation clicks, right-click menu (D-093);
clang-tidy fixes, clang-move (D-094); snippets: yasnippet, its collection on `C-c y`
(D-095); a click shows no tooltip (D-096); patched clang-change-namespace, `C-c l N`
(D-097). No module switch, modules load alone (D-098); `M-o` its
own module (D-099).
S12 change signature: FAIL, calls in templates (0066), O-43 (b) to the owner.
Open: O-77 resolved: clangd stays, no ast-grep (D-146); O-76 resolved: no Julia
(D-170); O-68 resolved: gap trigrams in clangd behind spike S19 (D-171, T-132); S19 on
hp-elitedesk (D-172), D-120's tier 3 (D-173): criteria 1 - 5 PASS (0124), criterion 6
FAIL on RMO-drafts (D-174, 0125): S19 FAIL; no patch 0014 (D-175); O-38, O-43, O-44,
O-47, O-56 ruled 2026-10-21 (D-135 .. D-139);
O-50 resolved: patch 0010 with T-104 (D-114);
O-64 resolved: limits kept (D-115); O-65 resolved: eglot patch 0003 (D-117, T-106,
0079); O-66 resolved: "Project Symbol" heading (D-118); O-67 resolved: mid-word
matches ranked by shape: S15 PASS (D-119, T-107, 0080), patch 0013 built (T-108,
0081; pkgrel 9, owner's install and Mac build left); D-120 LSP 3.18 matching with
tiers in every prompt: done (T-109, 0082; S11 run 6 PASS on RMO); O-68 clangd
pre-filter: D-171; O-69 resolved: Emacs's own eglot, macOS watch advice (removed by T-119),
project-only watches (D-121, T-110, 0083);
O-57 resolved (D-112);
D-105 symbols in clangd's order, `M-o` ignores case: built (T-084, 0072);
D-106 `M-o` symbol sources per server (T-087, 0073); D-107 `build*/` in
step-1's `.gitignore` (owner); D-108 eglot vendored with a
watch patch: T-090 done when proposed (no startup check); O-61 watched files,
large repositories: drafts (c) (e) (g), IDE research, (h) tree watcher via fswatch /
Watchman researched, fswatch patch prototyped (T-092 .. T-097);
D-109 patched fswatch built locally (T-098, 0074; Arch check passes at pkgrel 2,
Mac re-check left); fswatch backend for eglot ruled (D-110, DESIGN 7.1), watch items
ruled (D-111, 7.2); eglot vendored
(T-090, 0075; Arch passes); shared watches as patch 0002
(T-102, 0076; Arch passes);
clangd patches 0010 - 0012 built (T-104, 0077; pkgrel 8, Arch passes);
D-113 0011 / 0012 switched per request, announced as a capability;
T-025 round 2, T-026 queued. D-116 `make packages` resets patched files, submodules
at the pin (T-105, 0078).

2026-11-18: the patched clangd self-contained on Arch too, one LLVM pin (23.1.5) in the
PKGBUILD for both machines (D-207, T-149, 0139, superseding D-123, D-100); the Mac
built and tested (189 tests, 2 skipped), Arch on H-38.

2026-11-20: no text search in `M-o`, `M-s r` stays (O-91, D-209; findings in
RESEARCH_go_to_anything 23); spaces-only indentation is D-208 (D-207 was given twice).
Icon tool bar (O-92 (b), D-210, T-150, 0140): `lisp/init-toolbar.el`, Lucide SVGs in
`icons/lucide/`; on the Mac the title area follows the theme; built and tested on the
Mac (197 tests, 2 skipped), the look and Arch on H-39.
2026-11-22: tool bar fixes from an adversarial review (D-211, T-151, 0141): bar cache
cleared, `:foreground` icons, daemon frames, Pause, Stop keeps dape's buffers; Mac 204
tests, 2 skipped; the look and Arch on H-39. clangd patches 0014 - 0019 after an
adversarial review (D-212 - D-214, T-152 - T-154, 0142; pkgrel 2): ClangdTests 1432 /
1432 on the Mac, installs on H-40; errored-file retry deferred (O-93, T-155).
2026-11-23: S23 (0145): index navigation answers stale after a header changes on disk
and for a header after a `-D` change (regressions); a closure check costs seconds on the
Mac; O-95 ruled (a) + (d) (D-217): (a) built as patch 0020 (T-161, 0146, pkgrel 3),
(d) T-162 built as patch 0021 (0147): first `M-.` 1.1 - 1.3 s on the Mac, binding on
Arch only (O-96 (a), D-218; pkgrel 4 in `~/opt` on the Mac); one TU per stale file:
S24 PASS (0148); every includer reindexed (O-97 (a), D-219): patch 0022 (T-164, 0149,
pkgrel 5 in `~/opt`); Arch install and first-`M-.` check on H-42.

2026-12-03: S25 input lag (T-166, 0150): FAIL on the Mac; eglot adds nothing at the
median (p50 7 - 12 ms, terminal, real keys); the first hover reply loads `markdown-mode`
and `cc-mode` (up to 434 ms, once a session) and collections of 23 - 45 ms set the p99;
remedies measured, O-98 ruled (e) (D-221, T-167, 0151): `gc-cons-threshold` 32 MB after
startup, hover's packages loaded at the first idle moment; the Mac's three runs hold
the limits (p99 26 - 30 ms, no key over 68 ms; 209 tests, 2 skipped); Arch and a
focused graphical run on H-43.

2026-10-20: review of 5a23316 folded in (0084): MIT license (D-122), the Arch clangd
followed pacman's LLVM through `make clangd` (D-123, T-111; superseded by D-207), match
tiers as a function (D-124, S16) only with compiled `lisp/` (D-125, DESIGN 11.1, S17:
native modules load magit at startup); DESIGN 1 ruled (D-126); llm_vibecoding_standard
2.14.0 (0086),
2.15.1 without its `B-n` ids (D-129, 0088). Owner's Arch runs folded in (0089):
S16 PASS compiled (criteria to confirm), S18 FAIL on cost on Arch, S10 FAIL (its
config turned off the project index), runs 2 the session's; ty researched, O-72.
2026-10-21 (0090): S18 PASS on Arch (`dedup`, Mac rerun H-13); S10 run 2 FAIL on the
first `M-.` only; library index by `--index-file` (D-130), a waiting patch researched
(T-117); S17 FAIL (native modules +222 ms); S16 criteria confirmed.
Then (0091): O-73 (a) with diagnostics (D-131, T-118 proposed); T-027 done on Arch;
S17 runs 2, 3: the JIT's own Emacs lacks use-package's settings, PASS with them
at compile time, shape O-74. D-131 amended (probe symbol, RIFF check), pyright
stays (D-132), S17 criteria confirmed, T-115 test, T-108 / T-111 done.
T-118 built (0092): `--index-file` from `.dir-locals.el`, `make library-index`
(clangd-indexer in pkgrel 10, D-133); hand check H-14. S17 run 4: O-74 pays via D-124.
T-119 built (0094): eglot's watches through the patched fswatch on both machines,
required at startup (D-127); S18 run 5 `shipped` PASS on Arch, Mac run H-15.
Python: ty on Arch, pyright on the Mac (D-140, T-120, 0095); ty on the Mac from a
local binary MacPorts port (D-180, D-181), the Mac's server since D-182 (T-134, 0129).
Matches: gaps inside a word, `M-o` words match file names (D-141, 0096).
Project file lists: no cache (D-179); one fd per listing, projectile's submodule pass
off, fd required (D-183, T-133, 0130): emacs-cpp 434 -> 16 ms; the Mac passes (2026-11-06).
Markdown to PDF through pandoc + xelatex on `C-c C-c x` (O-89, D-184, T-135, 0131; Mac
passes, Arch after the owner's install); math drawn in the buffer deferred (T-136).
Every PDF in pdf-tools (D-199, T-142, 0135): `make epdfinfo`; `make test-gui` draws pages.
ty's return type inference per project (D-142, 0097); ruff deferred (D-143, T-124).
Mac run of H-15 by the session (0098): S18 run 6 `shipped` PASS; FSEvents kept
`Created` on recent files, fswatch patch 0005 (pkgrel 3, D-144, T-125); Mac clangd
rebuilt with `clangd-indexer`. H-15 left: the mouse's side buttons.
2026-10-25 (0099): R and LaTeX removed (D-145): no ESS, AUCTeX, texlab; O-39 closed,
T-079 dropped.
2026-10-29: T-127 (auto-revert, D-147, 0100) froze Emacs about 6 s after a 190-file
checkout on the Mac (O-78), reverted (D-149); one fswatch per project root, tier 3
(T-128) if S20 passes (D-148). 2026-11-02: S20 PASS on Arch (0101), FAIL on the Mac
(0102): the VC queue stacks steps (0.20 - 0.35 s), diff-hl adds 19 ms per revert
outside `-Q`; O-78 reopened, resolved 2026-11-03 with (e) (D-153; edge cases D-151,
D-152): S20 mode `fswatch-shown` PASS on the Mac (0103), FAIL on Arch criterion 3 (D-166,
0115; `shipped` too: reverts from a queue; S20 `fswatch-chunked` first, D-167:
PASS on Arch, 0116, and the Mac, 0117; the module rewritten from it, D-168: `shipped`
PASS on the Mac, 0118, and on Arch, 0119: T-128 done; shown buffers refreshed before
the remaining reverts, D-169, T-131: PASS on Arch, 0122, and the Mac, 0123: T-131
done); eglot's
share on RMO-drafts PASS on the Mac (0104). A checkout during clangd's reparse froze
Emacs up to 1.1 s (O-79, 0105 - 0109, 0111): Emacs's own timers, mainly the reverter's
queue step, ran inside a write to clangd that met a full pipe (not clangd's includer
lookup: T-130's premise refuted, 10f25ad); D-156 (e), the queue step waits out the
filter, cuts it to 0.21 - 0.29 s (0108, 0111). D-160 (0111): the "residual write
stall" was the reverter's filter run inside a blocked send (the pipe held the write
10 - 15 ms; `send_process` then waits a fixed 20 ms); the block is the reverts' first
file opens waiting for G DATA's on-access scan, starved by clangd's load (7 - 9 of 11
cores, preambles unthrottled). O-79 closed (D-161, 0112): T-128 ships with (e) and
(p); with the scan off (the owner, 2026-11-04) the pair blocks 0.075 - 0.116 s; its
shape and done when ruled (D-162), roots and opt-out (D-163); built 2026-11-04
(0113): `lisp/emacs-cpp-reverter.el`; S20 `shipped` PASS on the Mac, Arch on H-23.
Emacs's
`process-attributes` CPU times are 41.7 times too small on Apple silicon: S18's Mac
cost misread; rerun (D-164, 0114): 61 - 64 ms per 1000 records, recorded, not judged
(D-165, O-80 closed); the report to Emacs drafted, H-24.

## Self-test (before the first edit of a session)
Answer from the docs, not from memory; a miss means re-read, not edit.
- Which two machines does the config serve, and on which one do budgets bind (DESIGN 3,
  D-050, D-057)?
- What did the newest journal entry assume, and what would break it?
- Which `TODO_human.md` item does the newest open task wait on, and what is its done
  when?
- Which O-n waits on the owner's ruling, and what does the session recommend?

## Hard rules (each with its reason)
- Change-size ladder: tier 1 trivial = commit with Reasoning only; tier 2 feature = `done
  when` agreed first, then code + journal entry. LLM proposes the tier, owner rules,
  commit body names it. No tier 2 work without a DESIGN section.
- Tier 3 risky (new subsystem, real-data path, performance or hardware claim, anything
  the risk register names) = PASS spike first; no tier 3 code without one. Reason:
  the ccls hybrid (D-023, D-024) passed its spike in one session and aborted in one run
  in five once built; spike and branch kept it out of main (POSTMORTEM 2026-10-08).
- Spike code is never promoted to app code; lift numbers and patterns, write fresh.
- Before the first spike or tier 2/3 work: DESIGN section 1's `Searches:` line lists the
  searches (query, date; the web, the platform's package repository, code hosts), every tool
  they name is a table row, (R) until read, never dropped, and the closest tool is read from
  its own repository. Reason: the standard's rule 31 (2.16.0).
- Every decision is a `D-nnn` row in the DESIGN decisions ledger; cite ids, not section
  numbers; another repo's decision is cited `<repo>:D-nnn`. A new dependency, network
  call, credential or file outside the repo needs its `D-nnn` before code.
- Plans and audits are grounded: every file, function, API or command the plan names is
  verified to exist or marked NEW; every recorded defect cites its evidence or is marked
  UNVERIFIED. A plan with more than a few commits is written as `- [ ] step (~N min)` lines
  in the plan file when it is approved, the estimate on the step's first line and alone in
  its parentheses (a note goes after them), ticked `- [x]` as steps are done, with `done N
  of M, now: <step> (~X min, Y in)` in chat every few commits. A task the owner calls small
  means minutes. Estimate the session's own work; owner wait is reported apart. A step off
  by more than twice its estimate, either way, is one clause of the progress line; keep
  working: the owner stops a plan, the session never does; scope that grows becomes a new
  step with its own estimate. A ruling on cost, size, cadence or measurement says what to
  record, never when to stop: work the owner asked for is never pushed to "a fresh
  session", and "continue" means in this session. The session-close block is not a plan
  step. Tick with the
  Edit tool, never a shell edit; the plan-approval call goes after a confirmed successful
  plan write, never in the same parallel batch.
- Real-data / real-device work is a conversation: the session runs what it can reach
  (the Mac this session runs on, its trees, its tools), dry-runs first, reads the logs;
  the owner's part (the Arch machine, RMO, accounts, sending reports) is an `H-n` item of
  numbered steps with each command inline, printed in chat when created and continued with
  "step N of M"; only what the owner's hands must do, never a pointer to RUN.md; a system
  action (install, reboot) is named and agreed alone before it enters a step. Each step
  carries literal values, never a variable from an earlier step or session; a secret is
  restated in chat only, never in a tracked file.
- `TASKS.md` is the LLM's work, `TODO_human.md` the owner's queue. A done `H-n` is deleted
  in the commit that folds its result into the journal or DESIGN; an `H-n` the owner puts
  off moves to `## Parked` unchanged. Reason: owner runs sat in CLAUDE.md's status
  paragraph, TASKS rows and RUN.md files at once; S10 has waited since 2026-10-09 (O-12).
- A TASKS row is one measured result or one feature, sized in session time (S under an
  hour, M up to half a working day, L up to one working day, nothing bigger). A done when
  that lists several independent results is split when written, the split shown to the
  owner; a FAIL found while measuring gets its own row, and the measuring row's status
  becomes `waits on T-nnn`; a row opened mid-flight is announced with its size. A row past a
  working day, or at its third journal entry, pauses the work, never the session: report its
  real size, split the rest, go on. Reason: the standard's rule 30 (2.16.0, 2.17.0).
- RESEARCH docs carry findings, DESIGN carries verdicts; never the other way round.
- External reviews (LLM chats, human critiques) are folded into a journal entry (taken /
  not taken, each with a reason, attribution, date) plus DESIGN edits; the raw transcript
  is then deleted. Reason: transcripts rot and get re-read instead of DESIGN.
- Fail loudly: strict config, no silent fallbacks, no swallowed errors.
- `make docs-check` (from `standard.mk`) passes before a commit that touches docs. It
  reads docs only; code checks are `make test`. `docs-check` stays docs-only; never chain
  tests or lint into it. A commit the pre-commit fast pass blocks (exit 1) is fixed, or its
  hit accepted after a look with `own fast accept ... --reason` (the standard's README,
  rule 17); exit 2 is reported, never bypassed with `--no-verify`.
- Every package is configured in exactly one `use-package` form; modules load via
  `require` in the order listed in `init.el`. Reason: a missing module or package must
  fail at startup (DESIGN 4, 5), not half-load.
- Makefile / justfile default target is `help`; bare `make` / `just` never builds.
- ASCII in code (checked) and in docs (this repository's choice; the check notes dashes,
  smart quotes and emoji). No invented abbreviations; "land" never means a change arrives,
  is merged or ships ("is done", "goes into", "ships in"; the standard's 2.17.0).
- Shell scripts are `#!/bin/sh` or `#!/bin/bash`; no zsh-only syntax; quote globs that
  must not expand; loops go in a script file, not a one-liner. A command left running
  unattended (background, a long test suite) gets `</dev/null`, so a prompt fails at once
  instead of waiting forever. Reason: C-11, `make test` sat on a grammar prompt for
  1 h 50 min on the reviewer's machine (0084).
- Work for a sibling repo goes into `<sibling>/emacs-cpp_handoff.md` (shape:
  `llm_vibecoding_standard/templates/handoff.md`); never edit a sibling's other files. A
  pending handoff from this repo already there is rewritten, still-standing content carried
  forward (`## Still standing`).
- Ask before launching subagents; do not propose them either.
- A choice offered to the owner: every option states its case against, the recommended one
  included; the premises are verified first or marked UNVERIFIED; check for an option that
  combines the others before asking. Reason: review 0084's "compiling lisp/ gains nothing"
  rested on a harness the review itself withdrew; S17 measured 510 ms where it said none.
- A failure that reached a person or did damage gets a short POSTMORTEM entry in the commit
  that fixes it; a failed direction a full one; normal work (a test failing before done, a
  typo, a rerun) none. Reason: the standard's rule (llm_vibecoding_standard 2.14.0).
- No names, user names, handles or e-mail addresses of people in `.md` files or in commit
  message text (subjects, bodies); "the owner", "a reviewer", `<repository URL>`,
  `/home/USER` instead. Model attribution trailers stay; author and committer fields are
  git's. Reason: the owner, 2026-11-08 (D-196); the history was rewritten to remove them.
- No first-person authorship for the owner in any file, commit or text for others: the
  work was written by the models named in the `Co-Authored-By` trailers. Reason: the
  standard's rule (2.14.0).
- A generated `STATUS.md` is a hint, never the project's record; never commit it, it sits
  in `.gitignore`. Reason: the standard's rule (2.14.0).
- Never kill a process by name or pattern (`pkill`, `killall`, `kill $(pgrep ...)`); kill
  only a pid recorded at start, or its process group. Reason: the standard's rule (2.14.0;
  a `pkill` closed every terminal of its owner); `docs-check` fails on these forms.

## Git
- Commit each self-contained change unasked; conventional prefixes; body has a
  `Reasoning:` section with the labels `What was wrong:`, `Evidence:`, `Ruled out:` and a
  `Tier: 1|2|3` line; explicit paths, never `-A`; push only when asked.
- Milestone tags only when the owner confirms; risky directions branch from a tag.

## Journal
- Every tier 2 / 3 change and every spike result gets `docs/journal/NNNN-slug.md` from
  `docs/journal/TEMPLATE.md`, committed WITH the code; update the `JOURNAL.md` index.
- Teaching-style plain English if the owner does not read the language fluently; each entry
  carries the assumptions + risks ledger.

## Tests
- New logic ships with tests. `make test` before committing code, on the machine at
  hand, Arch or the Mac (D-058). Docs-only commits skip it. Test in the profile you
  ship. `make test` runs in a temporary HOME; `REAL_HOME=1` uses the real one (D-104).

## Docs-sync
A change that affects DESIGN, README, TASKS, TODO_human, spikes/README or the journal
updates them in the same commit; contradicted older text is marked superseded in that
commit.

## Session close
The plan checklist is ticked through before this block. An `H-n` added or continued this
session has its remaining steps printed in the final message, "step N of M".
Every session ends with this block, verbatim headings:
```
OPEN questions: Q-n ..., O-n ...   (or: none)
TASKS delta: opened T-nnn ..., done T-nnn -> NNNN ...
TODO_human delta: added H-n ..., parked H-n ..., removed H-n ... (or: none)
Docs touched: DESIGN X.Y (D-nnn), ...
Next blocking spike: Sn <name> / none
Commits: <hash> tier N <subject> ...
Failures: <POSTMORTEM entries written this session> (or: none)
Estimates: <step> ~E min, work W, wait V; ...   (one per plan step)
```

# Compact instructions
When the conversation is compacted, keep: the plan file path, its checklist state and its
Checkpoint block verbatim; the current step; the D-nnn ids and files touched this session;
the OPEN Q-n and O-n; the last session-close block. Drop: tool outputs, file contents,
exploration and dead ends. After a compaction, re-read the plan file first, then only the
DESIGN sections the current step names.

## Layout
- `ARCHITECTURE.md` (overview for any reader, 2026-11-04), `DESIGN.md`, `POSTMORTEM.md`,
  `JOURNAL.md` + `docs/journal/`, `TASKS.md`,
  `TODO_human.md`, `spikes/`,
  `HANDOFF.md` (summary for outside reviewers, 2026-10-20; cites ids, not a source),
  `RESEARCH_*.md`, `standard.mk` + `scripts/check-standard.sh` + `scripts/commit-msg.sh`,
  then the code directories.
