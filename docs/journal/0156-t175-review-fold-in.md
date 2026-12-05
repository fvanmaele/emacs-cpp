# 0156 - T-175: multi-agent review of the patched clangd and the config, folded in

- **Date:** 2026-12-05
- **Commits:** 68dad64, 97570c1, 91d6ceb, 8c35065, 0cc1ddd (the fixes); the rows with
  this entry
- **Tier:** 1 (the fixes); the rest are TASKS rows
- **Decisions:** none new; rows cite the decisions they question (D-212, D-213, D-217,
  D-219, D-153 among them)
- **Done when:** T-175's line: each finding CONFIRMED or REFUTED with evidence, tier-1
  fixes committed with tests, every other confirmed finding a row, this entry.

> Plain English: what six reviewers found, which findings were fixed at once, which became
> rows and which were set aside, and why.

## What + why
The owner asked for a multi-agent review of the patched clangd and of emacs-cpp
(2026-12-05). Six read-only agents ran in parallel, each with its own scope: R1 clangd
navigation (patches 0001 - 0004, 0014 - 0017, 0020, 0021), R2 header flags and the
background index (0005 - 0010, 0018, 0022), R3 workspace/symbol (0011 - 0013, 0019) and
the series' tests, R4 the Lisp of LSP and navigation (init-lsp, presets, go to anything,
library index, review, eglot's watches), R5 the rest of the Lisp, the scripts and the
Makefile, R6 the upstream changes of every bumped package (T-174) against what the
config uses. Each finding came with file and line evidence and a failure case; most
were tested on probe projects or with live clangd requests in the session's scratch
directory, the rest traced by reading.

The owner's ruling (2026-12-05): small fixes now (Lisp or scripts, at most 3 files and 50
lines, with tests), the rest as rows; clangd patch fixes are rows, since each is a new
patch with ClangdTests and a rebuild.

## Key files walked
- `lisp/emacs-cpp-presets.el` - `C-c l P` with a stored preset that no longer exists.
- `lisp/emacs-cpp-review.el` - a deleted file's diagnostics, a revision read as an option.
- `lisp/init-cpp.el` - the indent rule for a class's base clause.
- `lisp/init-cells.el` - a Python shell that exits before its prompt.
- `Makefile` - `make test`'s stdin.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a finding an agent marks CONFIRMED with a probe is real; the session read
  the code of each one it fixed and of R3#1, R1#4 (S26 measures it at RMO's sites).
  **Would break if:** a probe tested another build than the shipped one (the agents
  used `~/opt/clangd-index-nav/bin/clangd`, pkgrel 5, and the pinned packages).
  **DESIGN bet:** none.
- **Assumed:** the UNVERIFIED findings set aside below are rare in the owner's work
  (no TRAMP for C++, no file named with a leading `-`). **Would break if:** the owner
  works over TRAMP. **DESIGN bet:** none.

## How to verify
`make test` (the new checks: the end of
`emacs-cpp-presets-active-defaults-stores-and-rejects-stale`,
`emacs-cpp-review-deleted-file-buffer-killed`, `emacs-cpp-review-revision-is-no-option`,
`init-cpp-indent-base-clause`, `init-cells-python-shell-exits-before-its-prompt`);
`grep -n 'review 2026-12-05' TASKS.md` lists the rows.

## Review fold-in
Source: six review agents of this session (R1 - R6), 2026-12-05. Their reports were
summarized into the session's scratch directory and read there; nothing is kept in the
repository.

Fixed at once (tier 1, with tests):
- **Taken: R4#1, `C-c l P` failed on a stored preset that no longer exists.** The
  default came from `emacs-cpp-presets-active`, which signals; now the stored preset
  only when still listed, else the first (68dad64).
- **Taken: R4#3, a buffer of a deleted file could not be killed** (its kill hook read
  the file to rebuild the list); now only a readable file is read (97570c1).
- **Taken: R4#10, `C-u C-c l R` read a revision starting with `-` as a git option**;
  `--end-of-options` before it (97570c1).
- **Taken: R4#7, a base clause on its own line (`: public B`) went to column 0.** The
  class rule now applies to the class body only.
- **Taken: R5#4, `make test` read stdin.** A prompt in a test waited for input; now
  `</dev/null` (C-11's lesson).
- **Taken: R5#6, a Python shell that exits before its prompt waited 10 s and said "no
  prompt"**; now an error at once naming the command.
- **Taken: R6#1 and the rebases of R6#2, R6#3** in T-174 (0154): diff-hl's hook
  rename, projectile's and consult-eglot's patches.
- **Taken: R5#13** (the standard's `commit-msg.sh` misreads renames) in the handoff to
  llm_vibecoding_standard (T-173, T-169).

Rows (confirmed, not fixed now): R3#1 + R3#2 T-178; R1#1 T-179; R1#2 T-180; R1#3 T-181;
R1#4 T-182; R2#1 T-183; R2#2 T-184; R2#4 + R1#7 + R2#8 T-185; R3#4 T-186; R1#6 T-187;
R2#3 + R1#5 T-188 (to measure); R3 coverage gaps T-189; R2#5 - R2#7 + R3#5 - R3#7 T-190;
R4#2 T-191; R4#4 + R4#5 T-192; R4#6 + R4#9 T-193; R5#1 T-194; R5#2 T-195; R5#5 T-196;
R5#9 + R5#10 T-197; R4#11 + R5#11 T-198; the orphan `.elc` (found in T-174) T-199; R6#4
(dape) T-200; R5#3 T-201 (to measure).

Not taken:
- **R3#3, an initialism ranks below a mid-word match** ("nac" below `Zinac`). The order
  by shape is ruled (D-119, D-120); the owner may reopen it.
- **R4#8, `--compile-commands-dir` with a TRAMP prefix.** UNVERIFIED how clangd reads
  it; the owner's C++ work is local.
- **R1#8, a template specialization's declaration answers the specialization, stock
  the primary.** UNVERIFIED; no failing case.
- **R5#7, R5#8, R5#12** (a killed stderr buffer losing fswatch's warning, a conflict
  during the open question, recentf's predicate on remote entries). UNVERIFIED, each a
  line; set aside until a case shows.
- **R6#5 (breadcrumb's separator now `>`), R6#2's behaviour (projectile's `C-c p n`
  prefix, `C-c p ?` free text), R6#7 (magit, with-editor, embark, markdown-mode,
  org-journal notes).** Upstream behaviour the owner sees in the hand check after the
  bump (H-46), no defect.
