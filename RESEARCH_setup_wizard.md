# RESEARCH - a setup wizard and a doctor (T-026)

Findings only; the verdict goes to DESIGN (O-130). Owner request 2026-10-09: research a
setup wizard like Doom Emacs's `doom doctor` / `doom install` for this config.
Read 2026-12-07 from the sources: doomemacs at 8f3d0d4 (2026-12-03: `bin/doom-doctor`,
`bin/doom-install`), its modules repository at e48c738 (2026-12-03: the `doctor.el` of
`lang/cc`, `lang/python`, `tools/lsp`), Prelude's `utils/installer.sh` (master,
2026-12-07). Searches on DESIGN 1's `Searches:` line.

## 1. What Doom's commands check and do
**`doom doctor`** (`bin/doom-doctor`, 406 lines of Emacs Lisp run by Doom's own script
runner) only reports; it changes nothing on disk and has no options. In order:
- the Emacs version: a third version component (a development build) warns; one known
  bad build (emacs-pgtk 29.4) warns;
- git found and at least 2.23 (an error otherwise);
- another init file that Emacs would load first: `~/_emacs` (read by Emacs only on
  MS-DOS and Windows), `~/.emacs`,
  `~/.emacs.el`, `~/.emacs.d`, `~/.config/emacs` (warnings with the reason);
- Emacs built with native JSON and native compilation (warnings);
- fonts through `fc-list`: Symbola, later the icon font (warnings);
- the user directory not inside Doom's, and not two of them;
- `temporary-file-directory` writable (error), symlinks possible (warning);
- stale `.elc` files: a `.el` newer than its `.elc`, in Doom, the modules and the
  packages (warnings);
- git's global `insteadOf` rules for GitHub (warning);
- Doom itself: initialized, its modules and packages counted; the saved environment
  file out of date against `PATH`; cache files over 1 MB; `rg` (error) and `fd`
  (warning); `$HOME` recognized as a project root; a non-POSIX shell;
- every enabled module: each declared package installed (error per missing one), then
  the module's own `doctor.el`, loaded in a "doctor" context. 82 modules have one. They
  are short lists of `executable-find` checks and flag conflicts: `lang/cc` warns
  without `clang-format`, `lang/python` errors without `python` and warns without
  `pytest`, `black`, `pipenv`; `tools/lsp` warns without `npm` or
  `emacs-lsp-booster`.
The report ends with the counts of warnings and errors, each with a paragraph that
says why it matters and how to fix it.

**`doom install`** (`bin/doom-install`, 116 lines) creates the user directory, copies
three template files into it unless they exist ("Skipping ... (already exists)"), asks
whether to write the environment file, warns when `~/.emacs` exists (it does not move
it), runs `git submodule update -f --init --recursive` and then `doom sync` (packages
fetched and built). It "is idempotent and safe to reuse"; flags turn each part off
(`--config`, `--env`, `--install`); no dry run.

**Prelude's installer** (`utils/installer.sh`, 262 lines of shell) clones Prelude into
`~/.emacs.d`. It moves `~/.emacs` to `~/.emacs.pre-prelude`, refuses a symlinked
`~/.emacs.d`, archives an existing `~/.emacs.d` to `~/.emacs.d.pre-prelude.tar` and
refuses to go on when that archive already exists ("most likely the backup of an install
that didn't finish, and as such the only copy of the old config"). On a failed clone it
extracts the archive back; on success it extracts it with `tar -k` over the new tree,
so files the old config had and Prelude does not come back. It removes `init.elc` and
`early-init.elc`, because Emacs would load them instead of Prelude's `.el` (tried here,
section 2).

**Others, not read from their sources:** Spacemacs's `dotspacemacs/test-dotfile` checks
the dotfile (layers found, values sensible), also at each `SPC f e R`; pp-emacs-config's
`M-x ltl/doctor` lists programs, fonts, language servers and tree-sitter; tecosaur's
Doom config adds a private `doctor.el` (fonts, a systemd service).

## 2. What this config checks today
Startup stops at the first missing piece with an error that names the fix (DESIGN 4,
principle 1). Each check sits in the module that needs the piece (code read 2026-12-07):

| Piece | Where | When |
|---|---|---|
| `lib/load-path.el` (`make packages`) | `init.el` | startup |
| an unknown platform | `init.el` (D-055) | startup |
| tree-sitter C++ grammar | `lisp/init-cpp.el` (D-008) | startup |
| `cmake-mode.el` | `lisp/init-cmake.el` (D-013) | startup |
| tree-sitter Python grammar, the Python server | `lisp/init-python.el` (D-045, D-182) | startup |
| the patched fswatch, its `--queue-limit` | `lisp/init-lsp.el` (D-127) | startup |
| the tool bar's icons | `lisp/init-toolbar.el` (D-210) | startup |
| a Customize-saved `default` face with colours | `lisp/init-ui.el` (D-220) | startup, a warning |
| `fd`, the platform's search program (`rg` on macOS) | `lisp/init-project.el` (D-183, D-081) | startup (`:init`) |
| pandoc, the PDF engine, the opener | `lisp/init-writing.el` (D-184) | first export |
| gdb or `lldb-dap` | `lisp/init-debug.el` (D-051) | first debug session |
| clang-tidy, clang-move, clang-change-namespace | `lisp/emacs-cpp-refactor.el` (D-094, D-097) | first use |
| `claude` | `lisp/emacs-cpp-review.el` (D-224) | first review |
| `epdfinfo` | pdf-tools (D-199) | first PDF |
| clangd (`emacs-cpp-clangd-program`) | eglot | first C++ file |

