# RESEARCH - Four C++ checks: memory views, include-cleaner, header switch, sanitizers

Question (owner, 2026-12-08, on the session's list of new work): "check 3 premise. Check
if 4 is noisy on deal.ii, check 5 in more detail, check 6 emacs built-in error
patterns". Rows T-255 - T-258. Findings only; verdicts go to DESIGN when the owner
rules. All runs on the Mac (macOS 27.2), 2026-12-08; probes and logs in the session's
scratchpad, never in the owner's projects (read only).

## 1. dape's memory and disassembly views (T-255)
Premise checked: DESIGN's feature map says "memory view parity (R)", and the plan read
`dape-memory` and `dape-disassemble` as having no key.
- lldb-dap 23.1.6 (`/opt/local/bin/lldb-dap`) answers `initialize` with
  `supportsReadMemoryRequest`, `supportsWriteMemoryRequest`,
  `supportsDisassembleRequest`, `supportsInstructionBreakpoints`,
  `supportsSteppingGranularity` and `supportsDataBreakpoints` all true;
  `supportsMemoryReferences` absent (a probe sending `initialize`).
- Keys exist: dape's own map binds `m` to `dape-memory` and `M` to `dape-disassemble`
  (`lib/dape/dape.el` 6118, 6119), and the config binds that map on `C-x C-a`
  (`lisp/init-debug.el` 359), so `C-x C-a m` and `C-x C-a M` work. In the Stack buffer
  `m` and `M` (or `D`) act on the frame at point (4464); in Scope and Watch `m` shows the
  variable's memory (4738). The premise was wrong.
- Live, W-3's copy, `shapes-demo` stopped at `main.cc:27`:
  - `C-x C-a M RET` (default: the frame's address `0x100001024`) shows 102
    instructions with the arrow at the program counter, symbol and source-line notes.
  - `C-x C-a n` in that buffer steps one instruction (`0x100001028`, arrow one line on).
  - `m` on `scale` in the Scope buffer shows memory at `0x16FDFE858`:
    `0000 0000 0000 0040`, which is 2.0 as a little-endian double.
  - The dump's address column shows the low 32 bits (`6fdfe858`).
  - Writing memory (`C-x C-s` in the dump) was not tried.
- Docs: README, MANUAL and CHEATSHEET name neither view.
- gdb (Arch): `gdb/python/lib/gdb/dap/disassemble.py` registers `disassemble` (the
  gdb-cvs commit of 2023-01, "Initial implementation of Debugger Adapter Protocol").
  `readMemory` is UNVERIFIED: a client's pull request lists GDB among the adapters that
  have it. A client reports that GDB answers a negative `instructionOffset` (the lines
  before the program counter) with instructions after the address (UNVERIFIED on Arch).
  The source tree was not reachable (sourceware's bot check; GitHub's mirror path 404).

## 2. clangd's include-cleaner on deal.II code (T-256)
- The owner's clangd user config (`~/Library/Preferences/clangd/config.yaml`, written by
  Qt Creator, which says it overwrites the file) sets `UnusedIncludes: Strict`, also
  clangd 23's default (`Config.h` 116); `MissingIncludes` defaults to `None` (117).
- `AnalyzeAngledIncludes` defaults to false: `<...>` includes are not checked for use,
  except the standard library's. In RMO-drafts 303 `#include` lines of the sources and
  headers, 65 of them `<deal.II/...>` and only 4 quoted; the project's own headers are
  included as `<rmo/...>`.
- `clangd --check` prints warnings only with `--check-warnings` (`tool/Check.cpp` 107 -
  120); the include-cleaner findings are warnings.
- Run: `/opt/clangd-index-nav/bin/clangd --check=F --check-warnings` over RMO-drafts'
  5 mains and 34 headers (database `build/mac-debug`) and step-1's 4 mains, in three
  configs: A the owner's config as is; B `MissingIncludes: Strict` added; C B plus
  `AnalyzeAngledIncludes: true` (B and C in a HOME of their own).

| files | A unused | B missing | C unused | C missing |
|---|---|---|---|---|
| 9 sources (exact commands, no parse errors) | 0 | 568 (16 - 164 per file) | 6 | 568 |
| 34 headers (`--check` infers a command) | 31 | 6 | 31 | 6 |

- Sources, C's 6 unused: `<rmo/lac.h>` (main_coarse.cc, both projects),
  `<rmo/fe/space.h>` (main_matrix.cc, both), `<rmo/gpe/metric.h>` and
  `<boost/describe.hpp>` (RMO's main_positive.cc). Each source compiled with
  `-fsyntax-only` and its own command after the line was deleted in a scratch copy: all 6
  compile (0 errors). None is noise.
- Sources, B's 568 missing: 86 distinct names; by namespace rmo 265, std 160, boost 68
  (`boost::program_options::*` mostly), dealii 64 (`dealii::Vector` 13,
  `dealii::MGLevelObject` 9, ...), global 10 (deal.II's `Assert`, `AssertThrow`, boost's
  `BOOST_DESCRIBE_ENUM`), fmt 1. No `internal` or `detail` deal.II name. The code relies
  on headers that include others; each would be a squiggle.
- Headers: the numbers are artifacts of `--check`. It gave each header a command
  inferred from another file (`observer_table.h`'s from `fmt/src/os.cc`, without the
  project's `include/`), so most headers parse with errors (19 - 21 each, `rmo/...` not
  found) and uses go unseen: `observer_table.h` uses `std::map` and `std::string`, yet
  `<map>` and `<string>` were flagged. In the editor a header gets its includer's command
  (D-230, D-238); what it shows there is UNVERIFIED.

## 3. Header / source switch (T-257)
- Today: `C-c l o` is `projectile-find-other-file` (`lisp/init-cpp.el` 190, D-004):
  files of the project with the same name and an associated extension, in any folder
  (`lib/projectile/projectile.el` 5443 - 5545); several are offered as a choice; `C-u`
  matches any file whose name contains the stem.
- clangd (`HeaderSourceSwitch.cpp`, `ClangdServer.cpp` 1222 - 1240): first the same stem
  with the other kind's extensions in the same folder; else a vote over the index: for a
  header, the files holding the definitions of its symbols; for a source, the files
  holding their declarations; the file with most votes wins, the original file excluded.
- eglot has no `textDocument/switchSourceHeader` (clangd's extension): neither Emacs's
  `eglot.el` nor the vendored packages mention it.
- Measured with an LSP probe, background index off, the sources opened first (their
  symbols in clangd's dynamic index):
  - shapes (W-3's copy; `include/shapes/` and `src/`, `rectangle.h` implemented in
    `rect_impl.cc`): `rectangle.h` <-> `rect_impl.cc`, `circle.h` <-> `circle.cc`,
    `total.h` -> `total.cc`, each 0 - 18 ms. `shape.h` and `main.cc` answered
    themselves: the copy sits under `/tmp` and clangd's URIs say `/private/tmp`, so the
    "original file excluded" test fails (the F2 kind of journal 0189). projectile finds
    `rectangle.h`'s source: no (another stem).
  - RMO-drafts (a header-only library, 5 mains): 29 of 34 headers answer nothing; 5
    answer a wrong file (`metric.h` -> `manifold.h`, `util.h` -> `gpe.h`, `option.h` and
    `solver.h` -> boost's `describe/detail/members.hpp`, `residual.h` -> deal.II's
    `exception_macros.h`); 4 of 5 mains answer `main_matrix.cc`, after 132 - 802 ms.
    projectile finds nothing for any of them (no same-stem pair).
  - deal.II's tree (`~/source/repos/dealii`, no compile database for the library): of
    666 headers in `include/deal.II/`, 333 have one same-stem `.cc` in `source/`, 25 have
    several, 308 none. projectile reaches the 358; clangd's first step cannot (other
    folder) and its index step needs a database (UNVERIFIED).

## 4. Emacs's error patterns and sanitizer output (T-258)
- `compile.el` (Emacs 31's) has no sanitizer pattern; the config adds none
  (`compilation-error-regexp-alist` appears in no `lisp/` file; pdf-tools' is its own).
- A stub with a signed overflow and a heap overflow, its two reports put through
  `compilation-mode` (`emacs -Q --batch`, a script listing the lines with a message):
  - UBSan (MacPorts clang 21.1.8, `-fsanitize=undefined`):
    `stub.cc:6:34: runtime error: signed integer overflow: ...` is an error at
    `stub.cc:6` (the `gnu` pattern); `next-error` stops there. The `SUMMARY:` line's
    location is not matched.
  - ASan (Apple clang 21.0.0, `-fsanitize=address`): 0 lines matched. The frames
    (`#0 0x000102c20920 in overflow_heap(int) stub.cc:10`) and `allocated by` frames
    match no pattern; `next-error` finds nothing. On the Mac the frames carry the file's
    base name only, also when compiled with an absolute path.
  - MacPorts clang 21.1.8's ASan: a binary built with `-fsanitize=address,undefined`
    spun at 100 % CPU for 2.5 minutes before printing anything; one with
    `-fsanitize=address` alone was stopped by a 20 s alarm. Apple clang's ASan works.
    Cause not looked for (UNVERIFIED: the runtime's start on macOS 27.2).
- Arch (llvm-symbolizer, full paths in frames) UNVERIFIED.
