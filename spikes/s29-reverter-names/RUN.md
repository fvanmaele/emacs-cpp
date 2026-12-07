# S29 - buffers the reverter claims but never reverts (T-195)

**Question.** Which file name forms make the reverter (`lisp/emacs-cpp-reverter.el`,
D-153, D-168) take a buffer and never revert it, and does one remedy revert every one of
them within S20's time without slowing the filter (review 0156 R5#2)?

**The risk** (DESIGN's risk register names the reverter, so tier 3): the filter maps each
fswatch path from the root's true name back through the root as Emacs spells it, then
looks it up by `buffer-file-name` (`emacs-cpp-reverter--handle`). A buffer whose name
differs from fswatch's path is never found, while `emacs-cpp-reverter-covers-p` answers t,
so auto-revert leaves it alone too: the buffer silently stops following its file. On the
Mac fswatch's output is decoded as `utf-8-unix` (`lisp/emacs-cpp-fswatch.el`), file
names as `utf-8-hfs-unix` (composes NFD), and APFS ignores letter case.

## Cases
In one git root (`Proj`) unless named; each file is visited by the name given, then
changed by a write from the shell to the file on disk.
- C0 `src/a.cc`, visited by its name (the control).
- C1 `src/Foo.cc` on disk, visited as `src/foo.cc`.
- C2 a second root `Proj2`, visited as `proj2/src/d.cc` (the root in another case).
- C3 `src/` + NFD "a with diaeresis" + `.cc` on disk (decomposed bytes), visited by the
  composed name.
- C3e `src/` + "u with diaeresis" + `.cc`, created by Emacs (`write-region` with the
  composed name: Emacs encodes file names as `utf-8-hfs`, which decomposes), visited by
  the composed name; the name's bytes on disk are recorded.
- C4 `src/` + NFC "o with diaeresis" + `.cc` on disk, visited by the composed name (the
  control for C3).
- C5 `link.cc` -> `src/a2.cc` (a link to a file inside the root), visited as `link.cc`.
- C6 `inc` -> `include` (a link to a folder inside the root), visited as `inc/b.h`.
- C7 `ext` -> `../outside` (a link to a folder outside the root), visited as `ext/c.h`.

Added after run 1 (2026-12-07; run 1 showed VC following C6's link and C3e's name
decomposed by Emacs itself):
- C6u `gen` -> `out/gen` (a link to a folder with an untracked file, `out/` ignored),
  visited as `gen/x.h`: VC does not follow it.
- C8 a third root whose own name is decomposed on disk (`ProjU` + COMBINING DIAERESIS),
  visited by the composed name.

## Remedies (spike code in `probe.el`, never promoted)
- R1 one key per buffer, computed when the reverter adopts it: the file's true name,
  composed (NFC) when it holds a non-ASCII character, case-folded when the root's volume
  ignores case (`file-name-case-insensitive-p`); each fswatch path normalized the same
  way and looked up by key.
- R2 `emacs-cpp-reverter-covers-p` answers nil, so auto-revert takes the buffer, when the
  file's true name is not under the root's true name (compared normalized as in R1).
- R1+R2 both.

Added after run 1 (the bench under a decomposed root cost R1 63 ms):
- R1h: R1 with fswatch's output decoded as `utf-8-hfs-unix`, as Emacs decodes file
  names, so the keys skip the composition.
- R1c: R1 with each record's folder part normalized once per filter call and its last
  part only when non-ASCII.
The bench runs under an ASCII root (the criterion as written) and under a decomposed one
(recorded beside it).

## Criteria (written 2026-12-07, before any run)
1. Baseline: every case's line under the shipped reverter is recorded: the raw fswatch
   path, `buffer-file-name`, `covers-p`, reverted or not within 3 s. A measurement, not
   judged.
2. With one remedy (R1, R2 or R1+R2), every case is reverted within 2 s by the reverter,
   or, where fswatch reports nothing, by auto-revert within its 5 s poll plus 2 s; C0
   unchanged.
3. That remedy adds at most 5 ms to one filter call of 5000 records over 200 buffers
   (interpreted, the median of 5, against the baseline measured in the same run; 07b6b44
   measured 36 - 42 ms on the Mac).

PASS when 2 and 3 hold for one remedy. The Mac only (APFS); on Arch (ext4, case and
normalization kept as bytes) only the link cases can apply: UNVERIFIED unless the owner
runs the probe there.

## How
`sh spikes/s29-reverter-names/probe.sh [PARENT]` (the session runs it on the Mac): a
fresh `mktemp -d` under PARENT (default the system's temporary directory) holding the two
roots, the outside folder and an empty HOME; batch Emacs loads this repository's config as
`make test` does (`make packages` must have run) and runs each case under each variant,
then the bench; one line per case and variant, the bench's medians last. The run's
directory stays and is named at the end (about 2 MB). On a volume that keeps case and
bytes (Arch) the cases that cannot arise print `n/a`.

Disk: none before; 7784 kB after four runs in the session's scratchpad (`du -sk`,
RESULTS.md).

Results: [RESULTS.md](RESULTS.md).