Not checked anywhere:
- **An init file that shadows the config.** With `~/.emacs` (or `~/.emacs.el`,
  `~/.emacs.elc`; `~/_emacs` only on MS-DOS and Windows, `startup.el`) present, Emacs
  loads it instead of `~/.emacs.d/init.el`; the config never
  runs, so nothing of it can report (README step 3 says to move it aside). An
  `~/.emacs.d/init.elc` does the same, also when older than the `init.el` beside it.
  Tried 2026-12-07 with Emacs 31.1 on the Mac, a fresh `HOME` per run (probes in the
  session's scratch directory): with `~/.emacs` present, `early-init.el` and `~/.emacs`
  loaded, `init.el` not; with an older `init.elc` from another source, the `.elc`
  loaded, not `init.el`. So `early-init.el`, a link to this clone, still runs when
  `~/.emacs` shadows the init file (with `init.elc`, not tried).
- **The two symlinks**: whether `~/.emacs.d/init.el` and `early-init.el` point at this
  clone (D-003). A second clone, or a copy instead of a link, loads silently.
- **Submodules at their pins** (`git submodule status`: `-` not initialized, `+` at
  another commit). `make packages` builds what is there.
- **The patched clangd**: `emacs-cpp-clangd-program` set, executable, and the patched
  build rather than a stock one. Today a stock clangd starts; the first symbol search
  warns that it lacks the CLion-style matches (D-113, `lisp/init-lsp.el`), and the
  index's navigation before a parse is simply absent.
- **Emacs itself**: version 31, native compilation, tree-sitter (the grammar checks
  imply tree-sitter; the others are not checked).
So a new machine meets the startup errors one restart at a time, and the on-use ones
only when each feature is first used.

## 3. What a setup on each platform does
From README's install sections (both followed on the owner's machines):

| Step | Arch | macOS | Kind |
|---|---|---|---|
| system packages | `sudo pacman -S ...` | `sudo port install ...`, `port select` for clang and lldb | system action (sudo) |
| clone with submodules | `git clone --recurse-submodules` | same | network (D-014) |
| packages | `make packages` | same, with `EMACS=` | repository only |
| PDF server | `make epdfinfo` | same | repository only |
| patched fswatch | `makepkg -si` (`/opt`) | `build-macos.sh` (`~/opt`) | system action on Arch |
| ty | pacman | `make macos-ports` (sudo, D-180, D-181) | system action |
| link | `mv ~/.emacs ...`, two `ln -s` | same | the live `~/.emacs.d` |
| patched clangd (optional) | `makepkg -si` | `make clangd`, `make clangd-install` (sudo) | network, system action |
| library index (optional) | `make library-index` | same | repository only |

Principle 5 (DESIGN 4) has the owner run anything that touches the live `~/.emacs.d`;
the system actions (sudo) are the owner's in any case. A wizard can therefore run the
repository-only steps and the link, and print the others with their literal commands.

## 4. A dry-run mode
Two shapes are already in the repository: `build-macos.sh --dry-run` names what it would
remove and does nothing (T-170), and `make clangd-install` shows what it copies, asks,
then acts (D-240). A setup script fits the second, with the first as a flag: every step
printed with its literal paths and commands; `--dry-run` stops there; otherwise one
question before the first change. A doctor needs none: it only reads.

## 5. How a backup is restored
The config replaces two files, not a directory: `~/.emacs.d/init.el` and
`early-init.el` become links; history, `custom.el`, caches and `eln-cache` stay in
`~/.emacs.d` (D-003). So unlike Prelude no archive of `~/.emacs.d` is needed:
- each file in the way (`~/.emacs`, `~/.emacs.el`, `~/.emacs.elc`, `~/.emacs.d/init.el`,
  `init.elc`, `early-init.el`, `early-init.elc`, when not already this clone's links)
  is moved, never copied or deleted, to `<name>.pre-emacs-cpp-<date>-<time>`; an
  existing target stops the script (Prelude's rule: it may be the only copy);
- the script prints, and writes next to the moved files, the restore commands: remove
  the two links (only if they are this clone's links), then `mv` each file back.
Restoring is then the owner's two or three commands, no tool needed.

## 6. Shell or Emacs Lisp
- **The doctor in Emacs Lisp**, run as `emacs --batch -l scripts/doctor.el`: only
  Emacs can say whether a tree-sitter grammar loads (`treesit-language-available-p`),
  what `exec-path` is after the platform's defaults (D-089 puts MacPorts on it), and
  what `custom.el` sets (`emacs-cpp-clangd-program`). It must run before `make
  packages` (its first check is that file), so it loads `lisp/defaults-*.el` and the
  check functions, not `init.el`. The checks are the modules' own: today several are
  inline `unless ... (error ...)` forms at load time, which would become named functions
  the module calls and the doctor calls too (some are already: `emacs-cpp-project-fd-check`,
  `emacs-cpp-search-program-check`), so a check is written once.
- **The setup in shell** (`#!/bin/sh`): it runs before Emacs can load the config (no
  packages yet), moves files and calls `git` and the existing `make` targets, as
  `build-macos.sh` does.

## 7. Open
- Whether the doctor also checks the owner's per-machine state that is not the
  config's (G DATA's exclusions on the Mac, H-48): nothing reads them reliably from a
  script (not tried).
- A third machine or a reinstall is the only user of a setup script; both machines are
  set up today.
