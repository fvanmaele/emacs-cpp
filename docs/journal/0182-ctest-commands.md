# 0182 - CTest's tests one at a time: by name, the file's, the failed, debug one

- **Date:** 2026-12-07
- **Commits:** f4a752e (DESIGN 8.1), this entry's commit (the code)
- **Tier:** 2
- **Decisions:** D-261 (O-90 (e)); DESIGN 8.1
- **Done when:** (the plan agreed 2026-12-07, T-168) a DESIGN section; commands under
  `C-c p`: run one test picked from `ctest --show-only=json-v1` (`ctest -R '^NAME$'
  --output-on-failure` in a compilation buffer), the current file's tests (its target
  from the file API), `ctest --rerun-failed`, debug one test under dape with its
  command, arguments and working directory; ERT tests with a stub CTest project; RMO
  checked by hand on the Mac; a journal entry.

> Plain English: `C-c p c t` ran the whole test suite, and nothing ran one test or
> debugged one. The projects here register plain programs with CMake's `add_test` (no
> test framework), so the new commands work on what CTest knows: its list of tests,
> each with a program, arguments and a working directory. One test by name, the tests
> built from the file you are in, the tests that failed, and one test under the
> debugger, all from that list.

## What + why
O-90 asked how to run less than the whole suite; the owner ruled (e), CTest-level
commands (D-261), as RMO's tests use no framework. `lisp/emacs-cpp-ctest.el` reads
`ctest --show-only=json-v1` in the active preset's build directory. `C-c p c n` asks
for a test by name and runs `ctest -R '^NAME$'` (every regular-expression character of
the name escaped, so `a.one` never matches `aXone`) in a compilation buffer from the
project root, as `C-c p c t` runs. `C-c p c f` joins two listings: the file API's
targets that list the file among their sources (the codemodel the debug presets
already read, D-056; its reader moved from init-debug into the presets module so both
use it) and the tests whose program is one of those targets' artifacts. `C-c p c F`
runs `ctest --rerun-failed`. `C-x C-a C-t` picks a test and opens dape's own prompt
filled with the machine's preset plus the test's program, arguments and working
directory, by binding `dape-command`, dape's public setting; `RET` starts it, and the
target is built first as for `C-x C-a d` (D-033).

The hand check on a copy of RMO found two faults the stub project did not have, both
fixed here:
- ctest's `--rerun-failed` with no failure recorded runs every test: on RMO all ten.
  ctest 3.31.12 keeps its record of failures in
  `Testing/Temporary/LastTestsFailed.log`, writes it only when a run fails and leaves it
  as it was after a passing run (a probe of eight runs on a two-test project). The
  command now refuses while that file is missing or empty; with it, it reruns the last
  run that had failures, as ctest does.
- `C-x C-a C-t` refused the test: "test_energy is no executable target's program".
  CMake recorded the copy's paths as `/tmp/...` although every command named
  `/private/tmp/...` (macOS links one to the other; a probe with `$PWD` set to the true
  path, unset and set elsewhere recorded `/tmp` each time), so ctest's program and the
  file API's artifact, expanded against Emacs's build directory, differed as strings.
  `emacs-cpp-debug-build-command` now matches the program to its target by true name;
  the same holds for any project under a linked directory.

## Concepts (Emacs Lisp) explained
- **Binding a public setting around a command**: `(let ((dape-command ...))
  (call-interactively #'dape))` gives dape's prompt its initial contents for this call
  only; `(defvar dape-command)` in the file makes the `let` dynamic, as the variable
  belongs to dape.
- **`file-truename`** follows every link in a path, also when the last part does not
  exist yet (a program not built), so two names of one file compare equal.
- **`json-parse-string` with `:null-object nil :false-object nil`** turns ctest's JSON
  into lists whose missing and false values are plain nil.

