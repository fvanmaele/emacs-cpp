# emacs-cpp user manual

The everyday actions, by task. Every key here was checked in the shipped
configuration. The complete key list is `docs/CHEATSHEET.md`.

Notation: `C-x` = hold Control, press x. `M-x` = hold Alt (Meta), press x. `C-x 2` =
Control-x, release, then 2. `RET` = Enter, `SPC` = space. `M-x name` = run a command by
name (type part of it; the list narrows as you type).

## 1. The screen
```
+------------------+-------------------------------------------------+
| project tree     | header line: RMO-gross-pitaevskii/src/main.cc   |
| (C-c t)          +-------------------------------------------------+
|                  |B|  int main() {                               |+|
| v src/           | |    ProgramOptions opts;                     | |
|     main.cc      |>|    run(opts);                               | |
| > include/       | |  }                                          | |
|                  +-------------------------------------------------+
|                  | mode line: file, line, mode, server, git branch |
+------------------+-------------------------------------------------+
| minibuffer: prompts, completion lists, messages                    |
+--------------------------------------------------------------------+
  header line:  file within the project, then the function at point
  line numbers: left of the text in files of code, text and configuration;
                not in the tree or in tool buffers (magit, compilation, help)
                (as wide as the file's last line number; scrolling keeps it)
  left fringe:  B breakpoint (red), > line the debugger stopped at
  right fringe: lines changed since the last commit (green / blue / red)
```

| Emacs word | Plain meaning |
|---|---|
| frame | an operating-system window |
| window | a pane inside the frame |
| buffer | an open file (or other text) |
| minibuffer | the line at the bottom where Emacs asks and you answer |
| region | the selected text |
| kill / yank | cut / paste |
| point | the cursor position |

## 2. How it fits together
```
 CMakePresets.json --(active preset: C-c l P, kept per project)--> build/<preset>/
                                                                      |
      +----------------------------+----------------------------------+------+
      |                            |                                         |
 compile_commands.json      .cache/clangd/index                   .cmake/api (reply)
 flags of every source      what is defined and used where             all targets
      |                            |                                         |
      +-------------+--------------+                                         |
                    v                                                        v
                 clangd <--eglot--> Emacs <--dape--> gdb <------- gdb-preset: picks a
                                      |                           target, builds it,
                         C-c p c c: cmake --build build/<preset>  then starts gdb
```
- **One preset drives everything.** The build command, the flags clangd parses with
  and the list of programs to debug all come from the active preset's build
  directory. Switching the preset restarts clangd with the other directory. Emacs
  keeps no build settings of its own.
- **A project is the folder with `.git`.** Project commands (`C-c p ...`), the tree
  and clangd all use that folder. A C++ file outside a project, or in a project
  without `CMakePresets.json`, gets no clangd.
- **clangd needs the flags of each file.** It reads them from
  `compile_commands.json`, which `cmake --preset` writes. A header has no entry of its
  own; it borrows the flags of a source file that includes it. When it cannot, the
  header shows many false errors.
- **The index is clangd's memory of the whole project.** It is built in the
  background the first time, kept in the build directory and reused after a restart:
  that is why "find usages" sees every file, and why `M-.` answers at once even before
  the file is parsed (the locally patched clangd). Each preset has its own index, so a
  first switch to a new preset indexes again.
- **Buffers outlive windows.** Closing a window, or switching it to another buffer,
  keeps the file open; `C-x b` brings it back. `**` in the mode line means unsaved
  changes.
- **The minibuffer is the one picker.** Files, buffers, symbols, commands, search
  results: all appear as a list there. Type words in any order to narrow it (`ite gpe`
  finds `include/rmo/gpe/iteration.h` in `C-c p f`; in `M-o` words match the file
  name, so there type `gpe/ite`), the arrows move, a preview shows the selected
  item (in `M-o` a PDF in a window on the right, `emacs-cpp-go-pdf-preview-width`),
  notes on the right describe it, and `C-.` offers other actions on it. Lists put
  what you chose recently first.
- **Prefix keys are grouped.** `C-x ...` is Emacs itself; `C-c` + a letter is this
  configuration (`C-c p` projects, `C-c l` code, `C-c t` tree); `C-x C-a` the debugger.
  Some keys repeat with a single letter after the first use.
- **Two fringes, two jobs.** The left fringe belongs to the debugger (breakpoints,
  current line), the right fringe to git (changed lines), so the marks never cover each
  other.
