# 0169 - T-188: a header's wait for its includer holds a parse slot; a stop during it

- **Date:** 2026-12-07
- **Commits:** the commit naming T-188 (journal, DESIGN, TASKS; no code)
- **Tier:** 1 (a measurement)
- **Decisions:** D-238 (its case against measured); O-111 asked
- **Done when:** (the row, review 2026-12-05) the wait's hold on a parse worker and the
  shutdown delay both measured on the Mac and recorded. **Status:** met.
- **Disk:** the session's scratch directory 415976 -> 417216 KB (`du -sk`; the run's
  directory 420 KB with its logs, the rest the copy's shards rewritten by the warm-up);
  no `preamble-*` added to the system's temporary directory (clangd's TMPDIR was the
  run's own, empty at the end).

> Plain English for a reader who does not read C++ fluently: what a header opened first
> costs the sources opened after it, and what happens when clangd is stopped meanwhile.

## What + why
clangd parses at most a fixed number of files at once: a counter (`Barrier`, a
semaphore) with one slot per physical core (11 on this Mac; Arch's count UNVERIFIED).
A file's worker takes a slot for the whole task. Since patch 0027 (D-238) a header
opened before the stored index has loaded waits, inside that task, for the index to name
a source that includes it, with no time limit. The review of 2026-12-05 asked how much
that hold costs and how long a stop takes. D-238 listed the hold as UNVERIFIED; these
are the numbers.

## Concepts (C++) explained
- **A semaphore as a slot counter**: `std::unique_lock<Semaphore> Lock(Barrier,
  std::try_to_lock)` takes a slot if one is free; if not, the file's status says `file is
  queued` and the worker blocks until a slot frees. The compile command is asked inside
  the task, so a header's wait happens while it holds its slot.
- **Shutdown**: the server sets `ShuttingDown` before it joins the workers; the wait
  checks it every 100 ms and returns no includer, so the header's command becomes the
  guess and the worker parses with it before it can be joined.

## Key files walked
- `TUScheduler.cpp` (patched tree), `ASTWorker::run`: the slot taken around `runTask`;
  `ASTWorker::update`'s action: `getCompileCommand` inside it.
- The probe (scratch, not in the repository): `t188-probe.py` over
  `spikes/s23-index-freshness/reproduce/lsp.py`, recording `clangd.fileStatus` and
  `publishDiagnostics`; `t188-run.sh`: a warm-up, three rounds of four configurations
  in rotating order, three stops.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the time from the stop to the process's end is the guessed parse (the log
  shows the build with a command `inferred from fmt/src/os.cc` 0.11 s after `exit`, and
  nothing else). **Would break if:** another thread held the join; the log would show it.
- **Assumed:** stock clangd, parsing the same headers at once with guessed commands,
  would hold the source back by the header parses but not by the wait. **Would break
  if:** stock's guessed parses were slower than the includer's (not measured here).
- **Risk:** the hold matters only with as many headers waiting as slots, before any
  source: a reconnect or a restored session with 11 or more open headers. A stalled load
  (D-238's case against) then holds every source too, not only the headers.

## How to verify
The Mac, pkgrel 11 from `/opt/clangd-index-nav`, RMO's indexed copy in the session's
scratch directory (folder not scanned), the shipped flags (no `-j`: 11 slots), 01:10 -
01:14, load 10 - 20 (the warm-up's reindex: 65 s, patch 0024, the copy indexed by
another clangd's resource directory). The source: `staging/test/operator.cc`; the
headers: the first in sorted order under `include/` (all have an includer in the index).
Times from the source's `didOpen`:

| configuration | source's first diagnostics (s) | source queued until (s) | headers' wait ended (s) |
| --- | --- | --- | --- |
| 0 headers, 11 slots | 5.61, 5.15, 4.99 | not queued | - |
| 11 headers, 11 slots | 14.83, 21.13, 17.05 | 5.97, 13.16, 9.11 | 0.73, 8.41, 4.01 |
| 0 headers, `-j=2` | 5.06, 5.01, 4.99 | not queued | - |
| 2 headers, `-j=2` | 14.70, 13.61, 11.81 | 8.75, 7.74, 6.20 | 5.41, 4.44, 2.99 |

- Every header waited, then parsed with its includer's command (the log's `inferred from
  staging/test/*.cc`), all at once when the load ended.
- The source's delay is the wait, then the first header parse to finish (3.2 - 5.2 s),
  then its own parse, slower beside 10 others (7.9 - 8.9 s against 5.0 - 5.6 s alone).
  A stock clangd parses the headers at once with a guess: it holds the source by the
  header parses, not by the wait (UNVERIFIED, from the scheduler's code).
- A stop during the wait, three sessions: the shutdown reply at once; the wait ended
  0.11 s after `exit`; the header was then parsed with a guessed command (`inferred
  from fmt/src/os.cc`); the process ended 3.83, 3.70 and 4.39 s after the stop, status
  0. Emacs's `jsonrpc-shutdown` (Emacs 31, `jsonrpc.el`) waits 0.3 s for the process,
  then deletes it with a warning: in Emacs a stop costs 0.3 s and a message.
- Reproduce: `sh t188-run.sh /opt/clangd-index-nav/bin/clangd` from the session's
  scratch directory (results in `t188-run.*/results.jsonl`; gone at a restart).

## Open questions
O-111: release the slot while a header waits, skip the guessed parse after a stop.