## Key files walked
- `lisp/emacs-cpp-ctest.el` (NEW) - `emacs-cpp-ctest-tests` (the listing),
  `emacs-cpp-ctest-file-tests` (the join), `emacs-cpp-ctest-check-failed`,
  `emacs-cpp-ctest-debug-command`, the three run commands.
- `lisp/emacs-cpp-presets.el` - `emacs-cpp-presets-targets`, the file API's reply read
  once for the debug presets and the file join.
- `lisp/init-debug.el` - `emacs-cpp-debug-test` on `C-x C-a C-t`;
  `emacs-cpp-debug-build-command` compares true names.
- `lisp/init-project.el` - `C-c p c n`, `c f`, `c F`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** ctest's JSON listing keeps `command` out for a program not built and
  gives every test a `WORKING_DIRECTORY` (ctest 3.31.12, tried). **Would break if:** a
  later ctest changes either; the debug command would then refuse or start in the
  wrong directory, and the stub test's directory checks fail first.
- **Assumed:** a test's program is the first word of its command. **Would break if:** a
  project runs its tests through a launcher (`CROSSCOMPILING_EMULATOR`, a script); the
  file join then finds no test and says so, the debug session debugs the launcher.
- **Risk:** `--rerun-failed` reruns the last run that had failures, also after those
  tests were fixed and passed (ctest's own meaning, said in the manual).
- **DESIGN bet:** D-261.

## How to verify
- `make test`: `test/emacs-cpp-ctest-test.el` configures and builds a stub project with
  the real cmake and ctest (the listing, the exact name filter, the file join and its
  three refusals, the rerun refusal, a program named through a link, the keys and the
  commands' strings).
- By hand, in a configured C++ project: `C-c p c n`, `C-c p c f` in a test's source,
  `C-c p c F` after a failing run, `C-x C-a C-t` with a breakpoint in the test.

## The RMO hand check (the Mac, 2026-12-07)
A probe in the scratch directory cloned RMO-drafts (`--no-hardlinks`) into a fresh
directory per run, linked `CMakePresets.json` to `CMakePresets-darwin.json` as the
owner's tree does (git ignores the link), checked `fmt` out from the owner's checkout
(no network), and drove the functions in `emacs --batch` with the preset `mac-debug`
(deal.II 9.7.1). Five runs: the first two stopped on the missing link and the missing
`fmt`; the third found the two faults above; the fourth and fifth ran with the fixes.
Fifth run, every item as expected:
- before configure: refused, "no build directory ...; configure the preset with
  `C-c p c o`"; configure 1.6 s; ten tests listed, none with a program yet;
- `staging/test/energy.cc` before a build: refused, "not built yet"; `test_energy` built
  in 4.1 s; then `energy.cc` gives `energy`, `include/rmo/lac.h` gives `energy` (the
  target lists the header), `gradient.cc` is refused as not built;
- `ctest --test-dir build/mac-debug -R \^energy\$ --output-on-failure`: 1 of 1 passed,
  3.0 s;
- rerun before any failure: refused; after a run of `energy` and `gradient` (gradient
  not built, so "Not Run"): the rerun ran `gradient` alone (1 test);
- `C-x C-a C-t`, `energy`, with a breakpoint on `std::cerr.setstate`: dape's prompt held
  `(lldb-preset :program ".../build/mac-debug/test_energy" :args [] :cwd
  ".../build/mac-debug")`; the target was built, the session stopped in `main` at line
  87, the breakpoint's line.

The fourth run, with the copy reached as `/private/tmp/...`, ran the same items alike
but the session ran to the end without stopping: the debug info names
`/tmp/.../energy.cc` (CMake's spelling), the breakpoint `/private/tmp/...`. The fifth
run reached the copy as `/tmp/...` and stopped. That fault is not this feature's: any
dape session in a project whose path CMake records through another link meets it; row
T-230. Disk: the five copies 69 - 98 MB each, 396 MB in all, in the scratch directory.
