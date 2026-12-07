# 0173 - T-205: an unpatched clangd of the pin as T-202's control; a partial first `M-?`

- **Date:** 2026-12-07
- **Commits:** the commit naming T-205 (`spikes/s26-virtual-nav/t202.sh`, `nav.el`, S26's
  RESULTS, TASKS, DESIGN)
- **Tier:** 1 (a measurement; spike code extended)
- **Decisions:** none; O-122 asked (T-221)
- **Done when:** (the row) the gap placed in the patches or the LLVM version, the build's
  disk measured and removed. **Status:** placed in neither: the gap does not reproduce
  in 12 sessions; the build measured (3439452 KB, `du -sk`) and left in the session's
  scratch directory, which is cleared at restart (ad-hoc commands never delete).
- **Disk:** S26's work directory (a fresh `run.sh` copy in the session's scratch
  directory) 154004 -> 154432 KB after the 12 sessions (`du -sk`); nothing in the
  repository.

> Plain English for a reader who does not read C++ fluently: on 2026-12-05 the patched
> clangd answered "find references" later than stock clangd. To tell whether the patches
> or the newer LLVM release of stock caused it, LLVM's clangd at the pinned release was
> built without the patches and run beside them.

## What + why
T-202 (S26, 0155) narrowed the patched clangd's later first `M-?` to the background
index's startup: the patches 0009, 0010, 0022 that run always, or LLVM 23.1.5 against
stock's 23.1.6. T-205 built clangd 23.1.5 from the PKGBUILD's tarball with
`build-macos.sh`'s CMake options and no patches (`U`), and ran `t202.sh` with it as a
fourth configuration beside the patched clangd with its flags (`P`), the patched binary
without them (`N`) and MacPorts' stock 23.1.6 (`S`): V1 `M-?` on RMO, three rounds, the
order rotating, one fresh Emacs and clangd per session.

The gap did not come back: all four answer in 2.6 - 3.2 s and build the 94 MB preamble
in 2.5 - 3.1 s, against 6.6 - 10.1 s on 2026-12-05. What changed in between is
UNVERIFIED: G DATA's exclusions changed (H-48, and the owner asked how to exclude
`/Applications/deal.II.app`, whose headers make the preamble). One difference remains:
the patched binary loads its stored shards 0.4 - 0.7 s later than the unpatched one.

It shows a defect the slower preambles hid: when the parse is done before the shards
load, the first `M-?` lists only the open file's reference, 1 of 11, in every clangd,
stock too (4 of 12 sessions). Patch 0026 lets the parse's answer end the index's wait
(D-236), so the patched clangd answers the partial list as stock does. T-221, O-122.

## Concepts (C++) explained
- **Where `M-?` gets its list**: clangd takes the open file's references from its parse
  and the other files' from the index. Until the stored shards load, the index holds only
  the open file, so the list is the open file's alone; nothing in the answer says so.
- **The race of patch 0026**: the patched clangd asks the index and the parse at once;
  the index's side waits for the shards and gives up once the parse has answered.

## Key files walked
- `spikes/s26-virtual-nav/t202.sh` - the `U` configuration (`S26_UNPATCHED`, stock's copy
  and index, its own place in each round's order); `nav.el` accepts the kind.
- `packaging/clangd-index-nav/0026-*.patch` - `ClangdServer::waitForNavigationIndex`: the
  wait ends when the shards load, the parse answers, the request is cancelled or the
  server stops.

## Results
Seconds from the request (clangd's logs, a probe in the session's scratch directory);
first answer and preamble as `t202.sh` printed them; `-`: not before the answer or the
session's end.

| config | first `M-?` (s) | locations | preamble (s) | shards loaded (s) |
|---|---|---|---|---|
| P patched, flags | 3.16, 2.73, 2.75 | 1, 1, 11 (index) | 3.09, 2.66, - | -, 2.89, 2.46 |
| N patched, no flags | 2.86, 2.77, 2.72 | 11, 11, 1 | 2.77, 2.71, 2.66 | 2.52, 2.46, 2.81 |
| S stock 23.1.6 | 2.92, 2.57, 2.87 | 1, 11, 11 | 2.84, 2.54, 2.78 | -, 0.69, 2.05 |
| U unpatched 23.1.5 | 2.92, 2.89, 2.99 | 11, 11, 11 | 2.81, 2.81, 2.89 | 2.06, 2.08, 2.11 |

Every 1-location answer came from a parse that was done before the shards loaded; every
11-location answer from a session whose shards loaded first. Load averages 4.68 before,
5.75 after (Spotlight and G DATA busy on the scratch directory).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** `U` on stock's copy and index compares with `S` (shards written by
  23.1.6, read by 23.1.5: the same shard format; `U` loaded them in every session).
  **Would break if:** the format differed; `U` would then reindex, which its logs do not
  show.
- **Assumed:** three sessions each place the shard load's difference (P / N 2.46 - 2.89
  s, U 2.06 - 2.11 s). **Would break if:** the spread on Arch or under another load
  differs; the numbers are the Mac's, soft (D-057).
- **Risk:** the partial first answer depends on the race of two times of the same size
  here (parse and shard load, 2 - 3 s); on Arch or another project either can win.

## How to verify
- `S26_WORK=<run.sh's work dir> S26_UNPATCHED=<an unpatched clangd> sh
  spikes/s26-virtual-nav/t202.sh 3`; `t202.log` lists each session's first answer, its
  locations and the preamble; clangd's logs in `t202/<config>-<round>.log`.

## Open questions
O-122 (T-221): the parse's answer before the shards load.
