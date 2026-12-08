# 0192 - `C-c l M`: refuse what moves nothing, write the project's style (T-265)

- **Date:** 2026-12-08
- **Commits:** this entry's commit
- **Tier:** 2
- **Decisions:** D-278, D-094 (`C-c l M` through clang-move), D-277 (true names)
- **Done when:** the command refuses a name list clang-move matches nowhere and a target
  equal to a source, passes `-style=file`; ERT cases; W-2 job 12 rehearsed again
  (TASKS T-265).
- **Disk:** nothing in the repository; the rehearsal ran on a W-2 copy in the session's
  scratchpad.

> Plain English for someone who does not read Emacs Lisp fluently.

## What + why
The rehearsal of W-2 job 12 (journal 0189) found three faults in `C-c l M`:
- **F12:** the prompt's default, the unqualified name at point (`Rectangle`), moved
  nothing, yet the command wrote two empty files and said "Moved". clang-move puts
  `::` in front of each name and so looks for a `Rectangle` in the global namespace.
- **F13:** a To header equal to the From header emptied it.
- **F16:** the new files came out with 2-space indentation, clang-move's default style,
  not the project's 4.

Now, before it runs, the command asks clang-move which declarations the old header
holds (`-dump_decls`, a JSON list of qualified names). It refuses any asked name that
is not among them and lists those it found. It also refuses a new file that is one of
the old ones, or a header equal to the source. The move itself runs with `-style=file`.

## Concepts (Emacs Lisp) explained
- **`call-process` with a destination list.** `(list t FILE)` sends the program's output
  into the current buffer and its error output to FILE. The JSON is read from the
  buffer, and a failure shows the tool's own message from the file.
- **`json-parse-buffer`** reads the JSON at point into Lisp lists and alists.

## Key files walked
- `lisp/emacs-cpp-refactor.el` - `emacs-cpp-refactor--declarations` (the dump),
  `emacs-cpp-refactor--check-move` (the refusals), `emacs-cpp-refactor-move` (`-style=file`,
  the prompt now asks for qualified names).
- `test/emacs-cpp-refactor-test.el` - the stub clang-move answers `-dump_decls` with
  `geom::Foo`; `emacs-cpp-refactor-move-refusals`: `Foo`, `geom::Bar`, `geom::Foo,Bar`
  refused naming `geom::Foo`; three equal-file cases refused; `::geom::Foo` accepted.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a name clang-move can move is one `-dump_decls` lists. **Would break if:**
  it moved something the dump leaves out (a declaration only in the old source).
  The refusal would then block a working move. **DESIGN bet:** D-278.
- **Assumed:** `-style=file` finds the project's `.clang-format` from the new files'
  folder. **Would break if:** a project has none; clang-format's fallback style
  (llvm) applies, as before.

## How to verify
- `make test`: the move cases pass.
- Done 2026-12-08 on the Mac, on a fresh W-2 copy, job 12's keys:
  - `Rectangle`: refused, "clang-move finds no Rectangle in rectangle.h (it wants
    qualified names); there: geo::Rectangle"; no file written.
  - `geo::Rectangle` to `include/shapes/rect.h` and `src/rect.cc`: moved, 0.68 s. The new
    header's members are indented 4 spaces, `public:` 2 (the project's `.clang-format`,
    LLVM-based, IndentWidth 4).
  - From `rect.h` to `rect.h`: refused, "the new header and source must be new files,
    not rect.h or rect.cc"; no file changed.