- **What lives where.** The configuration and its packages are in this repository
  (packages pinned as git submodules; `make packages` builds them; nothing is
  downloaded at startup). Your own settings (`custom.el`), history, recent files and
  bookmarks are in `~/.emacs.d/` and survive updates.
- **It fails loudly.** When something is missing, Emacs stops with a message that
  says what to do (for example `no compile_commands.json ... run cmake --preset
  debug`) instead of half working with wrong results.

## 3. Ten keys to start with
| Key | Does |
|---|---|
| `C-g` | cancel whatever is going on (press it when stuck) |
| `M-x` | run any command by name |
| `C-x C-f` | open a file |
| `C-x C-s` | save; `C-x s` saves all |
| `C-x b` | switch buffer (also lists recent files and bookmarks) |
| `C-x k` | close a buffer |
| `C-/` | undo; `C-?` redo (in a terminal: `C-M-_`) |
| `C-s` | search forward in the buffer (again `C-s`: next match, `RET`: stop) |
| `C-h k` | what does this key do? |
| `C-x C-c` | quit Emacs (asks about unsaved files) |

After a prefix key (`C-x`, `C-c p`, `C-c l`, `C-x C-a`) wait 3 seconds: a popup lists
the keys that can follow.

## 4. Moving and editing
| Key | Does |
|---|---|
| `C-a` / `C-e` | start / end of line |
| `M-<` / `M->` | start / end of buffer |
| `C-v` / `M-v` | page down / up |
| `C-l` | put the cursor line in the middle, then top, then bottom |
| `M-g g` | go to line number |
| `C-SPC` | start selecting; move to extend; `C-x h` selects everything |
| `C-w` / `M-w` / `C-y` | cut / copy / paste |
| `M-y` | paste from the list of earlier cuts |
| `C-k` | cut to the end of the line |
| `C-x C-;` | comment or uncomment the line, or the selected lines |
| `M-;` | comment or uncomment the selection; without one, a comment at the line's end |
| `M-%` | replace, asking at each match (`y` / `n`, `!` all, `q` stop) |
| `C-u C-SPC` | back to the previous position in this buffer |

After `C-x u` (undo), plain `u` undoes again.

## 5. Windows, tabs, frames
```
 C-x 2 (split below)    C-x 3 (split right)    C-x 1 (keep only this)
 +-----------+          +-----+-----+          +-----------+
 |     A     |          |     |     |          |           |
 +-----------+          |  A  |  B  |          |     A     |
 |     B     |          |     |     |          |           |
 +-----------+          +-----+-----+          +-----------+
 C-x 0 closes the window you are in.
```

| Key | Does |
|---|---|
| `C-x o` | next window; then plain `o` / `O` keeps moving forward / back |
| `C-x ^` | taller; `C-x }` / `C-x {` wider / narrower; then `^` `}` `{` `v` repeat |
| `C-x +` | make all windows the same size |
| `C-x w t` | turn the layout 90 degrees (side by side <-> stacked) |
| `C-x w o <right>` | move the buffers one window on |
| `C-x 4 f` / `C-x 4 b` | open a file / buffer in the other window |
| `C-x 4 0` | close the buffer and its window |
| `q` | in help, list and magit buffers: close it |
| `C-x t 2` | new tab (a tab is a saved window layout) |
| `C-x t o` | next tab, then `o` / `O`; `C-x t RET` picks one by name; `C-x t 0` closes |
| `C-x 5 2` / `C-x 5 0` | new / close frame |

## 6. Files and projects
| Key | Does |
|---|---|
| `C-c p p` | switch project |
| `C-c p f` | find a file of the project |
| `C-x C-r` | open a recently visited file; `C-c p e`: of this project |
| `C-c l o` | switch between header and source (`.h` <-> `.cc`) |
| `C-c t` | show / hide the project tree |
| `C-x d` | browse a directory (dired) |
| `C-x r m` / `C-x r b` | set / jump to a bookmark |
| `C-c p m` | menu of all project commands |

A new file's name: in a file prompt (`C-x C-f`, the new files of `C-c l M`) `RET` takes
the selected candidate, and a new name selects an existing file it matches: `rect.h`
selects `rectangle.h`. Type the name, then `M-RET`: that takes the text as typed (D-275).

