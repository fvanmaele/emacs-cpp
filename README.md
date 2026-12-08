# emacs-cpp

An Emacs 31 configuration that gives one owner a CLion-like C++ environment on an Arch
Linux workstation and a macOS machine (D-050): navigation, refactoring and diagnostics
through eglot and clangd, builds from CMake presets, debugging through dape and gdb,
git through magit, and jump-to-anything through vertico and consult (one prompt on
`M-o`, D-074). Python rides along (D-045).

It is not an Emacs distribution, not a Windows configuration and not a CLion keymap
emulation (DESIGN 2). This file never claims more than `DESIGN.md` backs; the feature
list with its gaps against CLion is DESIGN 1; how it is put together, `ARCHITECTURE.md`.
Everyday use is `docs/MANUAL.md`, every key is in `docs/CHEATSHEET.md`. One habit to
know first: in a file prompt `RET` takes the selected candidate, and a new file's name
can select an existing file it matches (`rect.h` selects `rectangle.h`); `M-RET` takes
the name as typed (D-275).

## Install on Arch Linux

### 1. System packages
```sh
sudo pacman -S --needed emacs git make texinfo \
    cmake ninja gcc clang gdb lldb \
    tree-sitter-python ty python-debugpy \
    fd ripgrep
```
- **Emacs 31** with native compilation and tree-sitter (the Arch `emacs` package).
- **tree-sitter-cpp** must also be installed as a pacman package. On the owner machine
  it is built locally (DESIGN 3). Startup stops if the C++ or Python grammar is
  missing (D-008, D-045).
- **cmake** ships `cmake-mode.el` in `/usr/share/emacs/site-lisp`, which the config
  loads (D-013). **clang** provides clangd, clang-tidy and clang-format.
- **texinfo** provides `makeinfo` and `install-info`; `make packages` fails without
  them (D-039).

### 2. Clone and build the packages
All packages are git submodules pinned in `lib/` (D-006). Nothing is downloaded when
Emacs starts (D-014).
```sh
git clone --recurse-submodules <repository URL> \
    ~/source/repos/emacs-cpp
cd ~/source/repos/emacs-cpp
make packages    # byte-compile lib/, write lib/load-path.el, lib/autoloads.el, lib/info/
make epdfinfo    # pdf-tools' server: no PDF opens without it (D-199); needs poppler
make test        # optional: the ERT suite, in a temporary HOME (REAL_HOME=1: yours)
make test-gui    # optional: the tests that draw pages; a window opens, do not touch it
```
Language servers' file watches go through a patched fswatch (D-109, D-127), which
startup requires; it installs to `/opt/fswatch-no-loss`, next to any stock fswatch:
```sh
(cd packaging/fswatch-no-loss && makepkg -si)
```
yasnippet and yasnippet-snippets come from the ELPA repositories, which hold every
ELPA package. To fetch only their branches, clone without `--recurse-submodules`,
then in the clone:
```sh
git submodule update --init --single-branch
```
Bare `make` only lists the targets.

### 3. Link the config into ~/.emacs.d
The repository is loaded through two symlinks (D-003). An existing `~/.emacs` (or
`~/.emacs.el`, `~/.emacs.elc`, `~/.emacs.d/init.elc`) shadows `~/.emacs.d/init.el`, so
move it aside first; if one is left, startup warns and names it (D-260).
```sh
mv ~/.emacs ~/.emacs.retired                       # only if it exists
mkdir -p ~/.emacs.d
ln -s ~/source/repos/emacs-cpp/init.el       ~/.emacs.d/init.el
ln -s ~/source/repos/emacs-cpp/early-init.el ~/.emacs.d/early-init.el
```
Start Emacs. A missing package, grammar or generated file stops startup with an error
that names the fix (DESIGN 4). To see every missing piece at once, startup's and the
ones met only on use (the debugger, the PDF tools, the patched clangd), with the fix of
each, before or after `make packages` (it changes nothing; exit 1 on any failure):
```sh
make doctor
```

