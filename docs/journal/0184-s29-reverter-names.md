# 0184 - S29: PASS, the reverter and the names it never matches (T-195)

- **Date:** 2026-12-07
- **Commits:** the commit carrying this entry (the spike and its docs)
- **Tier:** 3 (spike S29); no reverter code
- **Decisions:** none; O-135 asks (D-153, D-168 are the reverter's)
- **Done when:** T-195's line: the review's finding measured on the Mac and proposed with
  options.
- **Disk:** none -> 7784 kB in the session's scratchpad (four run directories, `du -sk`)

> Plain English: the part of the config that reloads a buffer when its file changes on
> disk looks the file up by the name Emacs uses. The watcher reports the name the disk
> uses. When the two differ, the buffer silently stops following its file. This entry
> measures when they differ and what a fix costs.

## What + why
The 2026-12-05 review (0156, R5#2) claimed that a file named in another letter case, in
decomposed Unicode, or through a link is never reverted on the Mac. The reverter is in
the risk register (a buffer that does not follow its file can lose work or mislead
clangd), so a spike came first: `spikes/s29-reverter-names/`, criteria written before the
first run.

Measured with the real patched fswatch and the config as `make test` loads it, 11 name
forms, each file changed by a write from another process:
- The shipped reverter reverts 3 (the control, a composed name stored composed, a tracked
  file behind a link to a folder, which VC renames) and never reverts 8: another letter
  case for the file or for the whole root; a decomposed name; a link to a file; an
  untracked file behind a link to a folder; a link out of the root; a root whose own name
  is decomposed. `emacs-cpp-reverter-covers-p` answers t for all of them, so auto-revert
  stays away too.
- Two of the eight need no unusual tool. Emacs on macOS writes file names decomposed and
  reads them composed (`utf-8-hfs`), so a file or project folder created in Emacs with an
  umlaut in its name is never reverted.
- One normalized key per buffer (true name, composed, case-folded where the volume
  ignores case), with the watcher's paths normalized the same way, reverts ten forms in
  0.05 s. The eleventh, the link out of the root, is not reported by fswatch at all; it
  needs the predicate to hand the buffer to auto-revert (reverted within its 5 s poll).
- Cost of one filter call of 5000 records over 200 buffers: 10.4 ms today, 13.9 ms with
  the keys when each record's folder part is normalized once per call (13.2 ms under a
  non-ASCII root). Composing every full path costs 63 ms under a non-ASCII root;
  decoding the watcher's output as Emacs decodes file names costs 13 ms more there.

Verdict PASS (criteria 2 and 3) with the pair named R1c + R2 in the spike.

## Concepts explained
- **NFC and NFD.** Two byte sequences for the same visible letter: "u with diaeresis" as
  one code point (composed) or as `u` followed by a combining mark (decomposed). APFS
  treats them as the same name but stores what it was given.
- **True name.** `file-truename` replaces every link in a path by its target. It does
  not correct letter case or composition.
- **The predicate.** auto-revert asks `global-auto-revert-ignore-buffer` once per buffer;
  the config answers with `emacs-cpp-reverter-covers-p`, which today reads only the name.

## Key files walked
- `lisp/emacs-cpp-reverter.el` - `emacs-cpp-reverter--handle` (the lookup by
  `buffer-file-name`), `emacs-cpp-reverter--files` (the table built per call),
  `emacs-cpp-reverter-covers-p`.
- `lisp/emacs-cpp-fswatch.el` - the process's `:coding 'utf-8-unix`.
- `spikes/s29-reverter-names/probe.el` - the cases, the remedies as advice, the bench.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** batch Emacs behaves as the graphical one for these names (both decode file
  names as `utf-8-hfs-unix` on this Mac, checked). **Would break if:** the graphical
  build sets another file-name coding system. **DESIGN bet:** none.
- **Assumed:** the bench's 5000 records (200 for the buffers, 4800 in 48 folders) stand
  for a build's output. **Would break if:** a build writes into thousands of folders with
  non-ASCII names (each folder is composed once per call). **DESIGN bet:** D-167.
- **Assumed:** `downcase` folds as APFS does for the names met. **Would break if:** a
  name holds a letter the two fold differently (UNVERIFIED). **DESIGN bet:** none.
- **Assumed:** Arch misses only the link forms. **Would break if:** inotify reports a
  link's own path (UNVERIFIED until H-52).

## How to verify
`sh spikes/s29-reverter-names/probe.sh` (about 90 s; needs `make packages`): the `base`
lines show 8 `MISS`, `r1cr2` none; the bench lines last. `mac-run4.log` is run 4.

## Open questions
O-135 (which remedy), in DESIGN.
