# 0162 - T-213: references of methods from the index with their overrides (patch 0025)

- **Date:** 2026-12-05
- **Commits:** the commit naming T-213 (patch 0025, PKGBUILD pkgrel 8)
- **Tier:** 2
- **Decisions:** D-234 (O-105 (a)); DESIGN 7.6; O-106 to the owner; T-214 opened
- **Done when:** (agreed 2026-12-05, owner: "Agree as proposed") a patch written fresh
  (not the prototype) answers `M-?` on an instance method, destructor or conversion
  function from the index as stock's `findReferences` gathers them (own references,
  direct overrides' declarations and definitions, overridden methods' references
  recursively); ClangdTests: an override's, a base method's and a non-virtual method's
  references from the index equal the parse's; ClangdTests whole; S28's sites with the
  installed clangd: criteria 1 - 3 in three runs on the Mac; `make test` passes; a new
  pkgrel built in `~/opt`; Arch on an owner item. **Status:** all but criterion 2, which
  holds only when the stored shards load within about 4 s: T-213 waits on T-214 (O-106).
- **Disk:** `packaging/clangd-index-nav/src` 4504544 -> 4526916 KB (`du -sk`; the tree
  extracted again with 0001 - 0025, the test build relinked); S27's copy 80136 KB
  (clangd's logs of the checks in the scratch directory).

> Plain English for a reader who does not read C++ fluently: what "find references" on
> a method now answers from the index, and why the first answer on RMO still comes from
> the parse in some sessions.

## What + why
Patch 0016 (D-212 (4)) sent `M-?` on every method to the file's parse, because the
index path did not know a method's overrides; on RMO that parse answers 6 - 12 s after
a file opens. S28 (0160) showed the index's relations know them. Patch 0025, written
fresh from S28's pattern, answers a method's references from the index as stock gathers
them from the parse: its own references; for each method overriding it directly, that
method's declaration (when it is not its definition) and definition; and the references
of every method it overrides, up the hierarchy, without declaration attributes. A
method that is not virtual has no relations and gets its own references.

## Concepts (C++) explained
- **Direct overrides only, going down**: in `Base`, `Mid : Base`, `Leaf : Mid`, each
  overriding `f`, the references of `Base::f` list `Mid::f`'s declaration and
  definition, not `Leaf::f`'s: stock asks the index for overrides one level down. Going
  up it follows every level: `Leaf::f`'s answer holds `Mid::f`'s and `Base::f`'s
  references. The test's first expected count missed this; the parse's answer settled
  it.
- **Racing two answers**: the patched server asks the index on its own thread and the
  parse at the same time; the first answer goes to Emacs. A wait on the index thread
  delays nothing the parse would answer.

## Key files walked
- `packaging/clangd-index-nav/0025-clangd-Index-navigation-references-of-methods-with-t.patch`:
  - `XRefs.cpp`, `findReferencesToIndexedSymbols`: the methods among the targets,
    `relations` (OverriddenBy) down, `reverseRelations` up, each location once.
  - `XRefs.h`: the function's comment.
  - `unittests/BackgroundIndexTests.cpp`: `MethodReferencesNeedTheAST` replaced by
    `MethodReferencesMatchTheAST`.
- `packaging/clangd-index-nav/PKGBUILD` - pkgrel 8, patch 0025 and its checksum.
- `ClangdServer.cpp` (patch 0014): `NavigationIndexWait`, 5 s, read for the finding.

## Assumptions + risks  (the postmortem ledger)
- **Assumed:** the index's OverriddenBy relations hold every override the parse sees.
  **Would break if:** a hierarchy crosses into files the index has not loaded; the
  answer then lacks those methods, as stock's own index part would. **DESIGN bet:** D-234.
- **Risk (T-214, O-106):** the first `M-?` in a source answers from the index only when
  the shards load within about 4 s (5 s wait minus the 1 s stale check); on the Mac 5 of
  13 runs.
- **Risk:** a stall of 598 s in one session (below), cause UNVERIFIED.

## How to verify
- ClangdTests in the test build: 1440 / 1440; `MethodReferencesMatchTheAST` (a base
  method, an override one level down, one two levels down, a method that is not
  virtual: each answer from the shard equals the parse's, locations and attributes,
  each location once: 4, 6, 7 and 2 locations; a limit of 2 truncates and reports
  more). It fails with the downward relations turned off (`base`, `mid`) and with the
  upward walk turned off (`mid`, `leaf`); checked.
- S28's five sites with the installed pkgrel 8, on S27's copy (its shards rewritten by
  pkgrel 7, T-212), S28's `nav.el` through a probe in the session's scratch directory,
  four sets:
  - 18:18, load average 34 (Time Machine, XProtect, Spotlight, G DATA): every site
    stock's locations; V2 and V3 from the index (15 - 22 ms); U's unsaved call in every
    answer; V1 and C1 from the parse in all three rounds (9.9 - 12.5 s): the shards
    loaded in 4.22 - 5.50 s and the 5 s wait passed first.
  - 18:53, load 9: V1 and C1 from the index in rounds 2 and 3 and C1 in round 1,
    3.5 - 4.8 s after the query, 0.97 - 1.08 s after the shards loaded (the prototype:
    0.99 - 1.13 s, so patch 0024's added comparison costs nothing visible); the shards
    loaded in 2.40 - 3.82 s. Round 1's V1 stalled: every clangd thread reading files
    (the shard loader, the preamble build, the navigation thread) logged nothing from
    18:53:45 to 19:03:43 (598 s); `XProtectRemediatorPirrit` ran 18:53:40 - 19:03:51
    (system log). Patches 0024 and 0025 run only after the shards are read, so neither
    was running; the run is not counted.
  - 19:08, load 3.5, one more round: as stock everywhere; V1 and C1 from the parse, the
    shards loaded in 4.44 and 4.60 s.
  Criterion 1 (stock's locations) and 3 (the unsaved call) hold in all 20 sessions;
  criterion 2 (from the index within 1.5 s after the shards load) holds in the 5 runs
  where they load within 3.82 s and fails in the 8 where they take 4.22 s or more.
- `make test` on the Mac with pkgrel 8 in `~/opt`: 224 tests, 0 unexpected, 2 skipped
  (113 s).
- Arch: the owner's item H-42 (install and its checks).
