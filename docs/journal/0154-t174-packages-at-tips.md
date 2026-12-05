# 0154 - T-174: every package at its branch's tip

- **Date:** 2026-12-05
- **Commits:** see `git log --grep "D-225"` (one per patched or large package, the ten
  small ones together, the diff-hl one with the code below)
- **Tier:** 2
- **Decisions:** D-225 (submodules at their tracked tips), D-153 (the reverter holds
  diff-hl's revert hook back: its new name)
- **Done when:** every submodule at its tip or held at its old pin with a row; the 6 package
  patches apply (rebased where needed); `make packages` clean; `make test` passes on the Mac
  with no test lost (218 before); the Mac's startup median reported against before; every
  finding of the packages' API review fixed or a row; Arch on an owner item.

> Plain English: what moving every vendored package to its newest commit changed, and the
> one break it caused.

## What + why
The owner asked for the latest revisions of the submodules. None had moved since the
packages were vendored in October; 22 of 33 were behind their tracked branch, from one
commit (dash, marginalia, yasnippet) to 207 (diff-hl). Each moved to the tip of the
branch `.gitmodules` names (or the remote's default), not to a release tag (D-225).

Two of the six local patches no longer applied: upstream had rewritten lines next to them.
projectile's `projectile-find-references` now reads its symbol with
`projectile--read-search-string-with-default` (c9fdbe9), and consult-eglot sorts replies
with a new `consult-eglot--compare-responses` (3e4d9a4). Neither upstream change does what
the patch does, so both patches were replayed with `git am --3way` on the tip, the conflict
resolved by keeping upstream's new line and the patch's change, and exported again with
`git format-patch`. consult's and pdf-tools' patches apply unchanged.

The break: diff-hl removed `diff-hl-after-revert` (f3408d5). Its mode now puts
`diff-hl-update-once` on `after-revert-hook`, and that function no longer draws: it arms an
idle timer that draws once Emacs waits for input. The reverter holds diff-hl's revert hook
back by name while it reverts (D-153: the marks must wait for the VC state it refreshes
later), and stops loudly when the name is gone, which is what happened: 65 tests failed at
the first `find-file` with "diff-hl lacks diff-hl-after-revert". The reverter now holds
back `diff-hl-update-once`; its own refresh still calls `diff-hl-update` directly, so its
path is unchanged. A visited file's marks now appear at the first idle moment rather than
during `find-file`; in an interactive Emacs that is right after the file shows.

Measured on the Mac: `make test` 218 run, 0 unexpected, 2 skipped, 99 s (before: the same
counts, 98 s). Startup median 0.548 s (min 0.509, max 0.581, load 5) against 0.635 s
before (min 0.469, max 0.732, load 4): no change beyond the noise. The size of `lib/`
before the bump was not measured (48648 KB after); the one leftover the bump made, diff-hl's
`diff-hl-inline-popup.elc` (its `.el` was renamed upstream, and `make packages` deletes only
`.elc` files whose `.el` exists), was moved aside into the session's scratch directory.

Upstream changes a user will notice (from the packages' API review, 2026-12-05):
- projectile: `C-c p n` is a prefix of sibling-project commands; `C-c p ?` and the search
  prompts read free text, empty meaning the symbol at point, `M-n` for suggestions.
- dape: launch and attach requests no longer time out (29a3cbf): a hung adapter waits.
- breadcrumb: the separator in the header line is `>` (was ` > `); a click on a crumb jumps.
- magit: costly hunk features turn off past `long-line-threshold`.
- markdown-mode: highlighting is computed for whole blocks (inline markup across lines).

## Concepts (Emacs Lisp) explained
- **A buffer-local hook bound with `let`.** `after-revert-hook` holds diff-hl's function
  only in diff-hl's buffers (`add-hook ... nil t`). Inside that buffer, `(let
  ((after-revert-hook (remq 'diff-hl-update-once after-revert-hook))) ...)` binds the
  buffer's own value for the duration of `revert-buffer`, so the function is skipped once
  and is back afterwards.
- **Idle timers in batch.** `run-with-idle-timer` fires when Emacs waits for input. Batch
  Emacs never waits, so `test/init-git-test.el` runs diff-hl's timer itself with
  `timer-event-handler` before it looks at the marks.

## Key files walked
- `lisp/emacs-cpp-reverter.el` - `emacs-cpp-reverter--revert` holds the hook back; the
  `with-eval-after-load 'diff-hl` check names the new function.
- `lisp/init-git.el` - the dead `diff-hl-magit-pre-refresh` hook dropped (an alias of
  `ignore` since diff-hl 1.11.0).
- `patches/projectile/0001-*.patch`, `patches/consult-eglot/0001-*.patch` - rebased.

## Assumptions + risks
- **Assumed:** marks drawn at the first idle moment after `find-file` look the same to the
  owner as marks drawn during it. **Would break if:** a command opens many files without
  waiting for input in between; their marks wait until it ends. **DESIGN bet:** D-225.
- **Assumed:** S20's reverter numbers (D-168, D-169) hold, since the reverter's own path
  calls the same `diff-hl-update`. **Would break if:** diff-hl's other upstream changes made
  `diff-hl-update` slower; not measured this session.
- **Assumed:** a tip is as steady as a tag for these packages. **Would break if:** a
  half-finished upstream change shows up in daily use; then that package goes back to its
  old pin with one `git revert` (one commit per risky package).

## How to verify
The owner's hand check on the Mac (H-46, 2026-12-05): magit, diff-hl's marks at the
first idle moment, `M-o` symbols, `M-?`, treemacs and dape passed (steps 1 - 8); the
breadcrumb step named no place for the cursor, and a single crumb has no `>`, so it is
asked again with the cursor in a nested method. Asked again (2026-12-05): no names until
a space and `C-/`, then the names: a cancelled Imenu scan is never retried (T-207, O-104).
`git submodule status` shows no `+`; `make packages` ends "33 packages, 6 patches in force,
182 files compiled, 6 manuals"; `make test </dev/null` prints `Ran 218 tests, 216 results as
expected, 0 unexpected, 2 skipped`. In Emacs: a changed file under git shows its marks right
after it opens; `C-c p ?` asks for a symbol with an empty prompt. Arch: the owner item.