### 4. Optional: the patched clangd and clang-change-namespace
`packaging/clangd-index-nav` builds clangd with local patches, at the LLVM release its
PKGBUILD pins (D-207). It answers
go-to-definition and find-usages from its index before a file is parsed, and gives a
header the flags of a source file that includes it (D-026 .. D-028, D-046, D-047). It
keeps a project's references when the project is reached through a symbolic link (on
macOS every project under `/tmp`; D-114), and finds symbols as CLion does: abbreviated
qualifiers (`geom::vert` for `GeometryInfo::vertices_per_cell`) and names containing
the query mid-word (`ector` for `TangentVector`), in `M-o` and `C-c l s` (D-113;
options `emacs-cpp-symbol-loose-scope`, `emacs-cpp-symbol-middle-match`). Matches
whose query runs from a word start come first; then the mid-word ones and those
scattered over several words, the ones covering most of the name first, so `ector`
lists `Vector` before `AlignedVectorCopyConstruct` (D-119, patch 0013); template
arguments are not searched, so Kokkos's `EBOBaseImpl<..., CtorNotOnDevice>` is no
match (D-213, patch 0019). The two prompts differ: `M-o` keeps the project's symbols
and asks clangd for up to 10000; `C-c l s` (and `M-o` `< l`) lists every symbol,
deal.II's and Kokkos's too, clangd's best 100 (up to
`emacs-cpp-symbol-loose-scope-limit` with a qualifier, D-213), grouped by kind
(`RESEARCH_go_to_anything.md` 18, 19). It installs to
`/opt/clangd-index-nav`, next to the system clangd. The build is self-contained
(D-207): LLVM and clang are compiled from the pinned release and linked in, the builtin
headers are its own, and the package depends on nothing of pacman's LLVM, so an LLVM
upgrade needs no rebuild. It compiles LLVM, so it takes a while:
```sh
cd ~/source/repos/emacs-cpp
make clangd MAKEPKG_FLAGS=-si     # bare `make clangd` only builds the package
```
To move to another LLVM release, set `pkgver`, `pkgrel=1` and the tarball's sha256 in
the PKGBUILD (`updpkgsums` writes it), then `make clangd MAKEPKG_FLAGS=-si` and `make
clangd` on the Mac: once the new sources check, both remove the old release's tree,
build directory and tarball, on Arch its packages too (`others.sh`, T-220).
Then set `emacs-cpp-clangd-program` to `/opt/clangd-index-nav/bin/clangd` with
`M-x customize-variable`. Nil, the default, uses the system clangd. A configured
program that is missing or lacks the patched flags refuses to start, it never falls
back silently.

`make test` checks the patched clangd too (`init-cpp-patched-clangd-navigates`;
skipped when it is not installed). It looks in `/opt/clangd-index-nav/bin/clangd`
on both machines (on the Mac after `make clangd-install`, D-240);
`EMACS_CPP_PATCHED_CLANGD` names another build, such as the Mac's build before it is
copied:
```sh
EMACS_CPP_PATCHED_CLANGD=$PWD/packaging/clangd-index-nav/src/install/bin/clangd make test
```

Optional: to let `M-.` and `M-?` reach into deal.II's own sources (not only its
installed headers), build its offline index once per deal.II version, then name it in
the project (D-130, D-133). A project that names no library is not affected. The build
needs the patched package (pkgrel 10 or later, which also installs `clangd-indexer`), a
git checkout of deal.II with its release tags in `~/source/repos/dealii`
(`DEALII_SOURCES` names another), about 3 minutes and 10 GB of memory; it writes into
`indexes/` here (about 300 MB, ignored by git). On macOS set `DEALII_INCLUDE` to the
directory holding `deal.II/base/config.h`:
```sh
make library-index LIBRARY=dealii
```
and in the project's `.dir-locals.el`:
```elisp
((nil . ((emacs-cpp-project-libraries . (dealii)))))
```
clangd then gets `--index-file`. A library name the config does not know, a missing
index or a file that is no index refuse to start clangd; an index built for another
deal.II version than the installed one, or one that answers no symbol within 10 s of
clangd starting, is a warning (D-131). Right after opening a file, the first `M-.`
can still give the declaration while clangd loads the index (about a second).

