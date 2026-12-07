# TODO_human - the owner's queue

The LLM's work lives in `TASKS.md`; this file is the owner's. It holds only what the LLM
cannot do: runs on the Arch machine and on RMO, root and system actions, downloads and
accounts, reports sent to other projects, and decisions waiting on the owner. The LLM adds
items as numbered steps and prints them in chat the moment it adds them; the owner deletes
an item once it is done. Results go to the journal or DESIGN, never back into this file;
`git log` is the history.

Item shape: id `H-n` | date added | what it unblocks (`T-nnn`, `O-n`, `Sn`) | one line of
what and why | numbered steps, each with its command inline (a line to type or paste alone
on its own line, nothing after its closing backtick; key names inline), only what the
owner's hands must do, literal values only, never a secret, an item to listen to or watch
giving each candidate its own file and its own play command | what to report back, only for
what the LLM cannot read itself. An approval another session asks the owner for itself (a
bench service's plan) is not an item.

## Run now
- **H-54** (2026-12-08, D-267, T-233) The upstream report of patch 0044's bug: clangd's
  background index skips the in-memory update of a file indexed clean after a run with
  errors (stock's condition is inverted). Sending it publishes text under your account;
  the session does not send. Its reproducer has not been run against a stock clangd.
  1. Open `packaging/clangd-index-nav/upstream/T-233.md` and read it; change what you
     want.
  2. In a browser open https://github.com/llvm/llvm-project/issues/new, paste the
     **Title** line as the title and everything below **Body:** as the body, add the
     label `clangd` if offered, and submit.
  Report back: the issue's URL, or that you decided not to send it.

- **H-53** (2026-12-08, D-248, D-240; T-155, T-233, T-234, T-245 - T-250, T-236) The Mac's
  patched clangd 23.1.7-2 (patches 0044 - 0052, journal 0186) into
  `/opt/clangd-index-nav` in place of 23.1.7-1. The copy is an install (sudo, your
  password), named in the plan agreed 2026-12-07.
  1. On the Mac, in a terminal, run:
     `cd ~/source/repos/emacs-cpp && make clangd-install`
     Then `Enter`.
  2. It names the build and `/opt/clangd-index-nav` (both `clangd version 23.1.7`; the
     release number is not in the version) and asks `Go on? [y/N]`; type:
     `y`
     Then `Enter`. sudo asks for your password; the last line reads `clangd-install:
     /opt/clangd-index-nav holds clangd version 23.1.7`.
  3. On the Mac, in a terminal, run (a log text only 23.1.7-2 has):
     `strings /opt/clangd-index-nav/bin/clangd | grep -c 'whose shards were'`
     Then `Enter`. Expected: `1` (23.1.7-1 gives `0`).
  4. Quit Emacs and start it again, open any C++ source of a project, then in a terminal
     run:
     `ps -axo command | grep '[c]langd-index-nav/bin/clangd'`
     Then `Enter`. Expected: lines starting `/opt/clangd-index-nav/bin/clangd`.
  Report back: step 2's last line and step 3's number.

- **H-52** (2026-12-07, O-135, O-93, S29) Arch: which link forms the reverter misses
  there, and how many index shards are flagged with errors. Stub projects in temporary
  directories and a read of the index files, nothing of yours is changed; about 5
  minutes. After the push of these commits.
  1. On Arch:
     `cd ~/source/repos/emacs-cpp && git pull --ff-only`
     Then `Enter`.
  2. On Arch (about 2 minutes; needs `make packages` to have run):
     `cd ~/source/repos/emacs-cpp && sh spikes/s29-reverter-names/probe.sh`
     Then `Enter`. It ends with `== run directory: ...`.
  3. On Arch:
     `find ~/source/repos ~/CLionProjects -maxdepth 5 -type d -path '*/.cache/clangd/index' -exec python3 -I ~/source/repos/emacs-cpp/spikes/s23-index-freshness/reproduce/flagged.py {} +`
     Then `Enter`. One line per index, then up to 10 flagged files each.
  Report back: step 2's lines starting with `S29 base` and `S29 r1cr2` and the `S29
  bench` lines; step 3's output.

- **H-51** (2026-12-07, T-230, O-134, T-232) gdb and lldb on Arch: does a breakpoint
  stop when Emacs opens a project through a link to the directory it was built in?
  Stub projects in temporary directories, nothing of yours is touched; about 5 minutes.
  After H-45's steps 4 and 5 (`lib/` at the new pins and `make packages`, which applies
  the dape patch one test needs).
  1. On Arch:
     `cd ~/source/repos/emacs-cpp && git pull --ff-only && sh spikes/s2-dape-gdb/t230.sh`
     Then `Enter`. It ends with `== Summary (<directory>)` and a line per case.
  2. On Arch (the fix, D-266, with gdb):
     `cd ~/source/repos/emacs-cpp && make test </dev/null 2>&1 | grep -E '^Ran |FAILED'`
     Then `Enter`. It prints nothing for about two minutes, then the `Ran ...` line.
  Report back: step 1's summary lines (up to 14); step 2's output.

- **H-45** (2026-12-05, unblocks T-174, D-225) Every package at its branch's tip
  on Arch: upgrade the system (ty 1.2.0, agreed 2026-12-05), rebuild the packages, run
  the tests, time startup (the Mac: 222 tests, 0 unexpected, 2 skipped; startup median
  0.548 s, 0.635 s before). The session pushed on 2026-12-05.
  1. On Arch, run:
     `cd ~/source/repos/emacs-cpp && git pull --ff-only`
     Then `Enter`.
  2. On Arch, in the same terminal, run (a full system upgrade; pacman lists the
     packages and asks `Proceed with installation? [Y/n]`, answer `Y`, then `Enter`;
     sudo asks for your password):
     `sudo pacman -Syu`
     Then `Enter`.
  3. On Arch, in the same terminal, run:
     `ty --version`
     Then `Enter`.
  4. On Arch, in the same terminal, run (it throws away the patched files inside `lib/`,
     which step 5 writes again; nothing of yours lives there):
     `git submodule update --init --force`
     Then `Enter`.
  5. On Arch, in the same terminal, run:
     `make packages </dev/null`
     Then `Enter`.
  6. On Arch, in the same terminal, run:
     `make test </dev/null`
     Then `Enter`.
  7. On Arch, in the same terminal, with nothing else running, run:
     `sh scripts/measure-startup.sh 10`
     Then `Enter`.
  Report back: step 3's line (expected `ty 1.2.0`), step 5's last line, step 6's
  `Ran ...` line and any FAILED names, step 7's `median` line.

- **H-43** (2026-12-03, unblocks T-166, T-167, S25, D-221) Input lag on Arch (the
  binding machine, D-057) with D-221 in (32 MB collection threshold, hover's packages
  loaded ahead), and one graphical run with the window focused on each machine. Each
  run types 1062 keys into a copy of RMO-drafts under the temporary directory; your
  tree is only read.
  1. On the Mac: `cd ~/source/repos/emacs-cpp && git push`
  2. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only && make test </dev/null`
  3. On Arch: `ls ~/source/repos/RMO-drafts/build/linux-debug/compile_commands.json`
     (if missing: `cd ~/source/repos/RMO-drafts && cmake --preset linux-debug`)
  4. On Arch, nothing else running (about 15 minutes, the first run indexes the copy):
     `cd ~/source/repos/emacs-cpp && S25_PRESET=linux-debug sh
     spikes/s25-input-lag/repeat.sh arch tty-idle 3 > /tmp/s25-arch-tty.txt 2>&1
     </dev/null`
  5. On Arch: `cd ~/source/repos/emacs-cpp && sh scripts/measure-startup.sh 10`
  6. On Arch, from a terminal; an Emacs window opens twice, about 3 minutes each: click
     into it once when it appears, then keep the hands off until it closes:
     `cd ~/source/repos/emacs-cpp && S25_PRESET=linux-debug sh
     spikes/s25-input-lag/run.sh gui-off gui-idle > /tmp/s25-arch-gui.txt 2>&1
     </dev/null`
  7. On the Mac, the same with the window clicked once: `cd ~/source/repos/emacs-cpp &&
     sh spikes/s25-input-lag/run.sh gui-off gui-idle > /tmp/s25-mac-gui.txt 2>&1
     </dev/null`
  Report back: step 2's `Ran ...` line and any FAILED names; the three files (steps 4,
  6, 7); step 5's `median` line; on Arch also `git -C ~/source/repos/RMO-drafts log -1
  --format=%h`.

- **H-40** (2026-11-22, unblocks T-152, T-153, T-154, D-212 - D-214) The patched clangd
  pkgrel 2 (patches 0014 - 0019) on Arch. The Mac is done (installed 2026-11-22, the
  owner's hand check passed, journal 0142).
  1. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only && make clangd
     MAKEPKG_FLAGS=-si </dev/null` (compiles LLVM; pacman asks for the password).
  2. On Arch: `cd ~/source/repos/emacs-cpp && make test </dev/null`
  Report back: step 2's `Ran ...` line and any FAILED names.

- **H-42** (2026-11-23, unblocks T-162, T-203, T-212 - T-214, T-216, T-217; T-161, T-164,
  D-217 - D-219, D-230, D-234 - D-236, D-238, D-248; T-220; T-236) The clangd 23.1.7-2
  on Arch (LLVM 23.1.7, patches 0020 - 0052; 23.1.7-2 since 2026-12-08, journal 0186, in
  place of 23.1.7-1; 23.1.7-1 since 2026-12-07, journal 0180, in place
  of pkgrel 11; pkgrel 6
  since 2026-12-05, journal 0159, its install agreed 2026-12-05; pkgrels 7 and 8 since
  2026-12-05, journals 0161 and 0162, pkgrel 9 since 2026-12-06, journal 0163, pkgrels 10
  and 11 since 2026-12-06, journals 0167 and 0168, their install named to the owner the
  same day),
  and its first `M-.` after a restart: T-162 is done when that is under 1 s on Arch
  (D-218). Pushed: pkgrel 9 (2026-12-06, with e9eea99); 23.1.7-1 on 2026-12-07.
  1. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only` (once with H-45's
     step 1)
  2. On Arch (installs the package; compiles LLVM, about an hour; asks for your sudo
     password; first removes 23.1.5's tree, build directory, tarball and packages, T-220):
     `cd ~/source/repos/emacs-cpp && make clangd MAKEPKG_FLAGS=-si`
  3. On Arch: `pacman -Q clangd-index-nav` (expected: `clangd-index-nav 23.1.7-2`)
  4. On Arch: `cd ~/source/repos/emacs-cpp && make leftovers-check` (expected:
     `leftovers-check: none`; a line naming an old archive in `packaging/fswatch-no-loss`
     is the check doing its job, report it)
  5. On Arch: `cd ~/source/repos/emacs-cpp/spikes/s23-index-freshness/firstnav && sh
     run3.sh /opt/clangd-index-nav/bin/clangd "$(ls
     ~/CLionProjects/build-step-1*/compile_commands.json | head -n 1)"` (a deal.II
     project's database; if that `ls` finds none, name any `compile_commands.json` of a
     project including deal.II instead)
  6. On Arch, in a fresh Emacs: open `~/source/repos/RMO-drafts/include/rmo/ropt/metric.h`
     as the first file, wait until `waiting` and then `parsing` have left the mode line
     (about 10 - 20 s), put point on `inner` in `virtual double inner(` and press `M-?`.
     Expected: the references in `fas.h`, `metric.h`, `solver.h` and the tests (about
     ten), not the declaration alone.
  Report back: step 2's `== Other LLVM versions` lines (what it removed); step 3's line;
  step 4's line; step 5's three `session 2` lines (and any `needs the AST`, `need the
  AST` or `indexed with another compile command` lines above them); step 6's count of
  references.

