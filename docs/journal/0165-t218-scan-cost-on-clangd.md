# 0165 - T-218: what G DATA's on-access scan costs the patched clangd (O-109, O-110)

- **Date:** 2026-12-06
- **Commits:** the commit naming T-218 (docs only; no code shipped)
- **Tier:** 1 (a measured result)
- **Decisions:** D-239 (O-109 (b)); O-110 to the owner
- **Done when:** (the session's, D-239's method) with pkgrel 9,
  `~/opt/clangd-index-nav` (excluded) against a copy in the session's scratch directory
  (scanned), ten rounds interleaved, the copy fresh before round 1 (reported apart): from
  a small LSP driver, clangd's start to its `initialize` reply and a one-file source's
  first diagnostics (it includes standard headers, so the parse opens the compiler's own
  headers); median and slowest per variant; the numbers to the owner, who drops the
  exclusion or not; disk measured. **Status:** met, with ten more rounds on the same copy.
- **Disk:** the session's scratch directory 274728 -> 410080 KB (`du -sk`): the copy of
  `~/opt/clangd-index-nav` (135344 KB) and the one-file project; nothing in the
  repository.

> Plain English for a reader who does not read C++ fluently: whether clangd gets slower
> when G DATA scans the folder it is installed in, and by how much.

## What + why
G DATA's real-time profile excludes `~/opt/clangd-index-nav`, a folder the owner's user
can write. The owner asked whether a MacPorts port would let that exclusion go (O-109)
and ruled to measure first (D-239). Under the folder the scan sees only clangd's
programs, when they start, and the compiler's own headers (`lib/clang/23/include`, 253
files), which every parse of the file's includes opens; shards and project headers sit
under `~/source/repos` (excluded, 0164). The measurement compares the installed clangd
with a byte-for-byte copy in a scanned folder, so G DATA's settings never change.

## Concepts explained
- **Preamble**: clangd parses a file's includes once into a preamble and reuses it while
  only the file's own text changes; it is built again when the file is opened in a new
  clangd or an included header changes. Each build opens the compiler's own headers.
- **Resource directory**: the compiler's own headers (`stddef.h`, `stdarg.h`, the
  vector intrinsics), found next to the clangd program; the copy brings its own, so the
  scanned variant reads scanned headers.

## Key files walked
- Probes in the session's scratch directory: `t218-lsp.py` (starts a clangd with
  `--background-index=false`, times `initialize` and the first `publishDiagnostics` for
  `main.cc`, shuts it down); `t218-scan.sh` (the copy, the one-file project with a
  `compile_commands.json`, rounds 1 - 10, a `clangd --version` before each LSP run);
  `t218-again.sh` (rounds 11 - 20 on the same copy).
- `/etc/gdata/SOA.profile`: the real-time profile's `common.ExcludePaths`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the copy is scanned as `~/opt` would be without its exclusion. **Would
  break if:** G DATA treats the home folder and `/private/tmp` differently beyond the
  exclusion list. UNVERIFIED.
- **Assumed:** a one-file source opens about as many of the compiler's headers as a
  source of RMO. **Would break if:** deal.II's or Boost's headers pull in many more (the
  vector intrinsics); the cost would then be larger. Not measured.
- **Seen:** a `clangd --version` right before an LSP run absorbed the scan of the
  program: the LSP run's start was the same in both variants (25 - 61 ms); the scan's
  cost on the program shows in the `--version` times. G DATA seems to keep a result for
  a few seconds at most (UNVERIFIED).

## How to verify
All on the Mac, 2026-12-06 13:10 - 13:12, load average 3.7 - 6.0, pkgrel 9.
- The copy took 0.37 s; its first start (`clangd --version`) took 1.043 s against 0.074
  s from `~/opt`: the first start after an install pays about 1 s once.
- Later starts (`clangd --version`, rounds 2 - 20): median 0.081 s (slowest 0.095 s)
  scanned, 0.052 s (slowest 0.074 s) excluded: about 30 ms per clangd start.
- First diagnostics of the one-file source (`<cmath>`, `<cstdarg>`, `<cstddef>`,
  `<cstdint>`, `<iostream>`, `<vector>`), 20 rounds: scanned median 1.183 s (0.850 -
  1.605 s), excluded median 0.982 s (0.809 - 1.459 s); per round the scanned one was
  slower in 16 of 20, by a median 0.175 s.
- So dropping the exclusion costs about 0.2 s per preamble build (each file opened in a
  new clangd session, each change of an included header), about 30 ms per clangd start
  and about 1 s at the first start after an install. Against RMO's preamble with the scan
  paused (1.9 - 2.1 s, 0164) that is about a tenth.
- Options: O-110 (DESIGN ledger).
