Verdict: PASS (2026-12-07, the Mac) with R1c + R2; the shipped reverter never reverts 8
of the 11 name forms.
Corrected 2026-12-08 (section "Criterion 3 like for like"): R1c adds 7.7 ms, over the
5 ms limit; R1 with a per-call folder pre-filter adds at most 1.4 ms, so the verdict is
PASS with R1 + the pre-filter + R2.

# S29 results - buffers the reverter claims but never reverts (T-195)

## Environment
The Mac (arm64, macOS, APFS, case-insensitive), MacPorts Emacs 31 in batch with this
repository's config (interpreted `lisp/`), the patched fswatch, git. Four runs of
`probe.sh`; run 4's log is `mac-run4.log` (runs 2 - 4 agree on every case line; run 1
lacked C6u, C8 and the variants R1h, R1c). Emacs decodes file names as `utf-8-hfs-unix`
here (batch and graphical alike), fswatch's output as `utf-8-unix`.

## Criterion 1: the baseline (the shipped reverter)
| Case | Visited as | fswatch reports | Buffer reverted |
|---|---|---|---|
| C0 control | `src/a.cc` | `src/a.cc` | yes, 0.05 s |
| C1 another case | `src/foo.cc` | `src/Foo.cc` (the disk's spelling) | never |
| C2 the root in another case | `proj2/src/d.cc` | `Proj2/src/d.cc` | never (every buffer of the project) |
| C3 NFD name on disk | composed name | the decomposed name | never |
| C3e a non-ASCII name Emacs created | composed name | the decomposed name (Emacs wrote it so) | never |
| C4 NFC name on disk | composed name | the composed name | yes, 0.05 s |
| C5 a link to a file in the root | `link.cc` | `src/a2.cc` (the target) | never |
| C6 a link to a folder, tracked file | `inc/b.h` | `include/b.h` | yes: VC followed the link, the buffer is `include/b.h` |
| C6u a link to a folder, untracked file | `gen/x.h` | `out/gen/x.h` | never |
| C7 a link to a folder outside the root | `ext/c.h` | nothing | never |
| C8 the root's name decomposed on disk | composed name | the decomposed root | never (every buffer of the project) |

`emacs-cpp-reverter-covers-p` answered t in every case, so auto-revert left each buffer
alone: 8 of 11 forms stop following their file without a word.
- C3e and C8 need no foreign tool: Emacs encodes file names as `utf-8-hfs`, so any file or
  folder it creates with a non-ASCII name is decomposed on disk, while its buffers and
  `file-truename` hold the composed form. A file git checks out keeps the bytes of the
  commit (C4's form when the committer composed).
- C6 holds in batch only: `vc-follow-symlinks` is `ask` (Emacs's default; the config does
  not set it), and batch Emacs follows without asking (`vc-hooks.el`, "Assume we cannot
  ask"). In a session Emacs asks; answered no, the buffer keeps `inc/b.h` and is C6u's
  case (read, not run).
- C5 is not followed: `link.cc` is itself tracked, and VC checks for a link only when the
  file has no backend.

## Criterion 2: every case reverted - PASS for R1 + R2 (also R1h + R2, R1c + R2)
| Variant | Reverted | Missed |
|---|---|---|
| base | 3 | 8 |
| R1 (one normalized key per buffer) | 10, by the reverter in 0.04 - 0.05 s | C7 |
| R2 (covered only under the true root) | 4 (C7 by auto-revert) | 7 |
| R1 + R2 | 11 | none |
| R1h + R2 (fswatch decoded as `utf-8-hfs-unix`) | 11 | none |
| R1c + R2 (folder part normalized once per call) | 11 | none |

C7 by auto-revert: 2.5 - 4.8 s over the runs (its 5 s poll on the Mac); the limit was 7 s.
C0 unchanged in every variant.

## Criterion 3: the filter call's cost - PASS for R1c (and R1 under an ASCII root)
One call, 5000 records (200 name the buffers' files, 4800 a build's output in 48
folders), 200 buffers, the median of 5, run 4:

| Handler | ASCII root | added | Decomposed root (`BenchU+00DC`) | added |
|---|---|---|---|---|
| shipped | 10.4 ms | | 9.6 ms (finds 0 of 200 buffers) | |
| R1 | 13.5 ms | 3.1 ms | 63.4 ms | 53.8 ms |
| R1h (handler; decoding apart) | 14.9 ms | 4.5 ms | 16.3 ms + 6.7 ms of decoding | 13.4 ms |
| R1c | 13.9 ms | 3.5 ms | 13.2 ms | 3.6 ms |

- The criterion named one bench; the decomposed root was added after run 1 showed C8.
  R1 passes the bench as written (3.1 ms) and fails under a non-ASCII root: composing
  5000 full paths costs about 11 us each. R1c composes each folder once per call and a
  record's last part only when it is non-ASCII.
- R1h moves the composing into the process's decoding (9.8 ms for the call's 843 kB
  against 3.1 ms as `utf-8-unix`). If that conversion runs per chunk read, a chunk
  ending between a letter and its combining mark leaves that name decomposed (Emacs's
  source not read for it, not reproduced: UNVERIFIED).
- R1's key at adoption: 0.12 - 0.18 ms per buffer (a `file-truename` and the
  normalization), against 43 - 44 ms for the visit itself.
- 07b6b44's 36 - 42 ms for the shipped handler is 10 ms here: its bench is gone
  (scratchpad); this one stubs the revert queue and times the handler alone.

## Decision
None here: O-135 in DESIGN puts the options to the owner. Numbers to lift: the table
above; the key at adoption; C7 needs the predicate, not the key.

## Gotchas
- A handler replaced by advice hid the records from the probe's logger in run 1; the
  logger is now the outermost advice.
- R1c's first form checked for non-ASCII twice per record (15.3 ms, run 3); the table is
  run 4's.
- Composing the folder and the last part apart assumes no composition across `/`.
- The keys are computed when the reverter adopts a buffer: a link changed afterwards
  leaves an old key until the buffer is visited again (not measured).
- Arch (ext4: case kept, names as bytes): C1, C2, C3, C8 cannot arise (the probe prints
  `n/a`); C5, C6u, C7 depend on links alone and are UNVERIFIED there (H-52).

## Criterion 3 like for like (2026-12-08, run 5)
The table above timed the shipped handler with the probe's record logger around it (an
`:before` advice on `emacs-cpp-reverter--handle` that walks all 5000 records, about 4 ms)
and R1c without it, so its "added" column is too small. Rerun with every advice on the
handler removed (`advice-mapc` before `s29-bench`), three runs, the median of 5 each,
interpreted as shipped (D-134), the Mac:

