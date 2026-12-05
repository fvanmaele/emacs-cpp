# S27 - a header opened first gets its includer's command once the shards load (T-204)

**Question.** With RMO-drafts' `metric.h` opened first in a session, does a prototype
clangd (a) give the header its includer's command once the index shards load and parse
it again, so that `M-?` answers as from a source opened first, and (b) record as a
header's includer the TU that wrote the header's shard, so that `M-.` in the header
answers from the index (D-228, O-100; S26 findings 3 - 5)?

**Prototype** (spike code in the session's scratch directory, never promoted; T-203 and
T-183 write the patches fresh), on top of patches 0001 - 0022:
- (a) `BackgroundIndex::loadProject` calls a new callback once the includers are
  recorded; the LSP server sends `workspace/semanticTokens/refresh` and, on the client's
  reply (the main thread, where TUScheduler takes updates), reparses the open files as
  `didSave` does: each asks for its command again, and only a changed command rebuilds.
- (b) A header's includer is the TU named by its shard's command (patch 0020 stores it)
  at load, and the TU that rewrites the header's shard in `update()`, in place of the
  first TU the loader reached it through.

**Machine.** The Mac (binding numbers are Arch's, D-057).

**Sites**, on a copy of RMO-drafts made as S26's (preset `port-debug`; S26's
`sites.cc` and `database.py`), indexed once by the prototype (a clone of S26's copy
would keep S26's absolute paths in its database and shards):
- H1: `M-?` on `inner` in `virtual double inner(...) const = 0` in `metric.h` (S26's V2),
  the header opened first.
- H2: `M-.` on `inner` in `norm`'s body, `std::sqrt(inner(v, v))`, `metric.h` line 26,
  the header opened first (expected: `metric.h:24:33`, S26's V1 answer).
- S26's source sites V1, C1, C2, `M-.` and `M-?`, the source opened first.

**Method.** `run.sh` (fresh code from S26's pattern): per run, one fresh Emacs (shipped
config) and clangd per site and query. A header session asks at once after eglot
connects, then every 2 s until the answer has S26's locations or 90 s pass, and records
the first answer, the time to the right one from opening and the path the log names.
Source sessions as S26's.

**Criteria** (agreed 2026-12-05, owner: "S27 yes"):
1. H1: `M-?` answers V1's 11 locations once the shards have loaded; the time from
   opening is recorded.
2. H2: `M-.` answers from the index ("answered from the index shard") with
   `metric.h:24:33`, the location a source opened first gives.
3. V1, C1, C2: the same locations as S26, each first time at most S26's patched maximum
   for that site and query.
4. Recorded: the header's second parse, wall time and CPU time, from clangd's log.
PASS: criteria 1 - 3 in all three runs.

**Run.**
```
S27_WORK=<dir> S27_CLANGD=<clangd> sh spikes/s27-header-command/run.sh 3 </dev/null
```

**Disk.** The cloned source tree (APFS clone), the prototype's build, the copy with
its index and the logs, all in the session's scratch directory, measured with `du` in
RESULTS.md and removed with it.
