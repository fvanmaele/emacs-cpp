# 0193 - The reverter: undone edits reload the file; two faults of job 5 found (T-267)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2
- **Decisions:** D-279 (undone edits reload), D-191 (the question), O-142 (its form)
- **Done when:** F19 reproduced or ruled out by a probe repeating the first attempt,
  each confirmed fault fixed with an ERT case, W-4 job 5 rehearsed again (TASKS T-267).
  Reached for F18 and F20; F19's cause is a dialog, whose form waits on O-142 (T-274).
- **Disk:** nothing in the repository; the rehearsal ran on a W-4 copy in the session's
  scratchpad.

> Plain English for someone who does not read Emacs Lisp fluently.

## What + why
The rehearsal of W-4 job 5 (journal 0189) found three faults in the reverter's question
about an edited buffer whose file changed on disk (D-191):
- **F18:** after `d` and quitting ediff, the question came again.
- **F19:** on the first attempt the unsaved edit was gone.
- **F20:** after `C-/` undid the edit, the buffer was unmodified but held the other
  branch's text, and nothing reloaded it.

Probes in the copy's Emacs, each question, answer and revert logged:
- **F18** came from the rehearsal itself. It called the question function directly, so
  the buffer stayed in the list of buffers to ask. Through the reverter's own timer
  (the focus test overridden, as the copy's frame had no focus), the buffer is taken
  off the list before it is asked. After `d`, `q` and `y` no question came again (two
  runs).
- **F19** was reproduced, with its cause. The repeated question came as a dialog, not in
  the minibuffer. The owner, seeing a dialog appear on the screen, pressed "Load from
  disk", which reloaded the file and dropped the edit. `read-multiple-choice` shows a
  dialog when the last input was a mouse event or a frame event (ediff's control frame
  had just closed). Which form the question should take is O-142; the fix is T-274.
  The first attempt's loss fits the same shape (UNVERIFIED).
- **F20** was confirmed and is fixed. Emacs's undo marks a buffer unmodified when its
  text matches the file as last visited, not as it is now on disk. A buffer kept for its
  edits now gets a check after each command: once it is unmodified while its file is
  newer, it is queued for an ordinary revert.

Found meanwhile: after an auto-save, `d` (ediff's `ediff-current-file`) asks "Buffer has
been auto-saved recently.  Compare with auto-save file?". `y` compares the buffer with
its own auto-save, not with the file the checkout changed: T-275.

One run (run 2) found Emacs's own question "changed on disk; really edit the buffer?"
open before the reverter's, so `d` and `y` went into the buffer as text. It did not come
again with a trace on (run 3); its cause is not known (UNVERIFIED).

## Concepts (Emacs Lisp) explained
- **A buffer-local hook.** `(add-hook 'post-command-hook FN nil t)` runs FN after each
  command only while that buffer is current. FN removes itself with the same `t`.
- **`permanent-local-hook`.** A property that keeps a function on a buffer-local hook
  when the buffer's major mode changes, like the reverter's other per-buffer state.
- **`verify-visited-file-modtime`** is nil when the file on disk is newer than the text
  the buffer last read or wrote.

## Key files walked
- `lisp/emacs-cpp-reverter.el` - `emacs-cpp-reverter--on-undone` (new; the check and
  the queued revert), `emacs-cpp-reverter--conflict` (adds it).
- `test/emacs-cpp-reverter-test.el` - `emacs-cpp-reverter-undone-after-keep`: edited,
  changed on disk, answered keep; a command while edited leaves it; after `undo` the
  buffer is reloaded with the new text and the check is gone. Fails without the fix.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the edits are undone by a command run in that buffer. **Would break if:**
  they were undone from another buffer (ediff's control panel restoring a region); the
  check would wait for the next command in the buffer. **DESIGN bet:** D-279.
- **Assumed:** a user who undoes every edit wants the file's current text. **Would break
  if:** one undoes to read the old text; it is reloaded. **DESIGN bet:** D-279.
- **Assumed:** the question shows as a dialog after a click back into Emacs.
  **Would break if:** a click that gives the frame focus is not delivered as an event.
  UNVERIFIED by a real click; O-142.

## How to verify
- `make test`: `emacs-cpp-reverter-undone-after-keep` passes, as does
  `emacs-cpp-reverter-ask`.
- Done 2026-12-08 on the Mac, on a W-4 copy with dialogs off, through the reverter's
  timer: an `x` typed in `src/rect_impl.cc`, `git checkout main` - one question; `d` -
  ediff; `q`, `y` - no second question; `C-/` - the buffer reloaded, unmodified, current
  with the file.
