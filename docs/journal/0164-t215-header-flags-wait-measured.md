# 0164 - T-215: clangd's wait for a header's includer, measured on RMO (O-107)

- **Date:** 2026-12-06
- **Commits:** the commit naming T-215 (docs only; no code shipped)
- **Tier:** 1 (a measured result)
- **Decisions:** O-107 to the owner, ruled (a) the same day (D-237, T-216)
- **Done when:** (the session's; the owner asked "measure header-flags wait") on the Mac
  with pkgrel 9, `metric.h` opened first in RMO's indexed copy: from clangd's log the
  time to the includer known or the guess, whether the 5 s passed, the guessed parse's
  time and diagnostics, the time to the parse with the includer's command; the same with
  the wait at 0 s and at 60 s (scratch builds of the test build, three rounds
  interleaved); options with their case against put to the owner as an O-n. **Status:**
  met.
- **Disk:** the session's scratch directory 80932 -> 274576 KB (`du -sk`): three clangd
  variants (190680 KB) and the sessions' logs; nothing in the repository.

> Plain English for a reader who does not read C++ fluently: what clangd does when a
> header is the first file opened, how long each step takes on the Mac, and why waiting
> longer makes it slower there.

## What + why
A header has no entry in the compile database. Patches 0006 and 0018 let clangd take the
command of a source file that includes it, found in the stored index; while the index
does not know the includer yet (its shards are still loading at startup), clangd waits
up to a fixed 5 s (`includerOf`), then parses with a command guessed from another file.
Patch 0023 (T-203) parses the header again once the includer is known. T-214 removed the
same kind of fixed number from navigation (D-236); the owner asked to measure this one.

## Concepts explained
- **Guessed command**: for a file the database does not list, clangd borrows the
  command of a listed file with a similar path; for `metric.h` that is fmt's `os.cc`,
  whose include paths miss RMO's headers, so the parse is quick and wrong (21 errors).
- **Shard load**: at startup clangd reads one stored file per indexed file (4247 on
  RMO's copy), one after another, before it knows any includer.

## Key files walked
- `ClangdServer.cpp`, `IncluderFromIndexCDB::getCompileCommand`: the 5 s
  (`Index->includerOf(File, std::chrono::seconds(5))`), on the header's ASTWorker thread.
- `index/Background.cpp`, `BackgroundIndex::includerOf`: the compile database's wait and
  the wait for the loads, both bounded only by the deadline.
- Probes in the session's scratch directory: a batch Emacs with the shipped config that
  opens `metric.h` first and keeps clangd's verbose log; a parser of that log; `sample`
  of clangd's threads; a reader of the shard files.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the probe's batch Emacs, started from the session's shell, sees the same
  file-open speed as the owner's own Emacs. **Would break if:** the slow opens on an
  idle machine depend on how the process was started. UNVERIFIED.
- **Cause, found the same day:** G DATA's on-access scan (D-160). With it paused by the
  owner (10 minutes, 2026-12-06 12:40), the shard files read in 0.08 - 0.50 s (below).
  Why it is about 4 times slower again on an idle machine than beside busy loops: not
  known.
- **Not measured:** Arch (no on-access scanner; its load time on RMO unknown), a project
  other than RMO (step-1 is the same codebase).

## How to verify
All on the Mac, RMO's copy indexed by pkgrel 9 (0163), load average 2 - 11.
- pkgrel 9 as installed, three sessions: the 5 s passed in all three; the guess (fmt's
  `os.cc`) parsed in 0.46 - 0.53 s and published 21 diagnostics at 5.5 - 5.6 s; the
  includer known at 6.8 - 7.8 s, patch 0023's reparse with `staging/test/operator.cc`'s
  command, its preamble 11.1 - 14.3 s; 0 diagnostics at 19.0 - 21.3 s.
- The shard load (enqueue to "serving version 1") took 6.9 - 7.8 s in these sessions
  and 2.5 - 4.0 s in source-first sessions between them. `sample` of clangd 2 s in: the
  loader thread in the kernel's `open()` of shard files in both (1061 of 1124 and 928 of
  986 samples), the header's ASTWorker in `includerOf`'s wait; the wait does not block
  the loader.
- Scratch builds of the test build (Release, as installed) with the wait at 5, 0 and 60
  s, three interleaved rounds, the installed clangd's resource directory:

  | wait | shard load | first diagnostics | includer known | 0 diagnostics |
  |---|---|---|---|---|
  | 0 s | 4.3 - 4.9 s | 21 at 0.34 - 0.48 s | 4.3 - 4.9 s | 17.7 - 21.8 s |
  | 5 s | 6.6 - 7.4 s | 21 at 5.5 - 5.8 s | 6.7 - 7.4 s | 20.2 - 22.0 s |
  | 60 s | 11.4 - 14.2 s | 0 at 25.6 - 29.9 s | 11.3 - 14.1 s | 25.6 - 29.9 s |

- The longer clangd waits idle, the slower its load: the 60 s variant beside two busy
  loops loaded in 3.4 s and reached 0 diagnostics at 11.8 - 12.1 s (preamble 8.5 - 8.7
  s against 13.3 - 17.0 s). Reading all 4247 shard files from Python: 8.5 and 9.1 s
  alone, 2.2 s beside two busy loops. A CPU-only loop: 1.9 s alone, 2.0 - 2.3 s beside
  them. File opens, not computation, are slow on an idle Mac.
- With G DATA's on-access scan paused (owner, 12:40 - 12:43): the 4247 shard files read
  in 0.50 s alone, 0.08 s beside two busy loops, 0.09 s alone again. Header-first
  sessions, one per variant: the shard load 0.72 - 0.77 s, the preamble 1.9 - 2.1 s, 0
  diagnostics at 2.66 - 2.80 s in all three; the 5 s and 60 s variants knew the includer
  at 0.65 - 0.68 s (no guess); the 0 s variant showed the guess's 21 diagnostics from
  0.11 to 0.77 s. S28's V1 and C1 with pkgrel 9: from the index 0.93 and 0.43 s after the
  query, 0.08 - 0.09 s after the shards loaded (with the scan on: 3.6 - 5.7 s and about
  1 s).
- Options: O-107 (DESIGN ledger), ruled (a) (D-237).
- Which folders G DATA skips (the same day, 12:59, load 4 - 5): the real-time profile
  `/etc/gdata/SOA.profile` (written 12:50) excludes `/Applications/MacPorts`,
  `/Library/Developer/CommandLineTools`, `~/CLionProjects`, `~/opt/clangd-index-nav`,
  `~/source/repos` and G DATA's defaults; not the session's scratch directory under
  `/private/tmp`, where RMO's copy above sat. Reading every shard file, three rounds
  interleaved: `~/source/repos/RMO-drafts/build/mac-debug/.cache/clangd/index` (3265
  files) in 1.99, 0.48 and 0.46 s; the scratch copy's (4247) in 10.89, 2.89 and 4.95 s.
  An excluded folder covers the folders below it (three levels down here), so new
  projects and build directories under `~/source/repos` need no exception of their own.
  The numbers above with the scan on are the scratch copy's; the owner's own trees see
  those with the scan paused (O-108). Not measured: headers under
  `/Applications/deal.II.app`, which is not excluded, in a deal.II source's parse.
