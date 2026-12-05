# 0160 - S28: PASS, references of methods from the index with their overrides (relations)

- **Date:** 2026-12-05
- **Commits:** the commit naming T-209 (spike files, results, ledgers; no app code)
- **Tier:** 3 (spike S28)
- **Decisions:** D-229, D-231 (criteria); O-105 to the owner; T-212 opened
- **Done when:** (T-209) RESULTS.md with the criteria judged in three runs on the Mac and
  a verdict.
- **Disk:** the session's scratch directory 4231380 -> 7721744 KB (`du -sk`: the clone
  of the patched tree and the prototype's build, 3433996 KB in `s28/`); nothing in the
  repository beyond the spike's text files.

> Plain English for a reader who does not read C++ fluently: what the prototype changed
> in clangd's answer to "find references" on a method, and what the runs showed.

## What + why
Patch 0016 (D-212 (4)) sends `M-?` on every instance method to the file's parse, because
the index could not tell what a method overrides; on RMO that parse takes 6 - 10 s after
a file opens. S28's step 1 (0157) found the needed relations in RMO's shards, both ways.
The prototype, on patches 0001 - 0023, answers a method's references from the index as
stock gathers them from the parse: the method's own references, the declarations and
definitions of the methods that override it, and the references of the methods it
overrides, all the way up.

Result: stock's locations at every site in every run, the call sites 1.0 - 1.1 s after
the shards loaded (3.9 - 4.9 s after the query instead of 6 - 10 s), headers opened after
the source in 15 - 20 ms. PASS. Whether to write it as a patch is O-105.

## Concepts (C++) explained
- **Relations in the index**: besides symbols and references, clangd's index stores
  triples such as (`MetricBase::inner`, overridden by, `OperatorMetric::inner`).
  `relations` walks them from the base method down, `reverseRelations` from an override
  up; each answers in microseconds from the loaded index.
- **Resource directory**: the directory of clang's own builtin headers (`stddef.h`,
  ...), which clangd adds to every compile command as `-resource-dir`. It is part of the
  command a shard stores, so it differs between two clangd binaries at different paths.

## Key files walked
- `spikes/s28-method-refs/RUN.md` - the criteria (agreed, D-231) and the run command.
- `spikes/s28-method-refs/RESULTS.md` - the table, the criteria judged, three findings.
- `spikes/s28-method-refs/run.sh`, `nav.el` - the harness (S27's work directory reused).
- `spikes/s28-method-refs/prototype.diff` - the prototype's edit to
  `findReferencesToIndexedSymbols` (spike code, never promoted).

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** S27's indexed copy stands for an index the installed clangd wrote itself,
  once `--resource-dir` names the writer's builtin headers (identical files). **Would
  break if:** the stored command differed in more than that; the first round's log
  shows only the resource directory between the two. **DESIGN bet:** D-231.
- **Assumed:** stock's answer is the reference: S26's lists for V1 and C1, a stock
  session for V2 and V3. **Would break if:** stock clangd 23.1.6 and the patched 23.1.5
  gather references differently; the parse path of both gave the same V3 list.
- **Risk:** a shard written by a clangd at another path never answers navigation for its
  source and is not reindexed (finding 1): T-212.
- **Risk:** RMO calls its virtual methods only inside templates (S26); the sites are a
  synthetic source with RMO's headers.

## How to verify
`spikes/s28-method-refs/RUN.md`'s run command on an indexed copy (S27's run.sh makes
one). Look for "as stock" on every line, `[index]` for V1 and C1 with "index answer ...
after the shards loaded" at most 1.5 s, and "IN the answer" for U.

## Standard feedback (optional; the standard pulls it with `make feedback`)
- Helped: rule 29, premises verified: the first round's "V3 differs" was the harness's
  own expected list, caught by asking stock before judging.
