# 0155 - S26: M-. and M-? on virtual methods, patched against stock clangd

- **Date:** 2026-12-05
- **Commits:** 5fac231 (set-up), the results commit naming S26
- **Tier:** 3 (spike S26)
- **Decisions:** none; O-99 and O-100 to the owner
- **Done when:** T-176: per site the first and repeated times and the answering path,
  three runs per clangd, on a copy of RMO-drafts on the Mac; a slow path gets an O-n
  with options.
- **Disk:** the work directory 153984 KB after indexing, 154036 KB after the runs
  (`du -sk`), in the session's scratch directory; the system TMPDIR's preamble files
  unchanged (22).

> Plain English for a reader who does not read C++ or Emacs Lisp fluently: what was
> measured, what answers `M-.` and `M-?`, and why a header can be answered wrong.

## What + why
The owner asked about the speed of `M-.` (go to definition) and `M-?` (find references)
on virtual functions. Patch 0016 (D-212 (4)) sends the references of every instance
method to the parse of the file, because the index was thought blind to overrides; 0142
recorded "M-? on a virtual method right, with a longer delay". S26 measured five sites
on a copy of RMO-drafts, the patched clangd against MacPorts' stock clangd, in a fresh
Emacs with the shipped config per query: a virtual call through a base reference (V1),
the pure virtual declaration (V2) and an override (V3) in `metric.h`, a non-virtual
member (C1) and a free function (C2).

Result: virtual methods cost nothing extra. Every first query after opening a file waits
for one of two things: the load of the project's 4246 index shards (about 4.5 s; the
patched clangd's `M-.` answers then) or the file's own parse (6 - 10 s for a source of
RMO, 15 - 19 s for `metric.h`; `M-?` on any method and every stock answer wait for it).
A repeated query takes a few milliseconds. Both clangds return the same locations at
every site. Criterion 2 (the patched first `M-.` within D-218's 1 s) fails at every
site: that limit was set on S8's small synthetic project; on RMO the shard load alone
takes 4 s.

The spike found a worse problem than speed: a header opened first in a session is
parsed with a guessed command by both clangds. Stock guesses from fmt's sources; the
patched clangd waits 5 s for the shards, which take longer on RMO, then guesses the same.
The header's parse misses `rmo/lac.h`, and `M-?` on `MetricBase::inner` in `metric.h`
returns only the declaration, where the same method has 11 references. The patched
clangd also refuses its index in that header, because RMO's TUs use four sets of flags
and the header's shard was written by another set than its recorded includer's (the
review's finding R2#1, T-183). O-99 and O-100 put the options to the owner.

T-202 (owner 2026-12-05, D-227), the same day: the navigation patches add nothing to
the later first `M-?` (the patched binary without its flags is as slow), and the
compiler is not slower (all three equal with the background index off). The gap comes
while the background index loads: its unconditional patches or LLVM 23.1.5 against
23.1.6; an unpatched 23.1.5 build would tell (T-205). With the background index off,
every preamble took twice as long (18 - 20 s), so these batch timings on the Mac depend
on how the system schedules clangd's threads.

## Concepts explained
- **Index shard.** clangd stores what it learned about each file in a file of its own
  under `.cache/clangd/index`; at startup it loads them all before the index can answer.
- **Preamble.** The parsed `#include` part of a file, built once and reused; on RMO it
  holds deal.II and takes most of the parse time (94 MB for `s26_sites.cc`).
- **Guessed command.** A header has no entry in `compile_commands.json`; stock clangd
  takes the entry of the file whose path looks most alike, the patched clangd the
  command of a file the index says includes it (D-028), once the shards are loaded.

## Key files walked
- `spikes/s26-virtual-nav/run.sh` - copies, one index session per clangd, then rounds.
- `spikes/s26-virtual-nav/nav.el` - one session: open, connect, ask twice, log the path.
- `spikes/s26-virtual-nav/RESULTS.md` - the table and the findings.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** asking right after eglot connects is the case that matters (the owner
  opens a file and navigates). **Would break if:** the owner's delay came from queries
  long after opening; then the repeats' 1 - 5 ms apply. **DESIGN bet:** O-99.
- **Assumed:** the copy behaves as RMO-drafts does: its two `exact_coarse.cc` files are
  untracked and missing from the copy, the rest as committed. **Would break if:** the
  owner's tree has uncommitted headers that change the flag groups. **DESIGN bet:** none.
- **Assumed:** the Mac's numbers carry over in shape to Arch (D-057: budgets bind there).
  **Would break if:** Arch loads 4246 shards within the 5 s wait; then O-100's header
  case passes there. **DESIGN bet:** O-100.

## How to verify
`S26_WORK=<scratch dir> sh spikes/s26-virtual-nav/run.sh 3 </dev/null`, then read
`<scratch dir>/s26.log`; RESULTS.md's table comes from its first-query lines.
