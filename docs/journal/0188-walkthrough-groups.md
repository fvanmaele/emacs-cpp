# 0188 - Walkthrough groups W-1 - W-5 and their copy maker (T-252)

- **Date:** 2026-12-08
- **Commits:** this entry's commit (`scripts/walkthrough-copy.sh`, its test, DESIGN's
  Walkthroughs section)
- **Tier:** 2
- **Decisions:** D-271 (where copies live), D-266 (one spelling of a path on macOS)
- **Done when:** T-252 (the plan of 2026-12-08, approved): every feature of the README's
  usage parts, `docs/MANUAL.md`, `docs/CHEATSHEET.md` and the `C-c` maps in one group or
  named as left out; DESIGN's Walkthroughs table holds W-1 - W-5 with jobs and a pass
  line; the script writes a copy outside the repository and prints its size; an ERT test
  makes a copy and configures it; `make test`.
- **Disk:** a copy is 536 KB, 1756 KB once built (`du -sk`); the session's trial copy and
  the test's copies live in the scratchpad and the test's TMPDIR; nothing in the
  repository.

> Plain English: the standard asks the owner to try the features by hand, in groups of
> about an hour, before they pile up untried. A walk must not touch the owner's own
> projects or Emacs history, so each group gets a throwaway copy: a home directory whose
> Emacs settings point at this repository, and a small C++ project to work on.

## What + why
The repository had 176 rows done and no walkthrough group (the standard's rule 38). The
owner picked walkthroughs first among the session's suggestions (2026-12-08). Five groups
cover the features of the cheat sheet and the manual: finding your way, changing code,
build / test / debug, git and files changed on disk, Python and writing. Left out, named
in DESIGN: Emacs's own everyday keys, `C-c l R` (a paid model call, no Claude login in the
copy), installing.

The copy maker writes, in a directory the owner names (D-271):
- a HOME whose `.emacs.d` links `init.el` and `early-init.el` as README step 3 does, so the
  walk's history, caches and settings stay in the copy;
- "shapes", a CMake project with presets, a class hierarchy, two namespaces, a header
  whose source has another name (`rectangle.h`, `rect_impl.cc`), a failing test, a Python
  file with cells, a Markdown file, and three git branches (one conflicts);
- `start.sh`, which starts Emacs with that HOME and a server name of its own, so the
  owner's running Emacs is untouched.

## Concepts (shell) explained
- **`pwd -P` and macOS's `/private`.** `/tmp` and `/var` are links to `/private/tmp` and
  `/private/var`. CMake writes them the short way, `pwd -P` the long way. The script names
  the copy the way CMake does, so a breakpoint, clangd and Emacs agree on one path.
- **Refusing before creating.** A DIR inside the repository is refused from its spelling
  before `mkdir`; a DIR reached through a link is checked again after.

## Key files walked
- `scripts/walkthrough-copy.sh` - the copy; `start.sh` is written with the copy's literal
  path.
- `test/walkthrough-copy-test.el` - a copy's layout, links, branches, a clean work tree,
  `start.sh`; W-1's configured database names the copy's spelling; the refusals.
- `DESIGN.md` `## Walkthroughs` - the table, the copies, the pass line, the jobs.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the jobs' expectations match what the config does. **Would break if:** a job
  is wrong; T-253's rehearsal runs every job before the owner does.
- **Assumed:** a HOME of its own still finds MacPorts' tools and the patched clangd.
  **Would break if:** a setting reads `~` for a tool: `emacs-cpp-namespace-program`'s
  default does (`~/opt/clang-change-namespace/...`), so W-2's `C-c l N` is expected to
  fail in the copy (UNVERIFIED until T-253).
- **Assumed:** `git init -b` exists (git 2.28 or later) on both machines.

## How to verify
- `make test` (the `walkthrough-copy-` cases).
- `sh scripts/walkthrough-copy.sh W-1 /tmp/walk-W-1`, then `sh /tmp/walk-W-1/start.sh`.
