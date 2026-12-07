# 0181 - `make doctor`: every check of the machine in one file

- **Date:** 2026-12-07
- **Commits:** 67abfa1 (DESIGN 5.1), this entry's commit (the code)
- **Tier:** 2
- **Decisions:** D-260 (a) (O-130); DESIGN 5.1
- **Done when:** (the plan agreed 2026-12-07, T-226) a DESIGN section;
  `lisp/emacs-cpp-checks.el` holds every module check as a named function and the
  modules call them (startup unchanged, `make test` passes); `make doctor` runs them in
  `emacs --batch` before and after `make packages`, with the shadowing init file, the
  two links, the submodules' pins and the patched clangd; each failure printed with its
  fix, exit 1 on any; ERT tests per check (pass and fail); a journal entry.

> Plain English: the configuration used to find a missing program or file only where it
> needed it, so a new machine met them one restart (or one first use) at a time. Every
> such check is now a small function in one file; the modules call them as before, and
> `make doctor` calls all of them at once and lists what is missing with how to fix it.

## What + why
O-130 asked for a setup wizard; the owner ruled a doctor (D-260 (a)) plus the startup
warning for a shadowing init file ((c), T-227, built before). The inventory read from
the modules: 21 checks of the machine in 14 files, at startup, on use or after a package
loads; the doctor adds what nothing checked: the two links into `~/.emacs.d`, and
`emacs-cpp-clangd-program` being the patched build. The submodule pin check already
existed in `make packages` (`build-packages-check-submodules`, D-116); it moved into
the checks file and both call it, so it is written once.

Each check returns nil or its message; `emacs-cpp-check-or-error` (startup) and
`emacs-cpp-check-or-user-error` (on use) turn a message into the module's old error,
word for word: the messages that went through `error` with a quote or an apostrophe
are built with `format-message`, so their curved quotes stay. The doctor
(`scripts/doctor.el`) needs each check's arguments as the configuration would give
them: the platform's defaults file, `exec-path` as init.el sets it, the owner's values
saved in `custom-file` (read as data, never loaded), else the module's own default,
read from its source with `read` without loading the module.

Kept in their modules, as DESIGN 5.1 records: checks of a project's files (presets,
globs, a tool's output) and the guards that a vendored package still has what a module
changes (dape's five configuration checks, diff-hl's `diff-hl-update-once`): each sits
in the code it protects. This reads D-260's "every check the modules make" as every
check of the machine.

On this Mac `make doctor` printed 28 lines, all ok; over an empty HOME with an
`~/.emacs`, exit 1 with the shadow, the two links and the unset clangd named.

## Concepts (Emacs Lisp) explained
- **`format-message`** formats like `format` and turns grave accents and apostrophes
  into curved quotes, as `error` and `user-error` do with their format string; a message
  passed through `%s` is left alone, so the checks build theirs with it.
- **`read` over a file** returns its top-level forms as data, one at a time; `pcase`
  matches a `(defcustom NAME VALUE ...)` form, and only VALUE is evaluated.
- **`require` with a file name** loads that file once and records the feature, so
  early-init.el (through its true name), init.el and `make packages` load the same file.

## Key files walked
- `lisp/emacs-cpp-checks.el` - the checks, `emacs-cpp-checks` (the doctor's list, with
  when each is made and a function giving its arguments), `emacs-cpp-checks-setting`.
- `scripts/doctor.el` - `emacs-cpp-doctor-run`: a line per check, skips a check that
  needs a package before `make packages`, returns the failures' count.
- `init.el`, `early-init.el`, twelve files in `lisp/` and `scripts/build-packages.el` -
  their inline checks replaced by calls.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** a module's default for a setting is a form that evaluates in batch with
  the defaults file loaded (true for the five read today). **Would break if:** a
  default calls a function of a package; the doctor then prints "the check could not
  run" for that check, not a wrong answer.
- **Assumed:** `custom-file` holds `custom-set-variables` and `custom-set-faces` forms
  only, as Customize writes it. **Would break if:** the owner adds code there that sets
  a variable another way; the doctor would not see that value.
- **Risk:** the doctor's gdb check names `gdb`, the command of dape's `gdb`
  configuration, without loading dape. **Would break if:** dape renames the command;
  init-debug's guard fails at dape's load then.
- **DESIGN bet:** D-260.

## How to verify
- `make doctor` (a line per check; exit 0 on a complete machine).
- `make test`: `test/emacs-cpp-checks-test.el` has each check met and missed on stubs,
  the doctor on stub checks, and the doctor in a child Emacs over an empty HOME.
- On Arch (the owner's): `make doctor` lists the gdb check instead of lldb-dap.