Emacs's safety copies stay out of your projects (D-276): auto-saves (`#a.cc#`) go to
`~/.emacs.d/auto-saves/`, backups (`a.cc~`) to `~/.emacs.d/backups/`, and the lock
files that say another Emacs edits a file (`.#a.cc`) to `~/.emacs.d/locks/`, each
named by the file's whole path. `M-x recover-file` finds an auto-save there.

`C-c p f` and `M-o` list the project's files on every call, with `fd` (installed with
the system packages; Emacs does not start without it): a git project with its
submodules, tracked and untracked files, not the ignored ones, each file once.

A file changed outside Emacs (`git checkout` in a shell) is reloaded into its buffer
when the buffer has no unsaved edits. In a project (a git repository or a directory
with a `.projectile` file) this happens within about a second after the change, on
both machines; the mode line's branch and the change marks follow when a window shows
the buffer. Elsewhere it happens at once on Arch and within 5 s on the Mac. A buffer
with unsaved edits is not reloaded: in a project, once you look at it (it is shown, its
frame regains focus, or after a second without typing) Emacs asks, as CLion does: `l`
load the file from disk, dropping your edits; `k` keep yours (saving asks before
overwriting); `d` compare the two in ediff to merge (D-191). Undo all your edits there
and the buffer is reloaded from the file (D-279). A buffer you are not looking at is
named in a message until then; one whose file was deleted is too. To turn the project
behaviour off, set `emacs-cpp-revert-project-buffers` to nil (`M-x customize-variable`),
or for one project in its `.dir-locals.el`: `((nil . ((emacs-cpp-revert-project-buffers . nil))))`;
its buffers then reload as outside a project. If the warning "fswatch for ... ended"
appears, `M-x emacs-cpp-reverter-restart` starts it again.

## 7. Searching
| Key | Does |
|---|---|
| `M-s l` | lines of this buffer, with preview |
| `M-s r` | search the whole project (ripgrep), live results |
| `M-s d` | files by name |
| `C-c p r` | replace in the whole project |
| `C-.` then `E` | in a result list: copy it to a buffer; there `e` edits the files |

## 8. Working on C++
eglot starts clangd by itself when you open a C++ file of a project that has
`CMakePresets.json`. The header line shows where you are; inlay hints show parameter
names and deduced types.

| Key | Does |
|---|---|
| `M-.` | go to definition (also on an `#include` line) |
| `M-?` | find usages |
| `M-,` | back to where you were; `C-M-,` forward again |
| `C-x 4 .` | definition in the other window |
| `C-c l s` | search symbols by name, the libraries' too (`M-o`: the project's only) |
| `M-g i` | symbols of this file |
| `C-c l r` | rename everywhere |
| `C-c l a` | fixes and refactorings offered here |
| `C-c l f` | format the selection, or the file |
| `TAB` | indent; on an indented line: complete (`M-n` / `M-p` choose, `RET` take) |
| `M-g f` | errors and warnings of this file |
| `C-c l e` | errors and warnings of the project |
| `C-c l R` | an agent reviews your uncommitted changes; its findings join the list |
| `C-c l I` | hide / show inlay hints |

### A review by an agent
`C-c l R` (D-224) hands the changes of the git work tree (`git diff HEAD`: staged and
unstaged, not untracked files; `C-u C-c l R` asks for a revision to diff against) to
Claude Code's `claude` program, which may read the project's files but not change
them, run commands, or reach anything outside the project. It works in the
background; when it ends, the echo area says how many findings it made and what the
review cost. Each review is a paid model call on your Claude account: a review of two
changed files took six minutes and cost 1.53 USD (2026-12-03).

The findings are Flymake diagnostics marked `claude-review`, so they never read as
the compiler's: `M-g f`, `C-c l e` and `next-error` reach them like any other. Each
remembers the text of its line and follows it when you edit; a finding whose line is
gone is dropped and counted as stale. A new review replaces the last one's findings;
`M-x emacs-cpp-review-clear` removes them. If anything fails, the error is in
`*Warnings*` and the program's output in `*emacs-cpp-review*`.

### Moving classes to new files
`C-c l M` (D-094) moves classes, with their member definitions, from a header and its
source to a new header and source. It asks for the names, qualified as the tool wants
them (`geo::Rectangle`; the name at point is the default), then the old header and
source, then the new ones: type a new file's name and end it with `M-RET`. It refuses,
before anything changes, a name not found in the old header (it lists those it finds)
and a new file that is one of the old ones (D-278). The new header is included where
the old one was, and the old header includes the new one, so code using the classes
keeps compiling; when every class moves, the old header holds only that include and
the old source is empty. The new files follow the project's `.clang-format`. Add the
new source to its target in `CMakeLists.txt`; the closing message names it. The tool
is a patched clang-move (D-280): build it once with `packaging/clang-move/build.sh`.

