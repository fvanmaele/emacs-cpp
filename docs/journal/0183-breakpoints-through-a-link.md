# 0183 - T-230: breakpoints through a link, measured on the Mac

- **Date:** 2026-12-07
- **Commits:** this entry's commit
- **Tier:** 1 (a measurement; nothing built, O-134 asked)
- **Decisions:** none yet: O-134 (the fix) to the owner
- **Done when:** (T-230) which path forms lldb-dap and gdb match, measured on a stub
  project; the fix proposed as an O-n with options; nothing built before the ruling.
  The Mac's half here; gdb on Arch in H-51.
- **Disk:** the scratch probe directories, 25 stub projects, 7.3 MB (`du -sck`), in the
  session's scratch directory.

> Plain English: a debugger is told "stop at line 4 of this file" by the file's path.
> lldb compares that path, letter for letter, with the path the compiler wrote into
> the program. When Emacs reaches the project through a symbolic link and the build
> did not (or the other way round), the two paths differ although they are the same
> file, and lldb never stops. dape, the debugger front end, can rewrite one path
> prefix into another on the way; so can lldb. Which of these to use is the owner's
> question O-134.

## What + why
T-168's hand check on a copy of RMO under `/private/tmp` ran past its breakpoint
(0182): CMake 3.31 writes `/tmp` for `/private/tmp`, so the debug info named
`/tmp/.../energy.cc` while Emacs's buffer, and dape's `setBreakpoints`, named
`/private/tmp/...`. T-230 measures which spellings lldb-dap matches and whether dape's
or lldb's own path maps make it stop, on a stub project (init-debug-test's toy, the
breakpoint in `main`), configured and built from batch Emacs as `C-c p c o` / `c c`
do, the session started as `C-x C-a d lldb-preset` starts it.

## The measurements (the Mac; lldb-dap 23.1.6, CMake 3.31.12, dape d4c2a11)
| Case | verified | stopped | frame shown in the breakpoint's buffer |
|---|---|---|---|
| A1: opened as `/private/tmp/...` (CMake: `/tmp/...`) | false | no | - |
| A2: opened as `/tmp/...` (control) | true | yes | yes |
| L1: configured through a link, opened by the real path (under `/tmp`) | true | yes | yes |
| L2: configured by the real path, opened through the link | false | no | - |
| A1, dape's `prefix-local` / `prefix-remote` | true | yes | yes |
| L2, dape's prefixes | true | yes | yes |
| A1, lldb's `target.source-map` | true | yes | yes |
| L2, lldb's `target.source-map` | true | yes | yes |

L1 is no mismatch: configured through a link under `/tmp`, CMake 3.31 wrote the real
path, against RESEARCH_platform_differences 2.2's reading (outside `/tmp` not
measured). The same probe moved into `spikes/s2-dape-gdb/t230.sh` reproduced the lldb
lines on the Mac (L1 and L2, plain, prefixes, source map). dape greys an unverified
breakpoint only in its info buffer while a session is live, so today the failure is
silent. Details: RESEARCH_platform_differences 2.9.

## Concepts (Emacs Lisp) explained
- **dape's `prefix-local` / `prefix-remote`**: two strings in a debug configuration;
  every path dape sends to the adapter that starts with the first gets the second in
  its place, and every path coming back the reverse (`dape--file-name-1`).
- **`dape--breakpoint-verified`**: per connection, whether the adapter answered
  `verified: true` for the breakpoint (the probe prints it).

## Key files walked
- `spikes/s2-dape-gdb/t230.sh`, `t230.el` - the probe, a case per Emacs, a summary
  line per case.
- `lib/dape/dape.el` - `dape--file-name-1`, `dape--set-breakpoints` (the `:path` sent).
- `lisp/init-debug.el` - `emacs-cpp-debug--prepare-build`, where option (a) would go.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** gdb resolves the path as lldb does. **Would break if:** gdb matches by
  real path (then only lldb needs a fix; (a) still works for both). H-51 measures it.
- **Assumed:** a project is opened under one spelling. **Would break if:** files of
  one project are visited under two spellings; one prefix pair maps only one.
- **DESIGN bet:** O-134 (open).

## How to verify
- `sh spikes/s2-dape-gdb/t230.sh` on either machine: the summary's lines (the Mac:
  lldb only).