| Handler | ASCII root | Decomposed root |
|---|---|---|
| shipped (HEAD 1697307) | 6.3 ms | 5.6 ms (finds 0 of 200 buffers) |
| R1c, as T-235 wrote it (the module's `--handle`) | 14.0 ms | 13.4 - 13.5 ms |
| R1 + a per-call folder pre-filter (scratch variant) | 5.4 ms | 6.9 - 7.1 ms |

- R1c adds 7.7 ms (ASCII) and 7.8 ms: criterion 3 FAILS for it. Inlining the ASCII branch
  (no function call per record) changes nothing (13.6 - 13.9 ms).
- Per 5000 paths, interpreted: `downcase` 3.5 ms, the non-ASCII test 1.4 ms, the old
  prefix + substring + concat 1.5 ms. R1c pays the first two on every record.
- The pre-filter keys only a record whose folder holds a buffer: a table of the buffers'
  folders, each record's raw folder looked up once per call (`file-name-directory` with
  `file-name-handler-alist` nil). It adds at most 1.4 ms: criterion 3 PASSES for it.
  Criteria 1 and 2 are unchanged (the probe's `base` lines with T-235's module: 11 of 11
  `ok`, 2026-12-08).
- Lift the shape, not the scratch code (T-251).

`du -sk` of the four run directories in the session's scratchpad: 1184 + 3 x 2200 =
7784 kB (before: none). The probe leaves each run's directory in place and names it.

## Follow-ups folded elsewhere
O-135 (DESIGN), journal 0184, RESEARCH_platform_differences 2.10, H-52 (the Arch run).