### Renaming a namespace
`C-c l r` renames functions, classes, variables and the like, but not a namespace:
clangd refuses ("Cannot rename symbol: symbol is not a supported kind"), by design,
as it refuses macros and overloaded operators. `M-?` on a namespace does not help
either: clangd lists its uses but not the `namespace name { ... }` lines in other
files.

`C-c l N` does it in two steps (D-097; build the tool once with
`packaging/clang-change-namespace/build.sh`): clang-change-namespace moves the
namespace's code in every source of the active preset and the headers they
include; then a list shows each line still using `old::`, with `new::` already put
in the file's buffer. A namespace opened in one line, `namespace geo::util {`, comes
out without its outer names (`namespace calc {` for `geo::calc`), and the code stops
compiling (T-277); open it as `namespace geo { namespace util {` before the rename.
Read the list, `C-/` there takes a line back, `C-c C-c` ends
editing, `C-x s` saves. Lines it leaves (`using namespace old;`, `namespace a =
old;`, comments naming it without `::`) are for the route below. The tool formats the code it moved in LLVM style; `C-c l f`
gives it the project's.

By hand, as text, seeing every place first (checked 2026-10-10):

1. `M-s r` and `\bgpe\b` (the old name as a whole word): ripgrep lists every hit.
2. `C-.` then `E`: the list goes into a buffer; `e` there makes it editable.
3. `M-%` old name `RET` new name `RET`: `y` / `n` at each hit, `!` for all the rest.
4. `C-c C-c` writes the edits into the files' buffers; `C-x s` saves them.

Whole-word search also finds the name in `#include <rmo/gpe/...>` paths (`/` ends a
word): answer `n` there unless the directory is renamed too, or search for
`\bgpe::|namespace gpe\b` instead. `} // namespace gpe` comments are found as well.
`C-c p r` (replace in the whole project) does the same one hit at a time, without the
list.

