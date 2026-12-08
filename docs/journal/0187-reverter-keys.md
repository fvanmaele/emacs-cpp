# 0187 - The reverter finds a buffer by one normalized key (T-235, T-251)

- **Date:** 2026-12-08
- **Commits:** this entry's commit (the module, its tests, the S20 harness's load path,
  S20's three run logs)
- **Tier:** 3 (spike S29: PASS with R1 + the folder pre-filter + R2, corrected 2026-12-08)
- **Decisions:** D-268 (built), D-134 (the module runs interpreted)
- **Done when:** T-235 (agreed with the plan of 2026-12-08): ERT tests with the real
  fswatch for the forms the Mac can make fail before and pass after; S29's probe shows
  no `MISS` in its `base` lines; an S20 `shipped` run on the Mac holds S20's criteria;
  `make test`; DESIGN's "The reverter as built" updated. T-251 (the owner's yes,
  2026-12-08): the folder pre-filter written fresh, an ERT case for a record in a folder
  that holds no buffer, the name cases still pass, and the like-for-like bench adds at
  most 5 ms over the old handler in 3 runs.
- **Disk:** the runs' directories are in the session's scratchpad (S29 probe 2200 KB a
  run, its benches 5280 - 10584 KB, S20's generated repository 84800 KB); nothing in
  the repository. S20's untracked `spikes/s20-fswatch-reverter/s20.log` of 2026-11-04 was
  moved aside into the scratchpad before the run rewrote it.

> Plain English: when a program outside Emacs changes a file (a `git checkout`), the
> reverter reloads the file's buffer. It learns which file changed from fswatch, which
> reports the name as it is stored on disk. Emacs knows the buffer by the name it was
> opened under. On the Mac the two often differ without being different files: the
> disk ignores upper and lower case, stores accented letters split into a letter and a
> combining mark, and links lead to the same file under another name. The reverter
> compared the names as plain text, so such buffers silently stopped following their
> files. It now compares one cleaned-up form of each name.

## What + why
S29 (journal 0184) found 8 of 11 name forms where the reverter took a buffer and never
reloaded it, and auto-revert left it alone because the reverter claimed it. D-268 (the
owner's (a)) fixes it with two parts:
- **A key per buffer.** When the reverter adopts a buffer it stores a key: the file's
  true name (links resolved), composed when it holds a non-ASCII character, in lower case
  when the root's volume ignores case. A record from fswatch is keyed the same way and
  looked up in a table of keys.
- **A predicate.** A file whose true name lies outside the root's true name (a link to a
  folder outside the project) is no longer the reverter's: its fswatch never sees it.
  `emacs-cpp-reverter-covers-p` says so, and auto-revert follows the buffer.

Measuring T-235's first form, keying every record, showed S29's criterion 3 had been
judged on an unequal baseline (the old handler timed with the probe's logger around it,
the remedy without). Like for like the remedy added 7.7 ms per 5000-record call, over
the 5 ms limit (S29 RESULTS, run 5). T-251, agreed by the owner, keys a record only when
its folder holds a buffer; a build's burst of thousands of object files then costs one
lookup per folder.

## Concepts (Emacs Lisp) explained
- **NFC and NFD.** Unicode can write a u with a diaeresis (U+00FC) as one character
  (composed, NFC) or as "u" plus a combining diaeresis (decomposed, NFD). Emacs on the Mac
  encodes file names as
  `utf-8-hfs`: it writes them decomposed and reads them back composed. fswatch prints the
  bytes on disk. `ucs-normalize-NFC-string` makes both sides composed.
- **`file-name-case-insensitive-p`.** Asks the file system whether a directory's volume
  ignores case; APFS does by default, ext4 does not. Asked once per root and cached in
  `emacs-cpp-reverter--folds`.
- **`permanent-local`.** A buffer-local variable with this property survives a major-mode
  change (D-242); the key is one, like the root.
- **`file-name-handler-alist` bound to nil.** `file-name-directory` first asks whether a
  handler (TRAMP, archives) owns the name, a regexp search per call. fswatch's paths are
  local, as every covered buffer is, so the handler search is skipped inside the loop.

## Key files walked
- `lisp/emacs-cpp-reverter.el`:
  - `emacs-cpp-reverter--cover` returns the root and the key, or nil outside the true root.
  - `emacs-cpp-reverter--adopt` stores both.
  - `emacs-cpp-reverter--named` turns a filter call's records into buffers: the folder
    table first, then the key.
- `test/emacs-cpp-reverter-test.el`:
  - the `emacs-cpp-reverter-names-*` cases (S29's C0, C1, C2, C3e, C5, C6u, C7, C8 with
    the real fswatch);
  - `emacs-cpp-reverter-named-only-watched-folders` (T-251).
- `spikes/s20-fswatch-reverter/s20-run.el`: `lisp/` on the load path. The module has
  required `emacs-cpp-fswatch` since 66e9541 (2026-11-12), and S20's `shipped` mode could
  not load it since then.

## Results
- **Tests:**
  - The 7 name forms fail on the committed reverter (the control passes) and pass with
    the new one, 20 of 20 repeats.
  - `make test`: 282 tests, 0 unexpected, 3 skipped (the gdb cases).
- **S29's probe** (`base` variant, the module itself): 11 of 11 `ok`, no `MISS`. C7 goes
  to auto-revert (4.3 s, its 5 s poll).
- **The like-for-like bench** (5000 records, 200 buffers, interpreted, no advice on the
  handler, 3 runs, the median of 5 each):

  | Handler | ASCII root | Decomposed root |
  |---|---|---|
  | old (1697307) | 6.3 ms | 5.6 ms (finds 0 of 200) |
  | keying every record (T-235's first form) | 14.0 ms | 13.4 - 13.5 ms |
  | with the folder pre-filter (as built) | 5.1 - 5.5 ms | 6.8 - 8.2 ms |

- **S20 `shipped` on the Mac**, three runs:

  | Run | Ready | Idle fswatch | `c`: current, blocked, step | `a`: the same | Filter |
  |---|---|---|---|---|---|
  | 1 | 0.11 s | 6, 5.8 MB | 0.27 s, 0.07 s, 40.6 ms | 0.26 s, 0.06 s, 37.7 ms | 1.4 ms |
  | 2 | 0.11 s | 6, 5.9 MB | 0.27 s, 0.06 s, 35.7 ms | 0.26 s, 0.06 s, 38.9 ms | 1.3 ms |
  | 3 | 0.02 s | 6, 5.9 MB | 0.25 s, 0.06 s, 35.0 ms | 0.27 s, 0.07 s, 42.3 ms | 1.2 ms |

  Idle fswatch: its descriptors and resident memory. "Current": all 189 unedited buffers
  match the disk, counted from git's exit; "blocked": the longest time Emacs did not
  answer; "step": the longest revert step; "Filter": the filter's longest call. In every
  run: the shown buffers' queue done 0.17 - 0.19 s after git, VC names the branch in 3 of
  3 shown buffers, a hidden buffer shown in 0.023 - 0.037 s, 2 revert steps under the
  50 ms budget, no overflow, no
  filter error, the deleted file's buffer kept and named, fswatch gone at shutdown. S20's
  limits (1.0 s, 0.25 s, 15 s, 16 descriptors and 12 MB, 5 s) hold. Logs:
  `spikes/s20-fswatch-reverter/mac-t235-shipped-run1.log` .. `run3.log`.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** composing a folder and a file name apart gives the same key as composing
  the path whole (no composition across `/`). **Would break if:** a name starts with a
  combining mark. **DESIGN bet:** D-268.
- **Assumed:** `downcase` folds as APFS does for the names in use. **Would break if:** a
  non-ASCII letter whose lower case APFS and Emacs see differently (UNVERIFIED, D-268's
  case against).
- **Assumed:** a key set at adoption stays right. **Would break if:** a link inside the
  root is retargeted while its buffer is open; the old key holds until the next visit
  (D-268's case against).
- **Assumed:** a covered buffer is never remote, so binding `file-name-handler-alist` to
  nil in the filter changes no answer. **Would break if:** the reverter ever adopts a
  remote file (`emacs-cpp-reverter--cover` refuses one today).
- **Arch:** ext4 keeps case and bytes, so only the link cases apply there; they run in
  `make test` (H-55's step 10) and S29's probe (H-52).

## How to verify
- `make test`.
- In a scratch copy:
  `sh spikes/s29-reverter-names/probe.sh`
  Its `S29 base` lines must all read `ok`.
- `S20_MODES=shipped sh spikes/s20-fswatch-reverter/run.sh </dev/null` (it writes
  `spikes/s20-fswatch-reverter/s20.log`).