`C-c l N` renames a namespace with clang-change-namespace, whose LLVM 23 release
crashes on two or more sources (D-094, T-273). `packaging/clang-change-namespace/build.sh`
builds it with the two fixes against the installed LLVM 23 (pacman's `llvm` and `clang`,
or MacPorts' `clang-23`) into `~/opt/clang-change-namespace`, in under a minute
(D-097):
```sh
packaging/clang-change-namespace/build.sh   # --help lists the options
```

`C-c l M` moves classes with clang-move, whose LLVM 23 release empties the old header
when every class in it moves, so the files that include it stop compiling (D-274).
`packaging/clang-move/build.sh` builds it with the fix the same way into
`~/opt/clang-move` (D-280), from the sources in the tarball the clangd build keeps, or
downloaded when it is not there:
```sh
packaging/clang-move/build.sh   # --help lists the options
```

`C-c l R` has an agent review the uncommitted changes and shows its findings as
Flymake diagnostics (D-224, MANUAL 8). It needs Claude Code's `claude` program on
PATH, logged in to an account; the config never calls it on its own, and each review
is a paid model call. Without it, everything else works and `C-c l R` says what is
missing.

### 5. What a C++ project needs
- **A git root and a `CMakePresets.json`.** eglot starts only for C++ files of such a
  project (D-005, D-019). The first non-hidden configure preset is active until
  `C-c l P` picks another (D-017).
- **A `binaryDir` per preset** with `CMAKE_EXPORT_COMPILE_COMMANDS=ON`. clangd reads
  `compile_commands.json` from there (D-016).
- **`set(CMAKE_CXX_EXTENSIONS OFF)`** in the project, so every compile command carries
  `-std=`. Without it eglot refuses to start (D-011, D-018).
- **A configure with `C-c p c o`** before `gdb-preset` or `lldb-preset` can list the
  programs, or `C-c p c b` the targets to build one: it asks CMake's file API for its
  target list first (D-056, D-272). Any generator works.

Configure once with `C-c p c o` (or `cmake --preset <name>`, which serves clangd but
not the debug presets or `C-c p c b`), then open a source file.

#### Writing a CMakePresets.json
Presets file version 6 needs CMake 3.25 or newer (Arch and MacPorts ship newer).

1. **Create `CMakePresets.json` in the project root** (the directory with `.git`),
   one configure preset per build. This one gives a `debug` and a `release` build
   in `build/debug` and `build/release`:
   ```json
   {
     "version": 6,
     "configurePresets": [
       {
         "name": "debug",
         "generator": "Ninja",
         "binaryDir": "${sourceDir}/build/${presetName}",
         "cacheVariables": {
           "CMAKE_BUILD_TYPE": "Debug",
           "CMAKE_EXPORT_COMPILE_COMMANDS": "ON",
           "CMAKE_CXX_EXTENSIONS": "OFF"
         }
       },
       {
         "name": "release",
         "inherits": "debug",
         "cacheVariables": { "CMAKE_BUILD_TYPE": "Release" }
       }
     ]
   }
   ```
   `CMAKE_EXPORT_COMPILE_COMMANDS` writes the database clangd reads, and
   `CMAKE_CXX_EXTENSIONS` OFF puts `-std=` into it; the second may instead be set in
   `CMakeLists.txt`, as long as nothing sets it ON. Ninja is not required.
2. **Put paths of one machine into `CMakeUserPresets.json`** next to it, and keep
   that file out of git. A preset there can inherit from one in `CMakePresets.json`,
   for example where deal.II is installed:
   ```json
   {
     "version": 6,
     "configurePresets": [
       {
         "name": "debug-dealii",
         "inherits": "debug",
         "cacheVariables": {
           "deal.II_DIR": "/path/to/lib/cmake/deal.II"
         }
       }
     ]
   }
   ```
   With `deal.II.app` on the owner's Mac the path is
   `/Applications/deal.II.app/Contents/Resources/Libraries/lib/cmake/deal.II`.
   Presets for one platform can also stay in `CMakePresets.json` with a `condition`,
   e.g. `{"type": "equals", "lhs": "${hostSystemName}", "rhs": "Darwin"}`; a preset
   whose condition is false is not offered.
3. **Ignore the build output:** add `build/` and `CMakeUserPresets.json` to
   `.gitignore`.
4. **Check the presets:** `cmake --list-presets` lists them.
5. **Choose and configure in Emacs.** The active preset is the first non-hidden one
   in `CMakePresets.json` (`debug` here), even though `cmake --list-presets` shows
   user presets first. `C-c l P` picks another, for example `debug-dealii`, and
   remembers it for the project. `C-c p c o` configures the active preset.
6. **Verify the database:** every entry must carry `-std=`, or eglot refuses to start
   and names the fix.
   ```sh
   grep -c -- '-std=' build/debug/compile_commands.json
   ```
   Then open a source file; eglot starts clangd with that build directory.

Not supported, and refused with an error rather than guessed: the presets file's
`include` field, `$vendor{}` macros, and the `matches` / `notMatches` condition types.

### Updating
Package upgrades are commits that move a submodule (D-006). After a pull:
```sh
git submodule update --init --single-branch
make packages
```
`make packages` also applies the fixes in `patches/` that upstream has not taken yet
(D-069), so a patched submodule shows "modified content" in `git status`. If
`git submodule update` refuses because of local changes in one, run
`git -C lib/<name> checkout -- .` first; `make packages` puts the patches back, or
stops with git's message when a patch no longer fits the new pin.

## Install on macOS (MacPorts)
macOS is supported since 2026-10-09 (D-050), with system tools from MacPorts only
(D-053). These steps were run on the owner's Mac (Apple silicon, Emacs 31.1).

### 1. Ports
```sh
sudo port install emacs-app +nativecomp +treesitter
sudo port install cmake ninja clang-23 tree-sitter-cpp tree-sitter-python \
    texinfo ripgrep fd py314-debugpy
sudo port select --set clang mp-clang-23   # /opt/local/bin/clangd -> clangd 23
xcode-select --install                     # git, make and the compiler
```
Emacs finds both tree-sitter grammars without configuration. `cmake-mode.el` comes
from the cmake port in `/opt/local/share/emacs/site-lisp`.

### 2. Clone, build, link
As steps 2 and 3 for Arch above. The MacPorts Emacs lives in
`/Applications/MacPorts/Emacs.app`; pass its binary when it is not on `PATH` as
`emacs`:
```sh
make packages EMACS=/Applications/MacPorts/Emacs.app/Contents/MacOS/Emacs
```
ty, the Python server, has no MacPorts port; the repository carries a local one
(D-180), which MacPorts reads from a root-owned copy (D-181). The target shows the
Portfile, asks, then copies it, adds the copy to MacPorts' `sources.conf` once and
installs ty (sudo asks for the password); after a change to `packaging/macports`
run it again:
```sh
make macos-ports
```
An Emacs started from the Dock does not read the shell profile; the config puts
`/opt/local/bin`, `/opt/local/sbin` and `/usr/local/bin` on its `PATH` (D-089).

### Differences from Arch
- **The patched fswatch comes from a script** (D-109), not from the PKGBUILD; it
  installs to `~/opt/fswatch-no-loss`, where the config looks for it (D-127):
  ```sh
  sh packaging/fswatch-no-loss/build-macos.sh
  ```
  On both platforms eglot's watches cover only project files, through fswatch
  whatever the tree's size; changes to installed Python packages reach the Python
  server when it restarts (D-121).
- **ty from a local port** (D-180, D-182): it starts with MacPorts' Python
  framework first on its PATH, so it finds MacPorts' packages, and it gets the user
  site-packages (`pip install --user`) where the project uses that interpreter (no
  `.venv`, no `python` of its own for ty). A project turns the latter off in its
  `.dir-locals.el`: `((nil . ((emacs-cpp-ty-user-site-packages . nil))))`.
- **lldb instead of gdb.** Apple silicon has no gdb; debug with `C-x C-a d lldb-preset
  RET` (D-051). It starts `lldb-dap` from the PATH, which the lldb-23 port provides
  once selected; no codesigning was needed on the owner's Mac.
  ```sh
  sudo port install lldb-23 && sudo port select --set lldb mp-lldb-23
  ```
  Without `port select`, set the program instead: `M-x customize-variable RET
  emacs-cpp-debug-lldb-dap-program`, value `/opt/local/bin/lldb-dap-mp-23`, "Save for
  future sessions" (it goes to `custom.el`). Any path or name works, on Arch too.
- **The patched clangd comes from a script** (D-052), not from makepkg. It
  downloads the LLVM sources of the release the PKGBUILD pins (the same on both
  machines, D-207), applies the same patches and installs to
  `packaging/clangd-index-nav/src/install` (about 15 minutes). `make clangd-install`
  shows what it copies, asks, then copies that build to `/opt/clangd-index-nav` with
  `sudo`, as on Arch; root owns it there (D-240). Then set `emacs-cpp-clangd-program`
  to `/opt/clangd-index-nav/bin/clangd`. Nil uses the MacPorts clangd.
  ```sh
  make clangd            # runs packaging/clangd-index-nav/build-macos.sh (--help: options)
  make clangd-install    # asks, then sudo
  ```

Homebrew is not supported (D-053).

## Repository layout

### The Emacs configuration
`init.el` requires the modules in the order of this table, then loads `custom.el`.
Load order is the contract: a module may only use modules loaded before it (DESIGN 5).

| Path | Role |
|---|---|
| `early-init.el` | before the first frame: startup GC threshold, no package.el |
| `init.el` | loads the generated files, sets up use-package, requires the modules |
| `lisp/defaults-gnu-linux.el`, `lisp/defaults-darwin.el` | defaults by platform (D-055) |
| `lisp/emacs-cpp-checks.el` | every check of the machine, called by the modules and `make doctor` (D-260) |
| `lisp/init-ui.el` | theme, which-key, Info manuals of the packages |
| `lisp/init-completion.el` | vertico, orderless, consult, embark, corfu, ...; yasnippet |
| `lisp/init-project.el` | projectile, treemacs (`C-c t`) |
| `lisp/init-lsp.el` | eglot for every language, the `C-c l` map (D-091) |
| `lisp/emacs-cpp-review.el` | `C-c l R`: an agent's review as Flymake diagnostics (D-224) |
| `lisp/init-go-to-anything.el` | `M-o`: buffers, files, symbols in one prompt (D-099) |
| `lisp/init-cpp.el` | `c++-ts-mode`, clangd, breadcrumb, its `C-c l` keys |
| `lisp/emacs-cpp-presets.el` | presets: active preset, clangd command, build commands, one target (D-272) |
| `lisp/emacs-cpp-ctest.el` | ctest's tests one at a time: by name, the file's, the failed; debug one (D-261) |
| `lisp/init-cmake.el` | `cmake-mode` from the system cmake package |
| `lisp/init-debug.el` | dape, `gdb-preset`, `lldb-preset`, breakpoints in the fringe |
| `lisp/init-python.el` | `python-ts-mode`, ty (both; the Mac's package paths, D-182), debugpy |
| `lisp/init-cells.el` | `# %%` cells in Python scripts (code-cells) |
| `lisp/init-git.el` | magit, treemacs-magit, diff-hl |
| `lisp/init-writing.el` | markdown-mode (PDF through pandoc and LaTeX, D-184), pdf-tools (every PDF, D-199), org-journal |
| `lisp/init-toolbar.el` | the icon tool bar: sidebar, `M-o`, text search, git, build, debugger (D-210) |
| `icons/lucide/` | the tool bar's icons, Lucide 1.69.0, with their ISC `LICENSE` (D-210) |
| `lib/<package>/` | the 33 pinned package submodules (DESIGN 12) |
| `patches/<package>/` | fixes not yet upstream, applied by `make packages` (D-069) |
| `lib/load-path.el`, `lib/autoloads.el` | generated by `make packages`, git-ignored |
| `lib/info/` | package manuals, generated by `make packages`, git-ignored |

Outside the repository, in `~/.emacs.d/`: `custom.el` (Customize writes here, D-003,
D-040), `emacs-cpp-presets.eld` (the active preset per project, D-017), and Emacs's own
history and caches.

### Build, tests, packaging
| Path | Role |
|---|---|
| `Makefile`, `standard.mk` | `make packages`, `test`, `doctor`, `docs-check`; bare `make` prints help |
| `scripts/build-packages.el` | builds `lib/` from the `.gitmodules` entries |
| `scripts/doctor.el` | `make doctor`: every check of `lisp/emacs-cpp-checks.el` at once (D-260) |
| `scripts/check-standard.sh` | docs consistency (`make docs-check`) |
| `scripts/measure-startup.sh` | startup time measurement (DESIGN 11) |
| `scripts/walkthrough-copy.sh` | a walkthrough's copy: own HOME, a small CMake project (DESIGN Walkthroughs, D-271) |
| `test/*-test.el` | ERT tests, one file per module |
| `packaging/clangd-index-nav/` | patched clangd: patches, PKGBUILD, `build-macos.sh` |
| `packaging/fswatch-no-loss/` | patched fswatch (D-109): PKGBUILD, `build-macos.sh` |
| `packaging/clang-change-namespace/` | its two crash fixes and `build.sh`, for `C-c l N` |
| `spikes/` | throwaway prototypes with PASS / FAIL verdicts, listed in their README |

### Documents
| Path | Role |
|---|---|
| `docs/MANUAL.md` | user manual: the screen, how the parts fit, everyday tasks |
| `docs/CHEATSHEET.md` | every key the configuration binds |
| `docs/journal/` | one teaching entry per change or spike result, from `TEMPLATE.md` |
| `docs/upstream/` | bug reports prepared for upstream projects |
| `DESIGN.md` | what this is and why: decisions ledger (D-nnn), open questions |
| `TASKS.md` | work derived from DESIGN rulings |
| `JOURNAL.md` | index of `docs/journal/` |
| `POSTMORTEM.md` | lessons from the git history |
| `RESEARCH_*.md` | findings behind a decision; verdicts live in DESIGN |
| `CLAUDE.md` | working rules for LLM sessions in this repository |
| `LICENSE` | MIT for own work; patch files and `icons/lucide/` keep their licenses (D-122, D-210) |