- **H-41** (2026-11-22, D-216) Your two projects give only their debug arguments now
  (the session changed and committed both `.dir-locals.el`: step-1 4de9447,
  RMO-drafts abc87df on `port/refactor`).
  1. On the Mac, in `~/CLionProjects/step-1`, with `src/main.cc` shown: `C-x C-a d`,
     RET. Does lldb start with `--levels 5` (the program's output says so)?
  Report back: step 1's result.

- **H-39** (2026-11-20, unblocks T-150, T-151, D-210, D-211) The icon tool bar on Arch.
  Done 2026-11-22 (owner): push, icons and tooltips, light and dark themes, the
  debugger's buttons on the Mac (journal 0143, 0144).
  1. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only && make test </dev/null`
  2. On Arch: `cd ~/source/repos/emacs-cpp && sh scripts/measure-startup.sh 10`
  3. On Arch: `cd ~/source/repos/emacs-cpp && git checkout -q 47956f6 && sh
     scripts/measure-startup.sh 10; git checkout -q main` (the commit before the bar).
  4. On Arch: quit Emacs and start it again; look at the icons (the git one is new: three
     circles, Lucide's `git-graph`), then click a line number in a `.cc` file of
     `~/CLionProjects/step-1`, `C-x C-a d`, RET (gdb-preset), and try pause, the steps,
     continue at the breakpoint, stop. Does the window jump when the bar appears?
  Report back: step 4, what you saw, and whether the dark title area on the Mac is
  wanted; step 1's `Ran ...` line and any FAILED names; the `median` lines of steps 2
  and 3.

- **H-38** (2026-11-18, unblocks T-149, D-207) The self-contained clangd on Arch: build,
  install, tests. The build compiles LLVM and clang (14 min on the Mac).
  1. On the Mac: `cd ~/source/repos/emacs-cpp && git push` (the session does not push).
  2. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only`
  3. On Arch: `sudo pacman -R clangd-index-nav` (agreed 2026-11-18; the installed
     package's `/opt/clangd-index-nav/lib/clang` is a link to `/usr/lib/clang`, the new
     one's a directory; pacman is expected to refuse the upgrade over it, UNVERIFIED).
     Until step 4 ends, eglot refuses a configured `emacs-cpp-clangd-program`.
  4. On Arch: `cd ~/source/repos/emacs-cpp && time make clangd MAKEPKG_FLAGS=-siC`
     (`-C` drops the 23.1.4 build tree; `-s` installs missing make-dependencies, `-i`
     the package: answer its prompts).
  5. On Arch: `/opt/clangd-index-nav/bin/clangd --version; ldd
     /opt/clangd-index-nav/bin/clangd | grep -cE 'libLLVM|libclang'; cd
     ~/source/repos/emacs-cpp && make test </dev/null`
  6. On Arch: quit Emacs and start it again; open a C++ file of a project.
  Report back: step 4's `real` time and any error; step 5's version line, the count
  (expected 0), `make test`'s `Ran ...` line and any FAILED test names; in step 6
  whether eglot started (mode line) and any `*Warnings*` text.

- **H-33** (2026-11-08, unblocks D-192's upstream report) Report pdf-tools' roll-mode
  revert defect.
  1. In a browser, signed in to GitHub, open https://github.com/vedang/pdf-tools/issues/new
  2. On Arch: `cat ~/source/repos/emacs-cpp/spikes/s22-pdf-tools/upstream-issue.md`;
     paste the line under `Title:` as the title and the text under `Body:` as the
     body; submit.
  Report back: the issue's URL.

- **H-31** (2026-11-07, unblocks T-135, D-184 - D-186) Markdown to PDF on Arch: the
  install (agreed 2026-11-07), the tests, one export by hand.
  1. On the Mac: `cd ~/source/repos/emacs-cpp && git push` (the session does not push).
  2. On Arch: `sudo pacman -S pandoc-cli texlive-xetex`
  3. On Arch: `cd ~/source/repos/emacs-cpp && git pull --ff-only && kpsewhich
     DejaVuSansMono.ttf && make test </dev/null`
  4. On Arch: quit Emacs, start it again, open
     `~/source/repos/RMO-drafts/md/exact_coarse_model.md`, press `C-c C-c x`.
  Report back: what `kpsewhich` printed (or nothing); `make test`'s `Ran ...` line and
  any FAILED test names; whether step 4's PDF shows the Greek letters, sharply, and
  any `*Warnings*` text.

- **H-14** (2026-10-21, unblocks T-118) Hand check: deal.II's own sources from RMO.
  The index is built (`indexes/dealii.dex`, deal.II 9.8.0).
  1. In Emacs on Arch, open `~/source/repos/RMO-gross-pitaevskii/.dir-locals.el` and
     add the line `(emacs-cpp-project-libraries . (dealii))` after
     `(c-ts-indent-offset . 4)`; save.
  2. In Emacs: `M-x eglot-shutdown-all RET`, then `C-x C-f
     ~/source/repos/RMO-gross-pitaevskii/src/main.cc RET`.
  3. After a few seconds: `C-c l s n_active_cells RET`.
  Report back: the file it lands in (expected
  `.../emacs-cpp/indexes/dealii-9.8.0/source/grid/tria.cc`) and any `*Warnings*`.

- **H-15** (2026-10-21, unblocks T-067, D-138) The mouse's side buttons on the Mac
  (`make test` and S18 there were run by the session, 0098).
  1. On the Mac: quit Emacs and start it again (graphical), so it loads this commit.
  2. In Emacs: open a C++ file, `M-.` on a name, then press the mouse's back button,
     then its forward button.
  3. On Arch: `cd ~/source/repos/emacs-cpp && git push` (the session does not push).
  4. On the Mac: `cd ~/source/repos/emacs-cpp && git pull --ff-only && sh
     packaging/fswatch-no-loss/check.sh ~/opt/fswatch-no-loss/bin/fswatch </dev/null`
     (its check 5 changed on Arch, 2026-10-21; the binary stays as built).
  Report back: whether step 2 went back and forward (if not, `C-h k` and the button:
  the event name shown); the last line of step 4.

## Parked
- **H-7** (2026-10-20, unblocks T-032, T-036, T-037, T-039) Four reports to the Emacs bug
  tracker, drafted 2026-10-09 / 10, outward so yours to send.
  1. In Emacs, for each of `docs/upstream/eglot-watch-cap-partial-watches.md`,
     `docs/upstream/c-ts-mode-namespace-class-braces.md`,
     `docs/upstream/c-ts-mode-local-indent-style.md`,
     `docs/upstream/c-ts-mode-member-after-blank-line.md`: `M-x report-emacs-bug`, the
     file's title as the subject, its text as the body, the `.el` reproduction it names
     attached; send.
  Report back: the four bug numbers.
- **H-24** (2026-11-04, O-80, D-165) Send the report on `process-attributes` CPU times
  to the Emacs bug tracker (outward, so yours); the draft is
  `docs/upstream/process-attributes-cpu-time-apple-silicon.md`.
  1. In Emacs on the Mac: `M-x report-emacs-bug`, subject `31.1; process-attributes:
     utime, stime and time about 42 times too small on Apple silicon (Mach ticks read as
     nanoseconds)`, the draft's text below its `---` line as the body; attach
     `docs/upstream/process_attributes_cpu_repro.el`; send.
  Report back: the bug number.
- **H-8** (2026-10-20, 0084 review:B-3 to review:B-5, deferred; T-114) The upstream
  reports and patches in the review's order: treemacs and clang-change-namespace first,
  then consult, projectile, yasnippet-snippets, consult-eglot's ordering half; clangd 0009,
  0010, then 0005 - 0008 squashed, then 0001 - 0004 as an RFC; fswatch 0002 and 0004.
  Steps written when the owner moves this item back.

## Decide
