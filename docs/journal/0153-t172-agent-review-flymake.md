# 0153 - T-172: an agent's review as Flymake diagnostics

- **Date:** 2026-12-03
- **Commits:** see `git log --grep "T-172"`
- **Tier:** 2 (owner 2026-12-03: "Tier 2, D-nnn, separate origin")
- **Decisions:** D-224 (the review in Flymake, origin `claude-review`, the `claude`
  program a new dependency)
- **Done when:** agreed 2026-12-03 ("Agree as proposed"), T-172's seven points.

> Plain English for someone who does not read Emacs Lisp fluently: what the review
> command does, and the few Lisp idioms it rests on.

## What + why
The owner wanted an agent, such as Claude Code, to review the code and Flymake to jump
to the places it names. No package does that (DESIGN 12.2's searches): the Claude Code
packages send Flymake's diagnostics to the agent, and agent-review keeps its findings in
a list of its own. `C-c l R` hands `git diff HEAD` to `claude -p` with read-only tools
(Read, Grep, Glob), no MCP server and a JSON schema for the answer; the findings come
back as data, not prose, and become Flymake diagnostics with their own origin,
`claude-review`. So `M-g f`, `C-c l e` and `next-error` reach them, and they never read
as clangd's.

Each finding carries the text of its line. Lines move while the owner edits, so a
finding is placed at the nearest line that still has that text, and a finding whose
text is gone is counted as stale instead of being shown on the wrong line.

## Concepts (Emacs Lisp) explained
- **Flymake backend.** A function in `flymake-diagnostic-functions` that Flymake calls
  with a callback (`report-fn`); it hands back a list of diagnostics. The review's
  backend only reads the stored findings: it never starts the agent, whose run costs
  money.
- **Buffer-local hook.** `add-hook ... t` changes only the current buffer's list.
  Eglot replaces that list when it manages a buffer, so the review's backend is added
  again from `eglot-managed-mode-hook`.
- **Process sentinel.** The function Emacs calls when the `claude` process ends. An
  error signalled there is only a line in the echo area (and ends a batch Emacs), so
  the sentinel catches it and shows it in `*Warnings*` with the log buffer.
- **`let-alist`.** Reads a parsed JSON object as `.file`, `.line` and so on.
- **`flymake-list-only-diagnostics`.** A global list of (KEY . DIAGNOSTICS) that
  Flymake's project list (`C-c l e`) shows for files no buffer checks. Eglot keys
  clangd's entries by the file name, so the review's entries are keyed
  `FILE#claude-review`: eglot never overwrites them nor takes them for clangd's.

## Key files walked
- `lisp/emacs-cpp-review.el` - `emacs-cpp-review` (diff, process, stdin),
  `emacs-cpp-review--finish` (the checks on the answer), `emacs-cpp-review--locate`
  (the anchor), `emacs-cpp-review-flymake` (the backend).
- `lisp/init-lsp.el` - requires it, `C-c l R`.
- `test/emacs-cpp-review-test.el` - nine tests, most with a fake `claude` script.

## Assumptions + risks
- **Assumed:** the `claude` program keeps `structured_output`, `is_error`,
  `permission_denials` and `total_cost_usd` in its JSON answer. **Would break if:** a
  Claude Code release renames them; then the review stops with "no structured_output",
  loudly. **DESIGN bet:** D-224.
- **Assumed:** a review's file names are under the git root's true name, as Flymake's
  project list compares them by prefix. **Would break if:** the project is opened
  through a symbolic link; findings of files not visited would then be missing from
  `C-c l e` (still shown in the visited buffers).
- **Assumed:** the line's text is a good enough anchor. **Would break if:** the same
  text stands on many lines (a lone `}`); the nearest one is taken.
- **Assumed:** eglot writes and reads `flymake-list-only-diagnostics` only under the
  file name itself (eglot.el lines 3546, 3617). **Would break if:** a later eglot
  matches keys by prefix; then the review's entries could again be overwritten.
- **Assumed:** a review costs about a dollar. **Would break if:** the diff is larger
  than this module's; the first real run cost 1.53 USD for 2 files.

## How to verify
`make test` (the nine `emacs-cpp-review-*` tests). By hand: change a file in a git
project, `C-c l R`, wait for "Review: N findings ...", `C-c l e`, `RET` on a line.

## Real run
2026-12-03 on the Mac, claude 2.1.334, the session's own uncommitted diff of this
feature (`git add -N` for the new files), a batch Emacs with the shipped config
(T-172's point 6):
- 368 s, 1.53 USD (more than the dollar guessed when the done when was agreed);
  exit 0, `structured_output` held 6 findings, all in 2 files, 0 stale, 0 outside.
- One refused tool call, shown as a warning: a Glob of `/opt/local/share/emacs`
  (outside the root) looking for eglot's and Flymake's sources. The agent made its
  points without them.
- Flymake in the visited `emacs-cpp-review.el` showed its 5 findings; `C-c l e`
  listed all 6, the one in `init-lsp.el` (not visited) with `nil` as its column;
  `RET` on the first entry jumped to `emacs-cpp-review.el` line 87, the line named.

The six findings were read against the code and Emacs's sources; all six were right
and all six were taken:
1. Git's standard error went into the diff (`call-process` with destination `t`): a
   warning would have been reviewed, and passed the empty-diff check. It now goes to a
   file of its own.
2. Findings of a file visited with Flymake got no list entry, so they left `C-c l e`
   when its buffer was killed. Entries now follow Flymake's state per file: removed
   while a buffer reports them, written again when Flymake turns off or the buffer
   goes.
3. Eglot overwrites or takes the first list entry keyed by the file name (eglot.el
   lines 3546, 3617, checked): the review's entries are keyed `FILE#claude-review`.
4. `forward-line` past the end of a last line without a newline reports no shortfall,
   so a line number one past the end was accepted. The line reached is now checked.
5. The search for an anchor's text counted lines from the start for each match
   (quadratic). It now counts from the previous match.
6. The module's `(require 'flymake)` loaded Flymake at startup. The review command
   loads it now; a test runs a bare Emacs that requires the module and checks Flymake
   is not loaded.
The `nil` column is gone too: a list entry points at its line's first non-blank
character. Each fix has a test (`emacs-cpp-review-locate`,
`emacs-cpp-review-loads-without-flymake`, and the eglot, Flymake-off and killed-buffer
steps of `emacs-cpp-review-unvisited-stale-outside`). Not rerun against the agent: a
second paid run would check the agent, not the fixes, which the tests pin.