### Changing a function's signature by hand
clangd has no "change signature" (CLion's Ctrl+F6, RESEARCH_refactoring.md). The
compiler and the list of uses do it in steps:

- **A new parameter with a default value** (`int area(double scale = 1.0)`): change
  the declaration and the definition; the calls need no edit.
- **A new name**: `C-c l r` renames it in every file (no limit since D-092).
- **Reordering or removing parameters**: change the declaration and the definition,
  then `M-?` on the function, `C-.` then `E`: the calls go into a buffer of their
  own; `RET` visits a call, `n` / `p` the next / previous. A change that looks the
  same at every call can be done as text, as for a namespace above: `M-s r` with a
  regexp, `C-.` `E`, `e`, then `C-M-%` (e.g. `area(\([^,]*\), \([^)]*\))` to
  `area(\2, \1)` swaps two arguments).
- **Checking**: `C-c p c c` builds; `M-g n` / `M-g p` step through every call the
  compiler still rejects.

The list of uses can also replace the name at each of them, where `C-c l r` is not
offered (checked 2026-10-14 on 63 files): `M-?`, `C-.` `E`, then `r`, the new
name `RET`, and `Y` (every use, in every file; `!` only does the current one), then
`C-x s !` to save them all. It changes only the name, never the arguments after it.

### Indentation settings for a project
`TAB`, `RET` and the electric characters (`}`, `;`, ...) indent by Emacs's rules,
set per project in `.dir-locals.el` in the project root (D-062, D-065). It applies
to every `.cc` and `.h` file below it, takes plain values only, and Emacs applies them
without asking. Files already open keep their old settings until reopened
(`C-x C-v RET`).

```
((c++-ts-mode . ((c-ts-indent-offset . 2)
                 (indent-tabs-mode . nil)
                 (emacs-cpp-indent-namespace-body . nil)
                 (emacs-cpp-indent-case-labels . t))))
```

| Setting | Values (default first) | clang-format option |
|---|---|---|
| `c-ts-indent-offset` | 2, or any step | `IndentWidth` |
| `indent-tabs-mode` | `t` (tabs where possible), `nil` (spaces) | `UseTab` (`Never` = `nil`) |
| `tab-width` | 8, or any width | `TabWidth` (only with tabs) |
| `c-ts-mode-indent-style` | `gnu`, `bsd`, `k&r`, `linux` | `BreakBeforeBraces` (below) |
| `emacs-cpp-indent-namespace-body` | `t`, `nil` | `NamespaceIndentation` (`All` / `None`) |
| `emacs-cpp-indent-case-labels` | `nil`, `t` | `IndentCaseLabels` |
| `emacs-cpp-indent-access-offset` | `nil` (class's column), integer | `AccessModifierOffset` |
| `emacs-cpp-indent-initializer-offset` | `nil` (the step), integer | `ConstructorInitializerIndentWidth` |
| `emacs-cpp-indent-continuation-offset` | `nil` (the step), integer | `ContinuationIndentWidth` |
| `emacs-cpp-indent-align-arguments` | `t`, `nil` | `AlignAfterOpenBracket` (`DontAlign` = `nil`) |

The numbers mean what they mean in `.clang-format`, so they can be copied from it:
`AccessModifierOffset: -1` with a step of 2 puts `public:` one column in from the
class.

`c-ts-mode-indent-style` matters only for a `{` on its own line after `if`, `for`,
`while`: `gnu` indents it one step (clang-format's `GNU` style), `bsd` keeps it at the
`if`'s column (`Allman`, `Microsoft`). `k&r` and `linux` indent like `gnu` except
labels. A `{` on the `if` line indents the same in every style.

Always done in C++ buffers, whatever the settings:
- a `{` on its own line after `namespace`, `class` or `struct` stays at the keyword's
  column; class members are one step in, also after a blank line;
- arguments after a `(` that ends its line go in by the continuation offset;
  arguments after the first on the `(` line align with the first (unless
  `emacs-cpp-indent-align-arguments` is `nil`);
- a constructor's `: member(...)` goes in by the initializer offset; later
  initializers align with the first, or stay under the `:` when the lines start with
  `,`;
- a `requires` clause on its own line goes one step in.

Settings for clang-format's built-in styles, all with `(indent-tabs-mode . nil)`
(`...` stands for `emacs-cpp-indent`):

| Setting | LLVM | Google | Chromium | Mozilla | WebKit | Microsoft | GNU |
|---|---|---|---|---|---|---|---|
| `c-ts-indent-offset` | 2 | 2 | 2 | 2 | 4 | 4 | 2 |
| `c-ts-mode-indent-style` | `gnu` | `gnu` | `gnu` | `gnu` | `gnu` | `bsd` | `gnu` |
| `...-namespace-body` | `nil` | `nil` | `nil` | `nil` | `nil` | `nil` | `nil` |
| `...-case-labels` | `nil` | `t` | `t` | `t` | `nil` | `nil` | `nil` |
| `...-access-offset` | -2 | -1 | -1 | -2 | -4 | -2 | -2 |
| `...-initializer-offset` | 4 | 4 | 4 | 2 | 4 | 4 | 4 |
| `...-continuation-offset` | 4 | 4 | 4 | 2 | 4 | 4 | 4 |
| `...-align-arguments` | `t` | `t` | `t` | `t` | `nil` | `t` | `t` |

Each column was checked 2026-10-10: a sample (namespaces, `switch`, an `if` / `else`,
long argument lists broken after the `(` and after the first argument, a template with
`requires`, classes with access specifiers and initializers) formatted by clang-format
23.1.1 in that style, stripped of all indentation, and re-indented by Emacs with the
column's values gives clang-format's text back exactly; WebKit only without nested
namespaces (below). The test `init-cpp-indent-like-clang-format-styles` keeps LLVM,
Google and WebKit that way. A project with its own `.clang-format` starts from the
column of its `BasedOnStyle` and copies the options it changes; RMO (WebKit with
own-line braces, aligned arguments and indented case labels) uses offset 4, `bsd`,
namespace body `nil`, case labels `t`, and the defaults for the rest.

What the settings cannot express:
- `NamespaceIndentation: Inner` (WebKit: only nested namespaces indented);
- `<<` chains aligned under the first `<<`, macro bodies, and lines inside code
  tree-sitter cannot parse.

Where `TAB` and clang-format differ, `C-c l f` on the lines (a region) gives
clang-format's result.

To move a line by hand, by the project's step (`c-ts-indent-offset`), with spaces or
tabs as `indent-tabs-mode` says (D-066):

| Key | Does |
|---|---|
| `M-i` | white space up to the next step, at point (`M-m` first: to the line's text) |
| `C-x TAB`, then `S-<right>` / `S-<left>` | move the selected lines one step right / left; `<right>` / `<left>`: one column; any other key ends it |
| `C-u 4 C-x TAB` | move the selected lines 4 columns right; `C-u -4` left |

`TAB` itself does not add a step: it puts the line where the rules say (a second `TAB`
completes). `C-q TAB` inserts a literal tab character.

### A project's code style, taken from a file
Two files in the project root decide how code looks, and they must agree:
- `.clang-format`: what `C-c l f` produces (clangd reads it). Without one clangd
  formats in LLVM style, so `C-c l f` rewrites the file in a style nobody chose.
- `.dir-locals.el`: what `TAB` and `RET` indent to, and the line after typing `}`,
  `;` and the like. Emacs indents by its own rules (D-065); it does not read
  `.clang-format`, and changes nothing on a line but its indentation.

Open a file that already has the project's style, then:

1. Note the indent step (2, 4 or 8 columns), tabs or spaces (`M-x whitespace-mode`
   marks tabs; run it again to hide the marks), whether the `{` of an `if` or
   `for` stands on the `if` line or on its own line, and the same for `namespace`
   and `class`.
2. Find the closest of clang-format's built-in styles. `M-!` runs a shell command in
   the file's directory; replace `FILE` by the file's name:
   ```
   for s in LLVM GNU Google Chromium Microsoft Mozilla WebKit; do
     printf '%-10s %s\n' $s "$(clang-format --style=$s FILE | diff FILE - | grep -c '^>')"
   done
   ```
   Each number is how many lines that style would change; take the smallest.
3. Write `.clang-format` in the project root with that style, e.g.
   `BasedOnStyle: Microsoft`, and show what it still changes:
   `M-! clang-format --style=file FILE | diff FILE -`. Each difference is one option to
   add. `clang-format --style=Microsoft --dump-config` lists the options with their
   values; https://clang.llvm.org/docs/ClangFormatStyleOptions.html explains them.
   Repeat until the diff is empty. Example: a file with `public:` at the class's
   column and one-line getters needs
   ```
   BasedOnStyle: Microsoft
   AccessModifierOffset: -4
   AllowShortFunctionsOnASingleLine: Inline
   ```
4. Write `.dir-locals.el` in the project root to match (settings: "Indentation
   settings for a project" above). RMO's:
   ```
   ((c++-ts-mode . ((c-ts-indent-offset . 4)
                    (indent-tabs-mode . nil)
                    (c-ts-mode-indent-style . bsd)
                    (emacs-cpp-indent-namespace-body . nil)
                    (emacs-cpp-indent-case-labels . t))))
   ```
   - `c-ts-indent-offset`: the indent step (clang-format's `IndentWidth`).
   - `indent-tabs-mode`: `nil` for spaces (`UseTab: Never`); `t` for tabs, then add
     `(tab-width . 4)` with the tab width.
   - `c-ts-mode-indent-style`: `bsd` when the `{` of an `if` stands on its own line
     under the `if`. Leave it out for the default `gnu`, which indents such a `{` one
     step further; for `{` on the `if` line any style indents the same.
   - `emacs-cpp-indent-namespace-body`: `nil` when namespace contents are not
     indented (clang-format's `NamespaceIndentation: None`).
   - `emacs-cpp-indent-case-labels`: `t` when `case` labels are one step in from
     their `switch` (clang-format's `IndentCaseLabels: true`).

   Arguments after a `(` that ends a line go one step in, later ones align with the
   first, constructor initializers and `requires` clauses one step in, as
   clang-format does them.

   A `{` on its own line after `namespace` or `class` stays at the keyword's column
   in every style. Both this and the style line work only through this
   configuration (D-062): Emacs 31.1 itself indents such a `{`, and ignores a style
   set in `.dir-locals.el`; reports for both are drafted for upstream (T-036, T-037).
5. Files already open keep their old settings: reopen them with `C-x C-v RET` (save
   them first). To check, `TAB` on a few lines should leave them where they are, and
   `C-c l f` with a region should change nothing in it (the mode line shows `**`
   when the buffer changed; `C-/` undoes). Emacs's rules cover less than
   clang-format: on RMO, Emacs and clang-format still differ on 62 lines (`<<`
   chains, macros, a few template and alias continuations; T-040). Format
   the lines you edit (`C-c l f` on a region) rather than whole files: hand-aligned
   code and boost `add_options()` chains do not survive a whole-file format.

## 9. Building
```
 C-c l P          C-c p c o          C-c p c c          M-g n / M-g p
 pick preset ---> configure    ---> build        ---> next / previous error
 (debug, ...)     cmake --preset     cmake --build      jumps to the source line
```
`C-c p c t` runs the tests (`ctest`). The command is shown before it runs, to be
edited. All of these work from any file of the project.

One target: `C-c p c b` asks for a target of the active preset by name, its type
beside it (executable, static library, ...), the last one built first, and builds only
that one (`cmake --build build/debug --target NAME`), the project's changed files saved
first. The names come from CMake's file API, so the preset must have been configured
with `C-c p c o` once; before that it is refused with that fix. `C-c p c c` and the
tool bar's Build button still build every target.

One test at a time: `C-c p c n` asks for a test by name and runs only that one;
`C-c p c f` runs the tests whose program is built from the current file (CMake's list
of each target's sources); `C-c p c F` runs again the tests that failed in ctest's last
run that had failures (a passing run keeps that list; with no failure recorded it is
refused, as ctest would run every test). Before the first build ctest knows no test's
program, so `C-c p c f` asks you to build first; a file no test program is built from
(most headers) is refused with the reason.

## 10. Debugging
```
 C-x C-a b         C-x C-a d gdb-preset RET   C-x C-a n s o c     C-x C-a q
 breakpoint  --->  pick target: builds it --> step over / into  -> end
 (or click the     then stops at the          / out / continue
 left fringe)      breakpoint                 C-x C-a w watch
                                              C-x C-a i stack, locals
```
After the first step key (`C-x C-a n`), plain `n` `s` `o` `c` keep going. Program
arguments: `gdb-preset :args ["--levels" "5"]` at the `C-x C-a d` prompt; the prompt
starts with your last input. Fixed arguments for a project go in its
`.dir-locals.el` as `(emacs-cpp-debug-args . ("--levels" "5"))` under `c++-ts-mode`;
each machine then picks its debugger (D-216). `lldb-preset` does the same with lldb:
on macOS, where there is no gdb, use it in place of `gdb-preset`. On Arch lldb fetches system
libraries' debug info from the internet at launch; a slow or unreachable server makes
the first launch slower (up to about 40 s), not fail.
`emacs-cpp-debug-lldb-debuginfod-timeout` (5 s per request) sets how long it waits
(D-198).

The debuggers find a breakpoint's file by its path as the build wrote it. A project
opened through a symbolic link to where it was built (or under `/private/tmp` on the
Mac, which CMake writes as `/tmp`) is spelled two ways: the session then sends the
breakpoints under the build's spelling and says so in one line, `breakpoints under
... go to the debugger as ...` (D-266). One spelling is mapped: the one of the buffer
you start the session from.

`C-x C-a C-t` debugs one test: pick it by name, and the `C-x C-a d` prompt opens with
its program, arguments and working directory as ctest runs it; `RET` starts it. A test
that sets environment variables (CMake's `ENVIRONMENT`) is refused: the debugger would
not pass them on.

Memory and machine code, while the program is stopped (dape's own views; T-271):
- `C-x C-a m` asks for an address (a number at point is the default) and shows the
  memory from there as a hex dump, `*dape-memory*`. Its address column shows only the
  address's low 32 bits. `C-x C-s` there writes the changed bytes into the program.
- In the info buffers (`C-x C-a i`): `m` on a variable in the Scope or Watch buffer
  shows the memory it lives in; `m` / `M` on a frame in the Stack buffer show that
  frame's memory / its machine code.
- `C-x C-a M` disassembles around an address, by default the current instruction:
  `*dape-disassemble*`, an arrow at the next instruction, source lines and symbols
  between the instructions. There `C-x C-a n` steps one instruction.

Tried with lldb on the Mac (2026-12-08, `RESEARCH_cpp_checks.md` 1): `C-x C-a M`, the
instruction step, `m` in the Scope buffer. Read from dape's code, not tried: writing
with `C-x C-s`, the Stack buffer's keys. With gdb on Arch all of it is UNVERIFIED: gdb's
adapter answers disassembly; reading memory is not confirmed.

Python files work the same way with ty on both machines (navigation, rename, `C-c l`
keys); `C-x C-a d debugpy RET` debugs the current file.

ty leaves the return type of a function without an annotation unknown, so `M-.` and
the diagnostics know less about what it returns than pyright does. A project can turn
ty's return type inference on in its `.dir-locals.el`:

```elisp
((nil . ((emacs-cpp-ty-return-type-inference . t))))
```

Then `M-x eglot-reconnect` (or open the project anew). It is off by default because
on a large project without annotations it slows ty down a lot (SymPy: the first
`M-?` 22 s instead of 2 s, 8 GB of memory instead of 1).

## 11. Git
| Key | Does |
|---|---|
| `C-x g` | status: `s` stage, `u` unstage, `P` push, `F` pull, `l l` log |
| `c c` | in the status buffer: commit; write the message, `C-c C-c` to finish |
| `C-c M-g` | this file: blame, log, diff |
| `?` | in a magit buffer: all its keys |

## 12. Help
| Key | Does |
|---|---|
| `C-h k` then a key | what that key does |
| `C-h f` / `C-h v` | describe a command / setting |
| `C-h m` | the current mode and all its keys |
| `C-h B` | search all key bindings |
| `C-h i` | manuals (Emacs, magit, embark, ...) |
| prefix then `C-h` | list the keys after that prefix |

## 13. Settings that stay
`M-x customize-variable` (or `M-x customize-themes` for the colours), change, then
"Save for future sessions". Saved settings win over the configuration's defaults.

## 14. Python, cell by cell
A script can be split into cells, each run on its own in a shell that keeps its state
(D-072): a line starting with `# %%` begins a cell; text after it is the cell's title.
The same marks work in VS Code, Spyder and jupytext.
```
# %% load the data
import numpy as np
data = np.loadtxt("data/convergence.dat")

# %% plot it
import matplotlib.pyplot as plt
plt.plot(data[:, 0], data[:, 1])
plt.show()
```
| Key | Does |
|---|---|
| `C-c C-c` | run the cell the cursor is in |
| `M-n` / `M-p` | go to the next / previous cell |
| `C-c % s` | run the cell, then go to the next one |
| `C-c % b` | run the whole file |
| `C-c C-z` | go to the shell |

The first `C-c C-c` starts the Python shell (`M-x run-python`). Variables from one cell are there
in the next, until the shell is ended (`C-d` in it, or `C-x k`). The shell is the same
program as in a terminal, so plots appear as they would there.

R and LaTeX are not configured (D-145): `.R` and `.tex` files open in Emacs's own
modes, without a language server.

## 15. Markdown to PDF
`C-c C-c x` in a Markdown file saves it and has pandoc turn it into a PDF through LaTeX
(D-184): `notes.md` becomes `notes.pdf` beside it, shown in another window. Math
between `$ ... $` and `$$ ... $$` is set by LaTeX. Pressing it again rewrites the PDF
and refreshes the window. It takes a few seconds; the message line says when it is
done. On an error the window `*emacs-cpp-markdown-pdf*` shows pandoc's and LaTeX's
output. The engine is xelatex (Unicode text, system fonts); another one, for example
for one project in its `.dir-locals.el`:
```
((markdown-mode . ((emacs-cpp-markdown-pdf-engine . "lualatex"))))
```
Formulas written as code with Unicode Greek letters and math symbols are set in
DejaVu Sans Mono, which has them (D-185; `emacs-cpp-markdown-pdf-monofont`); plain
text and tables in DejaVu Serif, for the same reason (D-205;
`emacs-cpp-markdown-pdf-mainfont`: nil for LaTeX's default look, or another font's
name).
A character no font has is left out of the PDF; the export then shows a warning
naming each one.
Needs pandoc and LaTeX: on Arch `sudo pacman -S pandoc-cli texlive-xetex`, on the Mac
`sudo port install pandoc` and MacTeX.
Every PDF, exported or opened by hand, opens in pdf-tools (D-199): the pages fit the
window's width, also after the window is resized; `+` and `-` zoom; scrolling runs on
from page to page; `C-s` searches, `f` follows a link by its letter, a click follows it
too, and dragging selects text. Its server is built once with `make epdfinfo` (on the
Mac first `sudo port install poppler autoconf automake pkgconfig`), and again after a
poppler library change: until then no PDF opens, and the message line names this command
over the file's raw text. The margin is 3 cm on all sides: `emacs-cpp-markdown-pdf-margin` (a TeX length
such as `"2.5cm"`, nil for pandoc's default), also per project in `.dir-locals.el`. Math drawn inside the Markdown buffer is not
configured (T-136, deferred).
