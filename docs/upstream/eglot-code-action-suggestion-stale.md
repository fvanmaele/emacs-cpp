# Emacs bug draft: eglot-code-actions offers a stale cached suggestion, missing a quickfix

Draft for Emacs's bug tracker (`M-x report-emacs-bug`, eglot). Not sent; the owner sends
it (T-266). Found rehearsing walkthrough W-2 (journal 0189, F6), reproduced 2026-12-08
(journal 0195).

---

**Subject:** eglot: eglot-code-actions reuses the code-action suggestion computed before
the diagnostics arrived, so a quickfix is missing

### Environment
GNU Emacs 31.1 (MacPorts, arm64 macOS), its own eglot 1.24.31,
`eglot-code-action-indications` at its default `(eldoc-hint left-fringe margin)`;
clangd 23.1.7 with a `.clang-tidy` enabling `modernize-use-nullptr`.

### Reproduction
```
main.cc:  #include <cstddef>
          #include <iostream>
          #include <memory>
          #include <vector>

          int main(int argc, char **argv) {
              if (argc < 1 || argv[0] == NULL) { return 1; }
              return 0;
          }
```
The includes only make clangd's first parse slow enough (about a second here) for
step 1 to come before the diagnostics; with `<cstddef>` alone they came first and the
fault did not show. With the four includes it showed in 3 of 3 runs (2026-12-08).
1. Open `main.cc` (eglot connects) and right away move point onto `NULL` with a
   command (`C-s NULL RET M-b`), before clangd publishes its diagnostics.
2. Wait a few seconds: the clang-tidy diagnostic "Use nullptr" appears on `NULL`.
3. `M-x eglot-code-actions` without moving point: the menu offers "Expand macro
   'NULL'", "Extract subexpression to variable" and "Swap operands to ==", not
   clang-tidy's "change 'NULL' to 'nullptr'".
4. Move point away and back, then `M-x eglot-code-actions`: the fix is offered, first.

A `textDocument/codeAction` request for the same range at step 3 (calling
`(eglot-code-actions BEG END)` from Lisp) does return the fix.

### Cause
`eglot-code-action-suggestion` (on `eldoc-documentation-functions`) asks for the code
actions at point when point arrives, and stores them in `eglot--suggestion-overlay`.
At step 1 no diagnostic is known yet, so the request's `context.diagnostics` is empty and
clangd answers without the diagnostic's fix. `eglot-code-actions` then takes its
`shortcut`: when the overlay spans the same bounds it uses the overlay's
`eglot--actions` instead of asking the server. For `NULL` the bounds are the same with
or without the diagnostic (the diagnostic's range and the sexp at point are both the
token), so the suggestion computed without the diagnostic is reused after it arrived.
Nothing refreshes the overlay when `textDocument/publishDiagnostics` changes the
diagnostics, only a new eldoc run after point moves.

When the stale suggestion holds exactly one action, `eglot-code-actions` executes it
without asking (`(and shortcut actions (null (cdr actions)))`), so the key can run an
action other than the quickfix the user sees in the diagnostic.

### Possible fixes
- Delete `eglot--suggestion-overlay` (or mark it stale) when diagnostics for the buffer
  are published, so the next `eglot-code-actions` asks the server.
- Or keep the diagnostics sent with the suggestion's request on the overlay and take
  the shortcut only when `eglot--flymake-sniff-diagnostics` still finds the same ones.
