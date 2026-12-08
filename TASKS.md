# TASKS - work born from rulings

Fed by DESIGN rulings (open questions, parity verdicts) and spike results. A row leaves this
list only by becoming a journal entry, whose number replaces the status. Nothing here is
a commitment; order is the owner's priority.

One row is one measured result or one feature; a row that would be bigger than L is split
when it is written (the standard's rule 30). A roadmap or wish list is no task ledger: its
item becomes a row here when it is ruled, and the roadmap is then only the row's cited
source.

Columns: id | status (open / next / waits on T-nnn, H-n, Q-n, O-n, <repo>:T-nnn, upstream
<ref> (a reason) / parked / handed off to <repo> / superseded by <id> / dropped (<reason>) /
done NNNN; `make progress` reads these words; an ask sent by handoff that has no row there
yet is `<repo>:handoff YYYY-MM-DD`, until its report back names the row) | size (session
time, an appetite, not an estimate: S under 1 h, M up to half a working day, L up to one
working day) | title | source (D-nnn, defect Dn, RESEARCH section, spike, owner ask, another
repo's `<repo>:D-nnn`) | what (one line, concrete enough to start from, ending with `done
when: ...`).

A heading DESIGN puts after everything else ends `(outside the total, D-nnn)`: its rows stay
out of the `make progress` total.

## v0.1 navigation
| id | status | size | title | source | what |
|----|--------|------|-------|--------|------|
| T-001 | done 0003 | S | spike S1 | O-1 | PASS (run 2); D-016 |
| T-009 | done 0003 | S | RMO build fixes | D-011, D-012 | RMO commit 9dc35b7 |
| T-002 | done 0002 | L | skeleton + packages | D-003, D-006 | owner confirmed 2026-10-07 |
| T-003 | done 0004 | M | completion stack | Q-3 | owner confirmed 2026-10-07 |
| T-004 | done 0017 | M | eglot + clangd | D-001, S1 | v0.1 tagged by owner |
| T-008 | done 0023 | S | performance baseline | D-010, D-038 | startup 0.36 -> 0.15 s |

- T-009 (owner, in RMO): `CMAKE_CXX_EXTENSIONS OFF`, commit `CMakePresets.json`, ignore
  `build/`; exact commands in `spikes/s1-compile-db/RUN.md`; done when: committed in RMO
  and `cmake --preset debug` writes `-std=c++20` into `build/debug/compile_commands.json`.
- T-002: `early-init.el`, `init.el`, `lisp/init-project.el` (projectile, treemacs, theme
  moved from `~/.emacs`), `.gitmodules` + `lib/` submodules for the project, tree, git
  and owner's-existing groups of DESIGN 12, `scripts/build-packages.el`, `make
  packages`, `make test` (ERT for the build script + batch load of `init.el`); done
  when: `make packages && make test` pass, the owner symlinks per the handed-over
  commands and retires `~/.emacs`, and Emacs starts with no errors and the same theme,
  projectile, treemacs and magit behaviour as before.
- T-003: completion group of DESIGN 12 added as submodules and configured; drop the
  `projectile-consult.el` build-exclude once consult is vendored; done when:
  `C-x b`, `C-c p f`, `consult-ripgrep` show vertico candidates with annotations in the
  reference project, and corfu pops up completions while typing in an Emacs Lisp
  buffer. (Changed 2026-10-07 from "eglot completions": eglot arrives in T-004, whose
  done-when now carries that check; consult-eglot moved to T-004.)
- T-004: eglot on `c++-ts-mode`, clangd given the active preset's build directory
  (D-016), error if the database lacks `-std` (D-011); done when: in the
  reference project `M-.` crosses files, `M-?` lists usages, `eglot-rename` renames
  across files, a clang-tidy warning shows in flymake, and corfu shows clangd
  completions (on TAB / C-M-i since D-020); consult-eglot vendored and
  `consult-eglot-symbols` lists project symbols. Owner check 2026-10-08: usages,
  completion, consult-eglot-symbols, M-. into libraries OK; M-. inside library headers
  and auto-start fixed by D-019; rename works (owner, 2026-10-08, slow before D-026).
  clang-tidy: a `.clang-tidy` finding reaches eglot (toy, 2026-10-08; RMO now has a
  `.clang-tidy`; owner 2026-10-08: findings appear in flymake). Closed with the v0.1
  tag (0017).
- T-008: measure DESIGN 11 budgets (`emacs-init-time`, clangd numbers from S1) after
  T-004; done when: numbers are in DESIGN 11 and each tuning setting cites one. Done
  2026-10-08 (0023): startup, GC and LSP-reply numbers in DESIGN 11, D-038.

## Later
| id | status | size | title | source | what |
|----|--------|------|-------|--------|------|
| T-005 | done 0021 | M | presets build | D-005, D-035 | owner: RMO checked, v0.2.0 |
| T-006 | done 0019 | M | dape debugging | D-031, D-033 | owner: RMO checked, v0.2.0 |
| T-007 | done 0025 | S | `C-c l` map | D-004 | 12 keys, which-key lists them; test |
| T-010 | done 0024 | S | Info manuals | D-039 | `C-h i` lists magit (projectile: none) |
| T-011 | done 0015 | M | cold-header flags | O-5, D-028 | owner: RMO headers clean |
| T-012 | dropped (rejected, D-021) | M | preamble warm-up | S5 | owner ruled out extra open files |
| T-013 | dropped (closed by D-026) | L | ccls + clang-tidy | D-023, D-024 | branch kept, not merged |
| T-014 | done 0014 | M | patched clangd | D-026, D-027 | owner: RMO M-. works (pkgrel 3) |
| T-015 | done (tier 1) | S | treemacs-magit | v0.4 | loaded with treemacs + magit; test |
| T-016 | done 0026 | M | diff-hl | D-042, v0.4 | right fringe, follows magit; test |
| T-017 | done 0026 | M | breadcrumb | D-043, v0.4 | path + function in header; test |
| T-018 | done 0030 | M | Python rides along | D-045, O-19 | mode, pyright, debugpy; tests |
| T-019 | done 0029 | S | header first: 0006, 0007 | D-046, D-047 | S9 run 3: 0.9 s |
| T-020 | done 0041 | S | patch 0008 (review 0031) | D-059 | S9 run 4 unchanged |
| T-021 | done 0034 | M | config starts on macOS | D-050, D-054 | Arch make test 54 / 54 |
| T-022 | done 0035 | M | lldb-preset | D-051, O-22 | Arch session test 3 / 3 |
| T-023 | done 0086 | M | macOS clangd build script | D-052, O-23 | run to `~/opt` 0086, again 0098 |
| T-024 | done 0039 | M | platform defaults files | D-055 | built as T-031 |
| T-025 | done (D-259) | M | Python tools on macOS | owner | servers settled (D-182); debugpy within dape's wait on 2026-12-07 (RESEARCH 5); closed 2026-12-07 (O-129 (c), D-259): a dape patch only when 'Unable to connect' is seen again |
| T-026 | done (D-260) | L | setup wizard (doom doctor) | owner | `RESEARCH_setup_wizard.md` 2026-12-07; ruled 2026-12-07 (O-130 (a) + (c), D-260): T-226, T-227 |
| T-027 | done 0091 | S | load measurements, macOS | owner, O-24 | Mac 0038, Arch 0091 |
| T-028 | done 0037 | S | review debug and presets code | owner | 5 taken, O-25 to rule |
| T-029 | done | M | file watches on macOS | owner, D-054 | RESEARCH doc; O-26 ruled |
| T-030 | done 0040 | M | targets via CMake file API | D-056, O-25 | Arch make test ok |
| T-031 | done 0039 | M | platform defaults files | D-055, T-024 | debugger offered first |
| T-032 | waits on H-7 | S | send the eglot watch report | D-054, O-26 | owner sends the draft; the draft is in H-7 (parked by the owner); status `waits on H-7` since 2026-12-08, as the send is the owner's |
| T-033 | done 0042 | M | patch 0009: re-index flagged shards | D-060 | S9 run 4 unchanged |
| T-034 | done | S | indent-guessing packages | owner | RESEARCH doc; O-28 ruled, D-061 |
| T-035 | done 0043 | M | RET indents by clangd | D-061 | superseded by D-065 |
| T-036 | waits on H-7 | S | send the c++-ts-mode namespace report | D-061 | owner sends the draft; the draft is in H-7 (parked by the owner); status `waits on H-7` since 2026-12-08, as the send is the owner's |
| T-037 | waits on H-7 | S | send the c-ts-mode local style report | owner | owner sends it; the draft is in H-7 (parked by the owner); status `waits on H-7` since 2026-12-08, as the send is the owner's |
| T-038 | done 0044 | S | indentation from plain dir-locals | D-062 | RMO data-only |
| T-039 | waits on H-7 | S | c-ts-mode report: member after blank line | D-062 | owner sends it; the draft is in H-7 (parked by the owner); status `waits on H-7` since 2026-12-08, as the send is the owner's |
| T-040 | done | M | rules: case labels, argument lines | D-065 | 62 lines left |
| T-041 | waits on H-8 | S | send the treemacs follow-mode-off report | D-067 | owner sends it; the report is in H-8 (parked by the owner); status `waits on H-8` since 2026-12-08, as the send is the owner's |
| T-042 | done 0045 | S | warn on a source not in the database | D-068 | probe gap, fixed |
| T-043 | dropped | S | pyright test failed once | none | capture the condition; dropped 2026-12-08: no test runs a real pyright (`test/` holds only mocked server names in `init-go-to-anything-test.el`); ty is the Python server on both machines (`emacs-cpp-default-python-server` in `lisp/defaults-darwin.el` and `lisp/defaults-gnu-linux.el`; D-140, D-182), so the failure cannot recur |
| T-044 | done 0046 | M | patch files for submodules | D-069 | treemacs 0001 first |
| T-045 | done | M | cells, notebooks, Quarto (Python, R) | owner | RESEARCH; O-29 |
| T-046 | done 0047 | M | Python and R cells, ESS | D-072 | owner's RMO check left |
| T-047 | done | S | research: go to anything prompt | owner | RESEARCH; O-30 |
| T-048 | done 0048 | S | spike S11: go to anything costs | D-074 | FAIL in one part |
| T-049 | done 0050 | M | go to anything prompt | D-074 | run 3 PASS, hand check PASS |
| T-051 | done 0049 | S | spike S11 run 2: the whole prompt | D-077 | PASS |
| T-052 | done | S | research: `M-o` narrowed to symbols | owner | RESEARCH 9; O-34 |
| T-053 | waits on H-8 | S | send the consult hidden-sources report | D-079 | owner sends it; the report is in H-8 (parked by the owner); status `waits on H-8` since 2026-12-08, as the send is the owner's |
| T-054 | done 0053 | S | S11 run 4: narrowed, a deal.II project | D-079 | recorded |
| T-055 | done 0052 | S | consult patch 0001: hidden sources | D-079 | stand-in measured |
| T-050 | done | S | research: go to anything speed | owner | RESEARCH 8; O-33 |
| T-056 | done 0054 | S | narrow keys 0.2 s after `<` | D-080 | test, terminal check |
| T-057 | done 0055 | S | `C-c p ?` over projectile's files | D-081 | Mac measured |
| T-058 | waits on H-8 | S | send the projectile find-references report | D-081 | owner sends it; the report is in H-8 (parked by the owner); status `waits on H-8` since 2026-12-08, as the send is the owner's |
| T-059 | done | S | S11 run 5: project symbols among clangd's | O-37 | RESULTS run 5 |
| T-060 | done 0056 | S | `M-o` project symbols, all on `l` | D-082 | toy with clangd |
| T-061 | done 0057 | S | project symbols: cap, encoding, case | D-083 | step-1, toys |
| T-062 | done 0058 | S | one URI matcher for every server | D-085 | clangd, pyright |
| T-063 | done 0059 | S | `< l` lists as `C-c l s` | D-086 | terminal check |
| T-064 | done 0060 | S | `M-o` previews after a pause | D-088 | terminal check |
| T-065 | done 0061 | M | LaTeX: AUCTeX, texlab, `C-c l b` | D-090, D-091 | Mac hand-on |
| T-066 | done 0062 | S | navigation clicks, right-click menu | D-093 | tests, clangd |
| T-067 | done | S | side buttons: back / forward | O-44 (c) | D-138; Mac check H-15 |
| T-068 | done 0063 | S | clang-tidy fixes, clang-move | D-094 | generated project |
| T-069 | done 0066 | L | spike S12: change signature | O-43 (b) | FAIL; to owner |
| T-070 | waits on H-8 | S | send the clang-change-namespace report | D-094 | owner sends it; the report is in H-8 (parked by the owner); status `waits on H-8` since 2026-12-08, as the send is the owner's |
| T-071 | done 0064 | S | yasnippet, collection; `C-c y` | D-095 | tests; Mac hand check |
| T-072 | done 0065 | S | patched clang-change-namespace, `C-c l N` | D-097 | generated |
| T-073 | done 0067 | S | macOS: patched clangd at LLVM 23.1.3 | D-100 | Mac build |
| T-074 | done 0068 | S | LaTeX: `C-c l f` by latexindent | D-101 | tests, real texlab |
| T-075 | done | S | research: clangd path filter for symbols | owner | RESEARCH 13; O-52 |
| T-076 | done | S | research: clangd patch, symlinked paths | owner | RESEARCH 2.8; O-50 |
| T-077 | done 0069 | M | spike S13: symlinked paths | O-50 (c) | PASS Arch and Mac |
| T-078 | done 0070 | S | latexindent: project settings, indent | D-103 | tests, texlab |
| T-079 | dropped | S | send the texlab range formatting report | D-101 | LaTeX left (D-145) |
| T-080 | done 0071 | S | `make test` in a temporary HOME | D-104 | real home unchanged |
| T-120 | done 0095 | S | Python server per platform: ty on Arch | D-140 | 146 tests |
| T-121 | done 0129 | S | ty on the Mac: install and test | D-140 (c), D-180 | tier 1 port written 2026-11-05 (`packaging/macports/devel/ty`, `port lint` clean, ty 0.0.97 runs); installed 2026-11-05 by `make macos-ports` (H-29: `ty @0.0.97_0` active, `/opt/local/bin/ty`; the copy root:wheel, `sources.conf` line in place); measured 2026-11-05 (RESEARCH_python_ty 4c): the switch is O-88; was RESEARCH_python_ty 4b's measurements on the Mac |
| T-122 | done 0096 | S | gaps inside a word; `M-o` matches file names | D-141 | 149 tests |
| T-123 | done 0097 | S | ty return type inference per project | D-142 | 150 tests |
| T-124 | parked | S | ruff: flymake backend, `C-c l f` | D-143 | until ty alone is too slow |
| T-125 | done 0098 | S | fswatch 0005: `Created` once per file (Mac) | D-144 | 150 tests on the Mac |
| T-126 | done 0099 | S | remove R and LaTeX | D-145 | 142 tests on the Mac |
| T-127 | superseded by T-128 (reverted, D-149) | S | unedited buffers follow their files (auto-revert) | D-147 | built 0100; freeze O-78; removed until S20 |
| T-128 | done 0119 | M | one fswatch per project root reverts its buffers | D-147, D-148, D-153 | tier 3 (owner 2026-10-29); S20 PASS on Arch (0101), FAIL on the Mac: VC steps (0102); O-78 (e) ruled (D-153, edge cases D-151, D-152): S20 `fswatch-shown` PASS on the Mac (0103), on Arch 0110 superseded by FAIL (D-166, 0115); eglot's share PASS on the Mac (0104), back-to-back block: queue step waits out the filter (D-156; cause 0106); queue reverts too; the residual is the Mac's on-access scan of the reverts' file opens under clangd's load, O-79 (p) proposed (D-160, 0111); O-79 closed (D-161, 0112): ships with (e) and (p); shape and done when ruled (D-162): `lisp/emacs-cpp-reverter.el` with (e), (p), D-151 (2b), D-152, magit's auto-revert off, auto-revert outside roots, ERT tests, S20 `shipped` on both machines; done when: D-162 (d); built (0113): `make test` passes on the Mac, the tree's root rule corrected with it (D-070); S20 `shipped` PASS on the Mac (3 runs), FAIL on Arch on criterion 3 (0115); `fswatch-shown` FAIL on Arch (D-166): reverts from a queue, O-81 (b): S20 `fswatch-chunked` first (D-167): PASS on Arch (0116) and the Mac (0117); module rewritten (D-168, 0118): `make test` and S20 `shipped` PASS on the Mac and on Arch (0119); D-168 to the owner to confirm |
| T-130 | dropped (D-161) | M | clangd's includer lookup off its main thread (premise refuted 2026-11-03: it runs on the worker thread, `TUScheduler.cpp:871`; O-79 (h) - (j)) | D-156, O-79, 0106 | patch to `packaging/clangd-index-nav`: the `--header-flags-from-index` lookup (D-028) runs where clangd fetches compile commands for its workers, not while the main thread reads a didOpen; tier 2 proposed; done when: S20's eglot run with the patched flags shows no stalled write in the back-to-back pair on the Mac, the Arch package builds and `make test` passes on both |
| T-131 | done 0123 | S | the reverter refreshes a shown buffer before the remaining reverts | D-169, O-82 | tier 2; done when: D-169; built (0122): `make test` and S20 `shipped` PASS on Arch; the Mac PASS (0123) |
| T-132 | done 0125 (S19 FAIL) | L | spike S19: gap trigrams and a third match tier in clangd (O-68 (c)) | D-171, D-172, D-173, O-68 | tier 3, spike first, on a branch from a tag, by a session on Arch; criteria confirmed 2026-11-04 (owner: "Confirm S19, run on Arch"), `spikes/s19-gap-trigrams/RUN.md`: on Arch (D-057), deal.II's library index and RMO's background index, the patched clangd with the new patch against pkgrel 10 (1) found: with the field, `eto` returns deal.II's `Vector` and `cml` RMO's `class_multilevel_experiment`, gap matches ranked below every tier 1 - 2 match for the 12 queries of RESEARCH_go_to_anything 20; (2) unchanged: without the field, code completion and `workspace/symbol` return the same lists as pkgrel 10 for those queries; (3) memory: deal.II's Dex grows at most 20 MB (estimate 8 - 12); (4) build: `Dex::build` for deal.II at most 2.5 s (today 1.08 s); (5) query: each of the 12 queries at most 5 ms per index (today 0.02 - 1.84 ms); (6) `M-o` on RMO in S11's harness: keys within S11's 2 - 30 ms run 2026-11-04 on hp-elitedesk (0124): criteria 1 (deal.II), 2 - 5 PASS, 4 with gap trigrams cached per name, `cml` struck (D-173); criterion 6 waits for O-83 criterion 6 on RMO-drafts (D-174, 0125): FAIL, 16 of 26 keys over twice pkgrel 1 with the field; S19 FAIL; no patch 0014 (D-175) |
| T-135 | waits on H-31 (built 0131 on the Mac; code-span glyphs D-185, MuPDF view D-186, fit to width D-187; Arch left) | S | Markdown: PDF export through pandoc + LaTeX | D-184, O-89 | tier 2; shape DESIGN 12.1; done when PROPOSED 2026-11-07, agreed 2026-11-07 with math-preview deferred (owner: "Defer mathjax, agree otherwise"; T-136): (1) `C-c C-c x` in a Markdown buffer writes `BASE.pdf` beside the file through pandoc and `emacs-cpp-markdown-pdf-engine` and shows it in doc-view, a second run reverts the shown PDF; a pandoc error shows its output and signals; pandoc or the engine missing signals with the install command; (2) `/Library/TeX/texbin` in `defaults-darwin.el`'s `exec-path` list; (3) ERT tests: the pandoc command line built from a file and engine, the missing-tool errors, the PDF export of a two-line file with `$x^2$` (skipped where pandoc or the engine is absent), the key binding; (4) `make test` passes on the Mac; Arch by an H-n item (installs, `make test`) |
| T-136 | parked (owner 2026-11-07) | S | Markdown: math drawn in the buffer by math-preview | D-184, O-89 | DESIGN 12.1's math half: `lib/math-preview` pinned a2ca3c1, `make math-preview` (`npm ci`), `C-c C-x C-p` / `C-c C-x C-u`; needs npm on the Mac (`npm10` port, a system action not yet agreed); done when: written when the owner moves it back |
| T-137 | done 0131 (D-188) | S | `make test` on Arch sometimes exits 141 (SIGPIPE) right after `init-python-debugpy-stops-at-a-breakpoint` | D-058 | found 2026-11-08 (0131): 2 of 3 runs with D-187's change, 1 of 2 on HEAD b2aaa1d without it; done when the cause is found and 5 runs in a row pass. Cause: batch Emacs keeps SIGPIPE's default and dies when a write meets a closed pipe (graphical Emacs ignores it); seen in `init-python-eglot-only-in-projects` (2 of 6 runs alone), a timer writing to ty after ty closed its input. Fixed: the recipe ignores SIGPIPE; 12 of 12 runs of that test, 5 of 5 `make test` |
| T-138 | done 0134 | M | spike S22: pdf-tools 1.3.0 viewer for the Markdown PDF | D-190 | tier 3; plan `spikes/s22-pdf-tools/PLAN.md`; criteria in its RUN.md; PASS on both machines 2026-11-08, criterion 4 amended (D-192); the replacement: T-142 |
| T-139 | done 0132 | S | kept project buffer asked as CLion: load / keep / diff | D-191, D-151 | tier 2; done when agreed 2026-11-08 (owner: "Agree"): (1) a buffer the reverter keeps (unsaved edits, file changed on disk) is asked `l` load the disk version (reverted, edits dropped), `k` keep yours (not asked again until the file changes again; the save still asks), `d` diff (`ediff-current-file`, not asked again); (2) asked when shown in a window of the focused frame: as it becomes shown, as the frame regains focus, or already shown after 1 s idle; (3) one question at a time, none while the minibuffer is active; (4) D-151's message stays for buffers not yet asked; (5) ERT tests: each trigger, each answer, no question during the minibuffer, a second change after `k` asks again; (6) `make test` on Arch; the Mac by an H-n item |
| T-140 | done 0132 (D-197) | S | `init-debug-lldb-preset-builds-stops-and-steps` times out on lldb's `:launch` at times on Arch | D-051 | found 2026-11-08 (0132). Cause confirmed 2026-11-08: lldb-dap looks up debug info at launch through debuginfod (`DEBUGINFOD_URLS` set by Arch's `/etc/profile.d/debuginfod.sh`; lldb's `plugin.symbol-locator.debuginfod.timeout` 0, no limit), and each test run's fresh HOME has no cache; a slow server passes dape's 10 s `:launch` limit. URLs pointing at an address that never answers: 2 of 2 FAIL as at 21:30; unset: 2 of 2 PASS in 4 - 5 s (6 - 7 s with it set). The shipped config meets the same limit on a slow network; the fix is the owner's choice; done when: the ruled fix is built and 5 runs in a row pass. Built (D-197): `make test` 5 of 5 with unreachable URLs |
| T-141 | done 0132 (D-198) | S | lldb's debuginfod lookup capped, so an unreachable server cannot hold lldb-dap's launch | D-197 | owner 2026-11-08: "Run T-141"; done when (the session's reading): with `DEBUGINFOD_URLS` at an address that never answers, the lldb test passes outside `make test` within dape's 60 s, and normal runs pass. Built: 2 of 2 in 39 - 40 s unreachable, 7 and 14 s real; `make test` 168 run, 0 unexpected |
| T-150 | waits on H-39 | S | icon tool bar for the common commands | owner 2026-11-20, D-210, O-92 | tier 2; done when (the session's line from O-92's recommendation, taken with "O-92 (b)"): (1) after startup the tool bar shows six buttons (sidebar, `M-o`, text search, git status, build, debug) and no stock button; (2) each tooltip names its command's key; (3) in a debug session continue, step over / into / out and stop replace Debug, steps greyed out unless stopped, dape not loaded for it; (4) `make test` passes on the Mac, startup measured before and after; (5) Arch: `make test` passes, startup within 0.5 s; (6) the owner has looked at both machines. (1) - (4) done 0140 (197 tests, 2 skipped; startup within the noise); (5), (6) on H-39 |
| T-151 | waits on H-39 | S | tool bar fixes from the adversarial review of 71c6122 | owner 2026-11-22, D-211 | tier 2; done when (the owner's list of review items 1 - 4, 6 - 16 but 5, the session's line): (1) each fix in D-211 has a test, the stale cache test failing without the fix; (2) `make test` passes on the Mac; (3) a graphical start and a daemon with `emacsclient -c` on the Mac show the theme's colour and `ns-appearance`; (4) the owner's look and debug session on both machines (H-39). (1) - (3) done 0141 (204 tests, 2 skipped); (4) on H-39 |
| T-152 | waits on H-55 | M | navigation from the index after the review: loaded shards, own thread, spelled references, no methods, same command (patches 0014 - 0017) | owner 2026-11-22, D-212 | tier 2; done when (the session's line from the owner's "all 'fix' verdicts"): (1) each fix has a ClangdTests test, two checked to fail without their fix; (2) ClangdTests pass on the Mac; (3) the patches apply to the 23.1.5 tarball and give the tested tree; (4) `make test` passes with the built clangd; (5) Arch `makepkg` pkgrel 2 and `make test` (H-55). (1) - (4) done 0142, the Mac installed and checked by hand (owner) (1432 / 1432; 204 tests, 2 skipped); (5) on H-55 |
| T-153 | waits on H-55 | S | header flags from the index: real paths, one wait per header (patch 0018) | owner 2026-11-22, D-214 | tier 2; done when as T-152 (1) - (5); (1) - (4) done 0142, the Mac installed and checked by hand (owner); (5) on H-55 |
| T-154 | waits on H-55 | S | workspace/symbol after the review (patch 0019) and `:limit` with abbreviated qualifiers | owner 2026-11-22, D-213 | tier 2; done when as T-152 (1) - (5), plus the Lisp tests; (1) - (4) done 0142, the Mac installed and checked by hand (owner); (5) on H-55 |
| T-155 | done 0186 | M | clangd: a header whose shard is flagged with errors is retried through a clean source that includes it | D-267 (O-93 (e)), RESEARCH_errored_retry 5; owner 2026-11-22, 2026-12-07 | ruled 2026-12-07; was "gated retry" (O-93 (a), not built); today the loader gives a flagged header the first source that reached it, and if that one never compiles the header stays flagged at every startup (seen in `flagged-control.py`'s run 2); PROPOSED done when: a ClangdTests case (two sources including one header, one never compiles, the header stored flagged) fails before the patch and passes after: after a restart the header's shard is clean and the clean source was the one reindexed; only sources the database lists (D-249); ClangdTests whole on the Mac; a new patch for the pkgrel of T-236; built as patch 0046 of 23.1.7-2 (0186): `FlaggedHeaderRetriedThroughACleanIncluder` (NEW): the sources announced together, the one that never compiles first; after the restart the clean source is reindexed and the header's shard is clean; fails before (neither), passes 20 repeats; ClangdTests 1473 / 1473; `flagged-control.py`'s second session is T-236's check; at the assembly (T-236) `flagged-control.py` ends with 0 flagged headers and 1 flagged TU (`a.cc`, which never compiles); its `common.h` is clean after the first session already (0044), so the retry itself is shown by the case only |
| T-156 | done (D-257) | S | header flags: replace an includer that left the compile database | review 2026-11-22 (header flags 4), D-214 | tier 2; done when proposed with its design; proposed 2026-12-07 with three designs (O-127); ruled 2026-12-07 (O-127 (c), D-257): the limit written in DESIGN 7.4 |
| T-157 | done 0159 (T-203) | M | header flags: refresh a header's command once its includer becomes known | review 2026-11-22 (header flags 5), D-214 | tier 2 or 3 (a reparse trigger: concurrency); done when proposed |
| T-158 | parked | S | workspace/symbol: rank abbreviated qualifiers by how well they match | review 2026-11-22 (workspace symbol 5), D-213 | needs a measurement as S15 first; done when proposed; proposed 2026-12-07 with spike S29 and its criteria (O-128); deferred 2026-12-07 until a loose qualified query ranks badly in use (O-128 (b), D-258); S29 stays written in O-128 |
| T-159 | done 0143 | S | a click on a line number toggles a breakpoint, as CLion's gutter | owner 2026-11-22 (H-39 step 4), D-215 | tier 2; done when (the session's line): a click on the number toggles the clicked line's breakpoint, a click in the text still moves the cursor, tested in batch and in a graphical Emacs on the Mac; `make test` passes. Done 0143 |
| T-160 | done 0144 | S | a project's debug arguments without naming a debugger (`emacs-cpp-debug-args`); a missing gdb refused with its cause | owner 2026-11-22, D-216, O-94 | tier 2; done when (the session's line from O-94 (c)): both presets pass the variable as `:args`, it is safe as a directory-local value, a missing gdb names the project's `dape-command`; tests for each; `make test` passes (a real lldb session on the Mac). Done 0144; the owner's projects on H-41 |
| T-161 | done 0146 | S | navigation from the index: header shards keep their command, checked against the includer's (patch 0020) | owner 2026-11-23, D-217, O-95 (a), S23 | tier 2 (owner 2026-11-23); done when (agreed 2026-11-23): a header's shard stores the indexing TU's command; from a header the index answers only when it equals the includer's current command, else the AST answers (logged); a ClangdTests test for S23's case 3 and a shard without a command; ClangdTests all pass on the Mac; S23 `reproduce` case 3 with `nav` answers right in s2 and s3; pkgrel bumped; Arch install on an H-n. Done 0146 (pkgrel 3); Arch on the H-n with T-162 |
| T-162 | waits on H-55 (Arch) | M | navigation from the index: a reindexed TU rewrites its shard; no answer while the TU is queued (patch 0021) | owner 2026-11-23, D-217, O-95 (d), S23 | tier 2 (owner 2026-11-23); done when (agreed 2026-11-23): first, the queued / indexing state is shown readable from the navigation path without a lock the AST path waits on (else back to the owner); a reindexed TU writes its main file's shard even when only an include changed; the index declines while the TU is queued or being indexed (logged); ClangdTests tests for S23's case 1a; ClangdTests all pass on the Mac; S23 `reproduce` case 1a with `nav` right in s2 and s3; first `M-.` on S8's synthetic project still under 1 s after a restart with nothing changed. Built 0147 (patch 0021 pending, not in the PKGBUILD): all met but the last on the Mac (1.10 - 1.19 s, pkgrel 2 0.32 - 0.74 s); D-218: the 1 s binds on Arch (H-n), 0021 in the PKGBUILD (pkgrel 4) |
| T-163 | done by ruling | S | navigation from the index: the startup staleness check before the first answer, under 1 s | 0147 (T-162's last criterion), O-96 | D-218: binds on Arch only; the Mac's 1.10 - 1.19 s recorded; the Arch measurement is T-162's |
| T-164 | done 0149 | M | navigation from the index: every TU including a stale file marked and reindexed, not only its first (patch 0022) | 0147, O-96 (e), D-218, S24 (0148), O-97 (a), D-219 | tier 2; done when (O-97's line, ruled with (a) 2026-11-23): `loadProject` queues and marks every TU reached backwards from a stale file; a ClangdTests test with three includers (fails without); ClangdTests all pass on the Mac; S24 `many.py correct` right in s3 for all three TUs; an unchanged restart queues 0 TUs. Done 0149 (patch 0022, pkgrel 5); Arch on H-55 |
| T-165 | done 0176 | S | warn at startup when a Customize-saved `default` face sets its own colours | owner 2026-11-30, D-220 | tier 2; done when PROPOSED 2026-11-30, owner agrees: (1) after `custom.el` loads, a `user` spec for `default` with `:background`, `:foreground` or `:inverse-video` gives one `display-warning` at `:warning` naming `custom-file`, the attributes and the fix; (2) no warning when the spec sets only font attributes or there is none; (3) ERT tests for (1) and (2) with a temporary `custom-file`; (4) `make test` passes on the Mac; met 2026-12-07: `emacs-cpp-ui-check-default-face` (`lisp/init-ui.el`), called in `init.el` after `custom.el`; tests `init-ui-default-face-colours-warned`, `init-ui-default-face-font-only-not-warned`; `make test` on the Mac 242 tests, 0 unexpected, 2 skipped |
| T-166 | waits on H-43 | M | S25: per-key input latency, eglot on and off | owner 2026-12-03 ("Verify input lag, especially in eglot mode with C++ files") | tier 3 measurement; done when: RESULTS.md with a verdict on the Mac and on Arch (binding, D-057). Mac: FAIL criterion 1 (0150): first hover reply, garbage collection; criterion 2 PASS; graphical runs not judged |
| T-167 | waits on H-43 | S | typing: `gc-cons-threshold` 32 MB after startup, hover's packages loaded ahead | S25 (0150), O-98 (e), D-221 | tier 2 (0151); done when (O-98 (e)): S25 `tty-idle` with no key over 100 ms and insert p99 <= 50 ms in three runs of three, on the Mac (done: p99 27.3 - 30.4 ms, max 67.8 ms) and on Arch (H-43); startup within D-057's budget on Arch (H-43); `make test` passes (209 tests, 2 skipped, the Mac) |
| T-168 | done 0182 | M | tests beyond the whole CTest suite: the option O-90's ruling picks | owner 2026-11-12, O-90, RESEARCH_test_runner | row written at the standard's 2.21.0 upgrade, so `make progress` covers O-90; O-90 reviewed 2026-12-03 (RESEARCH_test_runner 8): RMO's tests use no framework, so it now recommends (e), CTest-level commands (one test by name, the current file's tests, rerun failed, debug one test under dape), superseding (d); done when: written with the ruling; ruled 2026-12-07 (O-90 (e), D-261); tier 2; PROPOSED done when: a DESIGN section; commands under `C-c p`: run one test picked from `ctest --show-only=json-v1` (`ctest -R '^NAME$' --output-on-failure` in a compilation buffer), the current file's tests (its target from the file API), `ctest --rerun-failed`, debug one test under dape with its command, arguments and working directory; ERT tests with a stub CTest project; RMO checked by hand on the Mac; a journal entry; DESIGN 8.1 written 2026-12-07 (keys `C-c p c n`, `c f`, `c F`; debug on `C-x C-a C-t`); built 2026-12-07 (0182): the RMO hand check found two faults, fixed in it (`--rerun-failed` without a failure record runs every test; CMake's `/tmp` path for `/private/tmp` kept the debug build from its target) |
| T-169 | done 0196 | S | `docs-check` green again: the standard's check 21 reads "Xeon W-2145" as a walkthrough id | owner 2026-12-03, D-223 | the handoff (rewritten 2026-12-05, D-226) also asks for `tr` under `LC_ALL=C`, a portable stamp edit in `make upgrade`, the awk fix, the case-insensitive build-file count and renamed paths in `commit-msg.sh`; done when: the standard's fix is installed with `make upgrade`, `make docs-check` passes with the CPU's name unchanged, D-223 marked superseded; 2026-12-08: still fails at 2.24.0 (a scratch copy with the awk lines parenthesized), the handoff rewritten (D-270); 2026-12-08: the standard's 2.24.0.1 installed with `make upgrade` (D-281), `[checks] not_ids = ["W-2145"]` in `standard.toml`, `make docs-check` ends `check: ok` with the CPU's name unchanged, D-223 marked superseded |
| T-170 | done 0171 | S | `build-macos.sh` removes the tree and tarball of the LLVM version it replaces | D-222, rule 35 | today it removes only the pinned version's tree, so a pin change leaves the old one (2.6 GB plus 175 MB each); makepkg's `src/` on Arch to be checked the same way; done when: after a pin change and a build, `make leftovers-check` passes; a test or a dry-run shows the removal names only `packaging/clangd-index-nav` paths; built 2026-12-07 (0171): `others` lists other versions' trees, tarballs and a `build-tests` configured from one; `--dry-run` names them; a stand-in 23.1.4 removed by a real run, `make leftovers-check` then none; Arch's makepkg part split to T-220 |
| T-172 | done 0153 (D-224) | M | an agent's review as Flymake diagnostics (`C-c l R`) | owner 2026-12-03, D-224, DESIGN 12.2 | tier 2 (owner); shape in DESIGN 12.2; built 2026-12-03 (0153): 218 tests on the Mac, the real run 6 findings, 368 s, 1.53 USD, all six fixed; done when PROPOSED 2026-12-03, agreed 2026-12-03 (owner: "Agree as proposed"): (1) `C-c l R` in a project with changes reviews `git diff HEAD` (`C-u`: against a revision read) through `claude -p` with read-only tools, no MCP server and the JSON schema, the diff on stdin; the echo area says when it starts and, at the end, the findings, stale and outside counts and the cost; (2) the findings are Flymake diagnostics with origin `claude-review` and their severity's type, at the line whose text matches the anchor, in eglot-managed buffers too; files not visited listed by `C-c l e`; `M-g f` and `next-error` reach them; a stale finding is not shown and is counted; (3) no program, a non-zero exit, output that is not JSON, `is_error` or no `structured_output` stop with an error and show `*emacs-cpp-review*`; refused tool calls are a warning naming them; (4) `M-x emacs-cpp-review-clear` removes them; (5) ERT tests with a fake program cover (1) - (4), `make test` passes on the Mac; (6) one real review of this repository on the Mac, run by the session, lists its findings in `C-c l e` and jumps to one; (7) MANUAL and README name the command, the cost and the dependency |
| T-171 | done (tier 1, no journal entry) | S | spike runs leave clangd's preamble files in TMPDIR | D-222, rule 35 | S25's `run.sh` / `repeat.sh` (and the other spikes that start eglot) end Emacs while clangd runs; 44 files, 5.3 GB on the Mac on 2026-12-03; each run gets its own TMPDIR, removed at exit, as `make test` (D-222); done when: an S25 run leaves no `preamble-*` in the system TMPDIR (listing before and after); fixed 2026-12-07: S25's `s25.py` gives Emacs and clangd `s25-work/tmp/` as TMPDIR, emptied of `preamble-*` at each start; `spikes/s23-index-freshness/reproduce/lsp.py` (also the driver of later probes) a `tmp/` beside the log; a 60-key `tty-idle` run: 39 `preamble-*` in the system TMPDIR before and after, none new; the killed clangd's 168 MB preamble in `s25-work/tmp/`, removed at the next run |
| T-173 | done 0196 | S | llm_vibecoding_standard 2.21.0 -> 2.24.0 (or the release with the handoff's fixes) | owner 2026-12-05 ("Update standard to 2.23"), D-226 | held 2026-12-05 (D-226): 2.23.0's checker does not compile under macOS awk; the upgrade handoff's steps 1 - 15 from a clone of v2.23.0 (the local checkout is at 2.15.1); `standard.toml` takes the Makefile's `STANDARD_WIDTH`; done when: `head -3 CLAUDE.md` shows v2.23.0, `make docs-check` passes but for D-223's one id, `make settings` shows the width 92, `make progress` lists no unread status; retargeted 2026-12-08 (owner: "Update llm_standard to latest version", D-270): 2.24.0 is the latest, its checker 2.23.0's unchanged (`awk: syntax error at source line 114` on the Mac), the six asks reproduced at 2.24.0; the handoff rewritten 2026-12-08; done when as above with the version the fix ships in; 2026-12-08 (owner: "Apply standard handoff next", D-281): 2.24.0.1, the standard's local release with the six asks; `head -3 CLAUDE.md` shows v2.24.0.1, `make docs-check` passes, `make settings` shows `docs.width = 92`, `make progress` lists no unread status |
| T-174 | done 0154 (D-225) | M | every submodule at the tip of the branch it tracks | owner 2026-12-05 ("update submodules to latest revisions"), D-006, D-225 | tier 2 proposed; 24 of 33 behind on 2026-12-05 (diff-hl 207 commits, projectile 124, magit 90, org-journal 50, markdown-mode 31, with-editor 27, embark 23), none bumped since set-up; done when: every submodule at its tip or held at its old pin with a row; the 6 package patches apply (rebased where needed); `make packages` clean; `make test` passes on the Mac with no test lost (218 before); the Mac's startup median reported against before; every finding of the packages' API review fixed or a row; Arch on an owner item |
| T-175 | done 0156 | M | multi-agent review of the patched clangd and of the config, folded in | owner 2026-12-05 ("Multi-agent review of clangd and emacs-cpp") | six read-only agents: clangd navigation, header flags and background index, workspace/symbol, the Lisp in two halves, the upstream changes of the bumped packages against what the config uses; owner 2026-12-05: tier-1 fixes now, the rest rows; done when: each finding CONFIRMED or REFUTED with evidence, tier-1 fixes committed with tests, every other confirmed finding a row, a journal entry with taken / not taken |
| T-176 | done 0155 | M | spike S26: `M-.` and `M-?` on virtual methods, patched against stock clangd | owner 2026-12-05 ("Performance on M-. / M-? for virtual functions"), D-212 | measurement only (owner 2026-12-05: measure, propose); patch 0016 leaves references of methods to the parse; done when: S26 RESULTS.md gives per site the first and repeated times and the answering path, three runs per clangd, on a copy of RMO-drafts on the Mac; a slow path gets an O-n with options |
| T-177 | done 0180 | M | the clangd pin from LLVM 23.1.5 to 23.1.7 | owner 2026-12-05 (kept 23.1.5 this session), D-207 | 23.1.6 and 23.1.7 released (`git ls-remote`, 2026-12-05); rebase the 22 patches, ClangdTests, rebuild on the Mac, Arch on an owner item; done when: proposed with a plan; proposed 2026-12-07: all 28 patches apply to 23.1.7 with no offset or fuzz (checked in scratch, the tarball's sha256 against GitHub's digest); clangd changed in two files (C++20 module exports indexed); the plan and its timing in O-118; ruled 2026-12-07 (O-118 (b), D-248): in the pkgrel with the fixes ruled that day ; moved 2026-12-07: `pkgver=23.1.7`, `pkgrel=1`, built on the Mac (14 min 46 s), ClangdTests 1448 / 1448, `make test` 245 (2 skipped); the installs with the pkgrel's fixes (D-248) |
| T-204 | done 0157 | M | spike S27: a header opened first gets its includer's command once the shards load, and its shard keeps that includer's command | D-228, O-100, S26 (0155) | tier 3 (D-228); a prototype on top of patches 0001 - 0022 in a scratch build, never promoted (T-203 and T-183 write the patches fresh); on S26's copy of RMO-drafts; criteria agreed with the plan before the run; done when: S27 RESULTS.md with PASS or FAIL |
| T-203 | done 0159 | M | a header opened first gets its includer's command once the shards load | S26 (0155), O-100, D-228, T-183 | on RMO-drafts both clangds parse a header opened first with a command guessed from fmt's sources for the session, and `M-?` in `metric.h` answers only the declaration; the patched clangd's 5 s wait ends before 4246 shards load; ruled O-100 (c) with a spike first (D-228); S27 FAIL on the index, PASS on the command (0157); ruled O-101 (a) (D-230): the reparse alone, tier 2; done when (agreed 2026-12-05, owner: "Agree as proposed"): a patch written fresh (not the prototype) parses an open file again once the index's includers are known, only when its command changes; ClangdTests: a header opened before the shards load gets its includer's command, a source opened first is not parsed again; S27's H1 site on RMO gives the 11 references in three runs on the Mac; `make test` passes; pkgrel bumped, built in `~/opt` on the Mac; Arch on an owner item; built: patch 0023, pkgrel 6, the Mac's three H1 runs right at 22.7 - 22.9 s (0159); Arch on H-55 |
| T-202 | done 0173 | S | why the patched clangd's first `M-?` on a method comes 0.15 - 2.5 s after stock's | S26 (0155), O-99, D-227 | in all six S26 pairs on RMO the patched answer (the parse path) came later; one logged probe: the same 94 MB preamble built in 10.55 s (patched) and 6.44 s (stock) inside a session, while `clangd --check` builds it equally fast (14.0 - 15.0 s against 14.7 - 15.2 s); three patched queries also fell from the index to the parse after 9.3 - 10.9 s; done when: the cause named from clangd's logs of three paired sessions, or ruled out as noise; 2026-12-07 (T-205, 12 sessions): not reproduced: the patched, the unpatched 23.1.5 and stock answer within 0.6 s of each other, every preamble 2.5 - 3.1 s (6.6 - 10.1 s on 2026-12-05; the change UNVERIFIED); left: the patched binary loads its shards 0.4 - 0.7 s after the unpatched one |
| T-206 | done 0157 | M | spike S28: method references from the index with overrides through its relations | D-229, O-99 (a), S26 (0155) | tier 3; first: RMO's shards (S26's copy) hold `OverriddenBy` relations for `MetricBase::inner` and its overrides (a shard reader or `textDocument/implementation`); then S28's criteria to the owner; done when: the relations step recorded and the criteria proposed (the prototype is a later row) |
| T-207 | done (D-233) | S | breadcrumb: a cancelled Imenu scan is never retried | owner H-46 2026-12-05, D-043 | in the owner's Emacs `metric.h`'s header line held only the file's path; read: breadcrumb's idle timer binds `non-essential`, eglot's `eglot-imenu` asks with `:cancel-on-input non-essential`, jsonrpc waits with `(sit-for 30 t)`, so a key during clangd's parse (5 - 19 s for a header on RMO) cancels the scan, and breadcrumb, having recorded the buffer's tick, asks again only after a change; the same code before the bump (a probe at bcf7f1d and 194f206 shows the crumbs when no key comes); the owner's case confirmed (H-46, 2026-12-05: no names until a space and `C-/`); fix options O-104; done when: confirmed by H-46 and a fix proposed with options (a breadcrumb patch file, D-069) |
| T-205 | done 0173 | M | an unpatched clangd of the pinned LLVM as a control for T-202 | T-202, S26 (0155), D-227 | T-202 narrowed the patched clangd's later first `M-?` to the background index's startup (patches 0009, 0010, 0022 unconditional, or 23.1.5 against stock's 23.1.6), not the navigation patches or the compiler; build LLVM's clangd at the pin without patches in a scratch directory (cheapest beside T-177's rebuild), run `t202.sh` with it as a fourth configuration; done when: the gap placed in the patches or the LLVM version, the build's disk measured and removed; 2026-12-07: placed in neither (the gap did not come back, table in S26's RESULTS); the build 3439452 KB (`du -sk`) left in the session's scratch directory, cleared at restart; a partial first `M-?` found: T-221 |
| T-208 | done (D-180; tier 1, no journal entry) | S | ty 1.2.0 on the Mac: the local port installed and tested | owner 2026-12-05 ("Update ty to 1.2.0"), D-180, D-181 | tier 1; the port bumped 0.0.97 -> 1.2.0 (checksums against the release's `.sha256`); before the install: eglot starts 1.2.0 from the release binary first on PATH (`serverInfo` `1.2.0 (540d14e83 2026-12-04)`) and the 26 Python tests pass; changelog 0.0.98 - 1.2.0: breaking changes are rule renames and splits only, `analysis.return-type-inference` (D-142) and `environment.extra-paths` documented as before; Arch's `extra/ty` is 1.2.0-1 (2026-12-05); done when: after H-47 `/opt/local/bin/ty --version` reports 1.2.0 and `make test` passes on the Mac; 2026-12-07: H-47 done, `/opt/local/bin/ty --version` `ty 1.2.0 (540d14e83 2026-12-04)`, `port installed ty` shows 1.2.0 active (0.0.97 inactive, 13 MB); `/opt/local/bin/ty` the only `ty` on PATH; `make test` 229 tests, 0 unexpected, 2 skipped (97 s) |
| T-209 | done 0160 | M | spike S28: the prototype and three runs | D-229, O-99 (a), T-206 (0157) | tier 3; criteria agreed (O-102 (a), D-231) in `spikes/s28-method-refs/RUN.md`; a prototype in a scratch build on top of patches 0001 - 0022, never promoted; done when: RESULTS.md with the criteria judged in three runs on the Mac and a verdict |
| T-210 | done 0158 | S | a sign while clangd's parse of the shown file is not done | owner 2026-12-05 (O-101 reply), D-230, O-103 | tier 2 (D-232, DESIGN 7.3); clangd's `textDocument/clangd.fileStatus` asked for in the initialization options and shown in the mode line; done when (agreed with the plan of 2026-12-05 (3)): clangd started by the config is asked for its file status; a C++ buffer's eglot mode-line part shows `parsing` while clangd's last state for its file is not "idle" and nothing extra at "idle"; ERT tests for the contact, the handler and the mode line; a batch run on S27's copy of RMO-drafts shows `parsing` during `metric.h`'s parse and not after; `make test` passes |
| T-211 | done (D-233) | S | breadcrumb: a scan that leaves no Imenu index is asked again | D-233, O-104, T-207 | a patch file (D-069) to `bc--ipath-alist`, `patches/breadcrumb/0001-*`; test `init-cpp-breadcrumb-asks-again-after-a-scan-without-index` (fails on the original: no second scan armed); done when (agreed with the plan of 2026-12-05 (3)): a scan that leaves no index is asked again at the next idle time; the test sees the names on the second scan; `make packages` applies the patch (7 patches in force); `make test` passes (223 tests, 0 unexpected, 2 skipped) |
| T-212 | done 0161 | M | index navigation: a source's shard written by a clangd with another resource directory never answers and is not reindexed | S28 finding 1 (0160), D-212 (patch 0017), D-235 | tier 2, ruled (b) (D-235, DESIGN 7.5): patch 0024; the stored command keeps clangd's `-resource-dir` and on the Mac `-isysroot` with the SDK's versioned path; done when (agreed 2026-12-05, owner: "Agree as proposed"): a patch written fresh reindexes at startup every TU whose stored command differs from its current command and rewrites its headers' shards with that command; ClangdTests: a TU indexed with one command and loaded with another is reindexed, its shard and its header's carry the new command, a TU with the same command is not reindexed; on the Mac, S28's V1 site on S27's copy (shards written by another clangd) answers from the index in the session after the reindex; `make test` passes; a new pkgrel built in `~/opt`; Arch on an owner item |
| T-213 | done 0163 | M | clangd patch 0025: references of methods from the index with their overrides and overridden methods | S28 (0160), O-105, D-229, D-234 | tier 2, ruled O-105 (a) (D-234, DESIGN 7.6): written fresh from S28's pattern (`spikes/s28-method-refs/prototype.diff`), superseding D-212 (4), after T-212; done when (agreed 2026-12-05, owner: "Agree as proposed"): a patch written fresh (not the prototype) answers `M-?` on an instance method, destructor or conversion function from the index as stock's `findReferences` gathers them (own references, direct overrides' declarations and definitions, overridden methods' references recursively); ClangdTests: an override's, a base method's and a non-virtual method's references from the index equal the parse's; ClangdTests whole; S28's sites with the installed clangd: criteria 1 - 3 in three runs on the Mac; `make test` passes; a new pkgrel built in `~/opt`; Arch on an owner item; built (0162): patch 0025, pkgrel 8 in `~/opt`; criteria 1 and 3 in all 20 sessions, criterion 2 only where the shards load within about 4 s (5 of 13 runs): T-214; with pkgrel 9 (patch 0026, T-214) criteria 1 - 3 in all 15 sessions, V1 and C1 from the index 1.01 - 1.29 s after the shards load (0163) |
| T-214 | done 0163 | S | navigation from the index: the wait for the stored shards without a time limit (patch 0026) | T-213's check (0162), D-212 (1), O-106, D-236 | tier 2, ruled O-106 (d) (D-236, DESIGN 7.7); found: patch 0014's 5 s wait passes before RMO's shards load and the stale check ends on the Mac (S28's V1 and C1 from the index when the shards load in 2.40 - 3.82 s, from the parse when 4.22 - 5.50 s; the check after "serving version 1" takes 0.97 - 1.08 s); done when (agreed 2026-12-06, owner: "agree to done when"): a new patch 0026: navigation from the index waits for the stored shards with no time limit, the wait ending when they are loaded and checked, the parse has answered, the request is cancelled or the server stops; the compile database's wait checks the same conditions every 100 ms; ClangdTests: the wait ends in each of those four cases; ClangdTests whole; pkgrel 9 built to `~/opt`; S28's V1 and C1 sites, three cold runs on the Mac: stock's locations, from the index in every run where the load and check end before the parse; `make test` passes; H-55 moved to pkgrel 9; built (0163): patch 0026, pkgrel 9 in `~/opt`; ClangdTests 1441 / 1441; V1 and C1 from the index with stock's locations in all 12 sessions (one at 5721 ms, past the old 5 s); `make test` passes; Arch on H-55 |
| T-215 | done 0164 | S | clangd's wait for a header's includer (`includerOf`, a fixed 5 s, patches 0006, 0018) measured on RMO, options proposed | D-236 (DESIGN 7.7 "Left"), owner 2026-12-06 ("measure header-flags wait"), D-214, D-230 | a measured result, no code shipped; the same kind of fixed number as T-214's wait, its compile database wait unstoppable; done when (the session's, the owner asked to measure): on the Mac with pkgrel 9, `metric.h` opened first in RMO's indexed copy: from clangd's log the time to the includer known or the guess, whether the 5 s passed, the guessed parse's time and diagnostics, the time to the parse with the includer's command; the same with the wait at 0 s and at 60 s (scratch builds of the test build, three rounds interleaved); options with their case against put to the owner as an O-n; measured (0164): the 5 s ran out in all 7 sessions, 0 diagnostics at 20.2 - 22.0 s; wait 0 s: 17.7 - 21.8 s; wait 60 s: 25.6 - 29.9 s (an idle clangd loads slower: file opens about 4 times slower on an idle Mac); O-107 to the owner; with G DATA's on-access scan paused (owner, 2026-12-06): the includer known at 0.65 s, 0 diagnostics at 2.7 - 2.8 s in every variant, the 4247 shard files read in 0.08 - 0.50 s (8.5 - 9.1 s with it on); ruled O-107 (a) (D-237): T-216 |
| T-216 | done 0167 | S | clangd: a header's includer waited for without a time limit (patch 0027) | O-108 (d), D-238, T-215 (0164), D-230, D-236 | tier 2, DESIGN 7.8; first proposed as no wait (D-237, superseded); done when (agreed 2026-12-06, owner: "Agree on done-when for T-216 and T-217"; `~/opt` reads `build-macos.sh`'s prefix since D-240): a new patch 0027: `IncluderFromIndexCDB::getCompileCommand` waits without a deadline, the wait ending when the stored shards are loaded (the includer's command, else the guess) or clangd stops; its compile database wait in 100 ms steps that ask the same; patch 0023's reparse unchanged; ClangdTests: a header asked while a load is held at a gate past 5 s gets its includer's command when the gate opens, a stop ends the wait in under 1 s, a header no indexed source includes gets the guess once the load ends; ClangdTests whole; pkgrel 10 built to `~/opt`; `metric.h` opened first on RMO's copy, three sessions on the Mac: no guessed parse in clangd's log, 0 diagnostics after the first parse; `make test` passes; H-55 moved to pkgrel 10; built (0167): patch 0027, pkgrel 10 in `src/install`; ClangdTests 1442 / 1442; three header-first sessions on RMO's copy: the includer after 7.45 - 11.20 s, one parse with its command, 0 diagnostics at 11.3 - 15.0 s (pkgrel 9: 19 - 21 s); `make test` passes; Arch on H-55 |
| T-217 | done 0168 | S | clangd and the mode line: `waiting` while a header waits for its includer, `guessed` while its parse used a guessed command (patch 0028) | owner 2026-12-06 ("can this be indicated visually in the emacs mode bar?", "T-217 OK"), O-108 (d), D-238, D-232 | tier 2 (a clangd patch, D-069, and `lisp/init-lsp.el`), DESIGN 7.3, 7.8; done when (agreed 2026-12-06, owner: "Agree on done-when for T-216 and T-217"): a new patch 0028: clangd's file status says "waiting for the index" while a header waits for its includer (today nothing is sent before the file is queued) and names the borrowed file while a header's last parse used a guessed command; D-232's mode-line part shows `waiting` or `guessed` in the `warning` face, clangd's state in its tooltip; ClangdTests: both states; `make test`: the mode-line part for each state from a faked status; on RMO's copy a header no indexed source includes shows `guessed` with the borrowed file; built in T-216's pkgrel or the next; `make test` passes; H-55 moved to it; built (0168): patch 0028, pkgrel 11 in `src/install`, `lisp/init-lsp.el`; ClangdTests 1444 / 1444; on RMO's copy `metric.h` showed `waiting` 0.90 - 12.20 s, then `parsing`, then nothing; a header no source includes showed `waiting`, then `guessed` with `fmt/src/os.cc` in the tooltip (two sessions); `make test` 229 tests, 0 unexpected, 2 skipped; Arch on H-55 |
| T-218 | done 0165 | S | G DATA's scan on clangd: the patched clangd from a scanned copy against the excluded `~/opt/clangd-index-nav` | owner 2026-12-06 ("Turn clangd-index-nav into a macport ...?", "O-109 (b)"), O-109, D-239, D-052 | a measured result, no code shipped; done when (the session's, D-239's method): with pkgrel 9, `~/opt/clangd-index-nav` (excluded) against a copy in the session's scratch directory (scanned), ten rounds interleaved, the copy fresh before round 1 (reported apart): from a small LSP driver, clangd's start to its `initialize` reply and a one-file source's first diagnostics (it includes standard headers, so the parse opens the compiler's own headers); median and slowest per variant; the numbers to the owner, who drops the exclusion or not; disk measured; measured (0165): scanned, first diagnostics median 1.183 s against 0.982 s (slower in 16 of 20 rounds, by a median 0.175 s), a start 81 against 52 ms, the first start after an install 1.04 s: O-110 to the owner |
| T-219 | done 0166 | S | the Mac's patched clangd in `/opt/clangd-index-nav`, copied by `make clangd-install` | O-110 (d), D-240, T-218 (0165), D-052 | tier 2, DESIGN 7.9; done when (agreed 2026-12-06 with the session's plan): `build-macos.sh` installs to `packaging/clangd-index-nav/src/install` by default (git-ignored, under the excluded `~/source/repos`); a new `make clangd-install` (macOS) says what it copies where, asks y/N, then runs a new `packaging/clangd-index-nav/install-macos.sh` with `sudo`: copies that build to `/opt/clangd-index-nav` (root:wheel, 755), beside the old one first, then swapped in whole, the old one removed; refuses a build missing `bin/clangd`, `bin/clangd-indexer`, `lib/clang/*/include` or the patched flags, leaving the installed one; non-root only with an explicit `--dest` (tests); on Linux the target names `make clangd MAKEPKG_FLAGS=-si`; `/opt/clangd-index-nav` the default on both systems in `scripts/build-library-index.sh` and `init-cpp-test--patched-clangd`; tests in `test/build-clangd-test.el`: an install into a temporary folder, a second install replaces the first and leaves nothing beside it, a build missing a file stops with the reason and leaves the installed one; README updated; `make test` passes; owner item H-48: `make clangd-install`, `emacs-cpp-clangd-program` set to `/opt/clangd-index-nav/bin/clangd`, G DATA's exclusion moved to `/opt/clangd-index-nav`, `~/opt/clangd-index-nav` removed; built (0166): `make clangd-install`, `install-macos.sh` and four tests; `make test` 228 tests, 0 unexpected, 2 skipped with the build in `src/install`; the owner installed it on 2026-12-07 (H-48: pkgrel 11 in `/opt`, root's; G DATA's exclusion moved; the `~/opt` copy removed) |
| T-220 | waits on H-55 (built 2026-12-07, tier 1, no journal entry; the Arch run in H-55) | S | `make clangd` on Arch removes the trees and tarballs of other LLVM versions | T-170 (0171), D-222, rule 35 | `makepkg` extracts into `packaging/clangd-index-nav/src/` and downloads the tarball next to the PKGBUILD, as `build-macos.sh` does; after a pin change both old copies stay (read, not run on Arch); done when: after a pin change on Arch `make clangd` leaves `make leftovers-check` passing, and a test shows the removal names only that directory's paths; built 2026-12-07: `packaging/clangd-index-nav/others.sh` (NEW) lists or removes other versions' trees, tarballs, makepkg's links to them, package archives of another pkgver-pkgrel, and `src/build` / `src/build-tests` when configured from another tree (cmake refuses such a build directory: tried with cmake 3.31 on the Mac); `build-arch.sh` (NEW) runs `makepkg --verifysource`, then the removal, then makepkg with MAKEPKG_FLAGS, and `make clangd` runs it on Linux; build-macos.sh uses others.sh; ERT on stub layouts (the leftovers check fails before and passes after, a tarball outside stays, a failed check removes nothing) |
| T-221 | done 0180 | S | a first `M-?` answered before the stored shards load lists only the open file's references | T-205 (0173), D-236 | on RMO (S26's copy, the Mac) 4 of 12 first `M-?` on V1 gave 1 location of 11: the parse was done (2.5 - 3.1 s) before the shards loaded (0.7 - 2.9 s, or later); stock, the patched binary with and without its flags; patch 0026's wait ends at the parse's answer (D-236); done when: ruled (O-122) and, if changed, a ClangdTests case that fails today; ruled 2026-12-07 (O-122 (a) + (c), D-252): this row the hold, T-225 the shard load; for the next pkgrel (D-248); built as patch 0040 of 23.1.7-1 (0180): RMO V1 `M-?` 11 of 11 in 12 of 12 sessions (stock 1 of 11 in 5, the patched binary without flags in 2), first answer median 3.5 s against 2.8 - 2.9 s; ClangdTests 1466 / 1466 |
| T-222 | done 0180 | S | `M-?` on a destructor's name after `~` lists the class's references from the index | T-189 (0174), D-212 | with the cursor on `Base` in `b.~Base()` or on `Derived` in `Derived::~Derived()` the index path answers the class's references; the parse answers the destructor's and its overrides' (ClangdTests `DestructorNameAnswersTheDestructorsReferences`, `next/T-222-test.patch`); on `~` itself the index declines; `M-.` there UNVERIFIED; done when: ruled (O-126) and the case passes; ruled 2026-12-07 (O-126 (b), D-256); for the next pkgrel (D-248) ; built as patch 0034 of 23.1.7-1 (0180): the case passes, definitions declined too; ClangdTests 1459 / 1459 |
| T-178 | done 0180 | S | workspace symbol: a query `~Vector` or `Holder<` finds nothing since patch 0019 | review 2026-12-05 (0156), D-213 | patch 0019's `identifierOf` drops `~` and `<...>` from the name but not from the query, so with mid-word matches (a query of 3 or more characters) a destructor or a written template argument never matches (a live probe); the first tier's order changed with it (`~Vector` scored at its full length), against 0013's claim; a fix is a new patch (D-069), tier 2; done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0170): `packaging/clangd-index-nav/next/T-178-test.patch` fails on pkgrel 11 (`~Vector` and `Holder<Vec` find nothing with mid-word matches on, one result each without); options in O-113; ruled 2026-12-07 (O-113 (a), D-243); for the next pkgrel (D-248) ; built as patch 0031 of 23.1.7-1 (0180): ClangdTests 1456 / 1456; an operator query holding `<` ("tor<<") lost its mid-word match, asked at the plan's end; operators kept as built (O-132 (a), D-264) |
| T-179 | done 0180 | M | navigation from the index: a header opened directly answers from a stale shard after a header it includes changed | review 2026-12-05 (0156), D-217 | patches 0020, 0021 check a header shard's own file and command, not the headers it includes: `f(long)` changed to `f(int)` in an included header, the unchanged header still answers the old target, with no time limit and across sessions (tested on a probe project); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0170): `packaging/clangd-index-nav/next/T-179-test.patch` fails on pkgrel 11 (mid.h's shard still names `f(long)` after the reindex); options in O-114; O-114: (a) and (b) measured first (D-244) ; measured (T-223, 0179), O-114 asked again; ruled 2026-12-07 (O-114 (a), D-262): rewritten at the reindex, in 23.1.7-1 (D-248); built as patch 0043 (0180): the next/ case and a rewritten-once case pass, ClangdTests whole |
| T-180 | done 0180 | M | navigation from the index: a draft back at the stored content answers the last parse's lines | review 2026-12-05 (0156), D-026 | patches 0001, 0002 answer from the shard when the draft equals the stored file, but the dynamic index holds the last parsed draft and the merge prefers it: after an undo or a checkout back, wrong lines (tested); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0170): `packaging/clangd-index-nav/next/T-180-test.patch` fails on pkgrel 11 (the definition at the previous draft's line 3, the file's is line 2); options in O-115; ruled 2026-12-07 (O-115 (b), D-245); for the next pkgrel (D-248); built as patch 0036 of 23.1.7-1 (0180): `next/T-180-test.patch` replaced by a server case with the dynamic index on; ClangdTests 1461 / 1461 |
| T-181 | done 0180 | S | navigation from the index: a constructor call answers the class and the constructor, and extra references | review 2026-12-05 (0156), D-212 | patches 0003, 0015: on `Abc(1)`, `new Abc`, `Abc{}` the index path returns two targets where stock returns one, and references gain unspelled ones (a variable's name, `make_unique`), also after startup (tested); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0170): `packaging/clangd-index-nav/next/T-181-test.patch` fails on pkgrel 11 (two targets at `Abc(1)`, `new Abc`, `Abc{}` where the parse gives the class alone); options in O-116; ruled 2026-12-07 (O-116 (a), D-246); for the next pkgrel (D-248) ; built as patch 0035 of 23.1.7-1 (0180): four forms match the parse (`Abc a(1)` added); ClangdTests 1460 / 1460 |
| T-182 | done 0180 | S | navigation from the index: `M-.` on a pure virtual declaration lists no overrides | review 2026-12-05 (0156), D-026, S26 | patch 0001's index path returns the method alone where stock lists it with its overrides (clangd's D92299), so `M-.` on the declaration does not move (tested on a probe project); S26 records both clangds at RMO's `MetricBase::inner`; done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0170): `packaging/clangd-index-nav/next/T-182-test.patch` fails on pkgrel 11 (one target where the parse gives the method and its override); options in O-117; ruled 2026-12-07 (O-117 (b), D-247); for the next pkgrel (D-248) ; built as patch 0033 of 23.1.7-1 (0180): the case passes, with a call site still answered from the index; ClangdTests 1458 / 1458 |
| T-183 | dropped (D-230) | M | header flags: a header's recorded includer and its shard's command come from different writers | review 2026-12-05 (0156), D-217, D-219 | patches 0005, 0020, 0022: the includer is the first TU that wrote the header's shard, the command the last; after 0022's parallel reindex the writer is random, so header navigation falls to the parse ("indexed with other flags") until the header changes, and the header compiles with one TU's flags while its shard holds another's symbols (tested); fails safe; done when: proposed with a ClangdTests case that fails today |
| T-184 | done 0180 | S | background index: patch 0022 reindexes TUs that are not in the database | review 2026-12-05 (0156), D-219 | shards flagged as TUs reached through include edges (a unity `.cc`, a removed source, a skipped file) are queued and indexed with an inferred command (tested); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0172): `packaging/clangd-index-nav/next/T-184-test.patch` fails on pkgrel 11 (B.cc, which the database no longer lists, indexed again with an inferred command); options in O-119; ruled 2026-12-07 (O-119 (a), D-249); for the next pkgrel (D-248); built as patch 0037 of 23.1.7-1 (0180); ClangdTests 1462 / 1462 |
| T-185 | done 0180 | S | navigation from the index silently off for a project under a symlinked path | review 2026-12-05 (0156), D-026, D-114 | `loadShard` looks a file up by the editor's spelling while shards are stored under the real path (`/tmp` on the Mac, tested); `realDirectoryPath` resolves the parent directory only, not a symlinked file or another case (UNVERIFIED for the owner's projects); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0172): `packaging/clangd-index-nav/next/T-185-test.patch` fails on pkgrel 11 (the shard found by the real path, not by the link's spelling); options in O-120; ruled 2026-12-07 (O-120 (a), D-250); for the next pkgrel (D-248); built as patch 0038 of 23.1.7-1 (0180), with a server case (`M-.` through the link answered from the index); ClangdTests 1464 / 1464 |
| T-186 | done 0180 | S | workspace symbol: a qualified query returns five times the limit | review 2026-12-05 (0156), D-213 | patch 0011's abbreviated qualifiers ask the index for 5 x `:limit` (50000 at the shipped 10000) and return them all (counted); D-213's case against says otherwise; done when: the count capped or D-213 corrected, ruled by the owner; read 2026-12-07: the 5 x is stock's (`getWorkspaceSymbols` in unpatched 23.1.5 multiplies the index's limit and keeps that many results for any query with a qualifier and no leading `::`), not patch 0011's; D-213's `:limit` of 10000 makes it 50000; ruled 2026-12-07 (O-125 (b), D-255); for the next pkgrel (D-248) ; built as patch 0032 of 23.1.7-1 (0180): `QualifiedQueryCutAtTheLimit` failed first (7 for a limit of 2), passes; ClangdTests 1457 / 1457 |
| T-187 | done 0180 | S | navigation from the index off when clangd's config edits CompileFlags | review 2026-12-05 (0156), D-212 | patches 0017, 0020 compare a shard's command with the request thread's, which has no config, so any `CompileFlags` in `.clangd` makes every shard "other flags" (traced; the owner's config has none today); done when: proposed with a ClangdTests case that fails today; proposed 2026-12-07 (0172): `packaging/clangd-index-nav/next/T-187-test.patch` fails on pkgrel 11 (with a config adding a flag, the second session logs "indexed with another compile command" and answers from the parse); options in O-121; ruled 2026-12-07 (O-121 (a), D-251); for the next pkgrel (D-248); built as patch 0039 of 23.1.7-1 (0180), the case extended to a header; ClangdTests 1465 / 1465 |
| T-188 | done 0169 | S | measure the header-flags wait's hold on a parse worker and the shutdown delay | review 2026-12-05 (0156), D-214, D-212, D-238 | patch 0006's wait (up to 5 s) holds a TUScheduler worker (traced, impact unmeasured); patch 0014's `blockUntilIdle` ignores Stop, so shutdown or cancel may take up to 5 s (UNVERIFIED); 2026-12-07, premise moved on: since patch 0027 (D-238) the wait has no time limit and holds one of the `Barrier`'s slots throughout (`TUScheduler.cpp:1467`, 11 on the Mac); shutdown is checked every 100 ms (patches 0026, 0027), cancel not at all; done when: both measured on the Mac and recorded; measured (0169): 11 headers opened first on the Mac's 11 slots held a source's first diagnostics to 14.8 - 21.1 s (5.0 - 5.6 s alone, the wait 0.7 - 8.4 s of it); a stop during the wait: the header parsed with a guess, clangd ends 3.7 - 4.4 s later (Emacs deletes it after 0.3 s); O-111 |
| T-189 | done 0174 | M | tests for the clangd series' untested paths | review 2026-12-05 (0156) | untested: 0001's server flag, 0002's race, 0005's includer from the index database, 0007, 0009 when a file still has errors, 0014's thread, cancel and join, 0016's destructors and conversions, 0017 / 0020 call sites, 0021's failed reindex, 0022's linear cost; done when: each has a ClangdTests case or a reason; 2026-12-07: `next/T-189-test.patch`, five cases that pass on pkgrel 11 (0001's option and 0002's single answer at the server, 0005's includer without a command, 0009's file still with errors, 0016's conversion functions, 0021's failed reindex), built with the next pkgrel; 0016's destructors: a wrong answer, T-222; reasons in 0174 for 0007's order, 0014's join while waiting, 0017 / 0020 at the server, 0022's cost ; in patch 0030 of 23.1.7-1 (0180) |
| T-190 | done 0175 | S | clangd series: stale comments, the capability's type, log counts, the reverse graph built each load | review 2026-12-05 (0156), D-213, D-219 | stale comments in FindSymbols.h, Index.h (MiddleMatch), Protocol.h; the middle-match capability sent as `true` against an int field; `looseScope` ignored for a leading `::` undocumented; 0022's log over-counts and builds the reverse graph at every load with no stale shard (about 8 ms per 1000 TUs); D-214's case against overstated; done when: fixed in the patches or each ruled out with a reason; 2026-12-07: `next/T-190-fix.patch`, built with the next pkgrel: the comments state the two tiers (and FuzzyMatch.h's template-argument example, also stale) and that a leading `::` takes no abbreviated qualifier; the capability announces `middleMatch: 3`; the log counts only the TUs that include a changed file, and the graph is not built when no shard is stale; two ClangdTests cases that fail without it; D-214's case against corrected in DESIGN ; in patch 0029 of 23.1.7-1 (0180) |
| T-191 | done (tier 1, no journal entry) | S | `C-c l P` from a buffer that is not C++ restarts the wrong server | review 2026-12-05 (0156), D-018 | `lisp/emacs-cpp-presets.el` picks the server to restart with `eglot-current-server`, which matches the buffer's mode: from a Python buffer ty restarts and clangd keeps the old preset (traced); done when: the fix and a test that fails today; fixed 2026-12-07: `emacs-cpp-presets-select` restarts the server of a C or C++ buffer of the project that eglot manages, none when there is none; test `emacs-cpp-presets-select-restarts-the-projects-clangd` (fails on the old code: ty restarted) |
| T-192 | done (tier 1, no journal entry) | S | symlinked project roots: watched files and review diagnostics | review 2026-12-05 (0156), D-121, D-224 | `lisp/emacs-cpp-eglot-fswatch.el`: a `baseUri` equal to a symlinked root gives the prefix `../<real>/`, never matched (tested; which servers send it UNVERIFIED); `lisp/emacs-cpp-review.el`: entries keyed by the true name are dropped by Flymake's prefix check (traced); done when: both fixed with tests that fail today; 2026-12-07: fswatch fixed, a watcher's base made relative to the root's true name (test `emacs-cpp-eglot-fswatch-base-uri-through-a-link`, fails on the old code); the review part does not occur in the shipped profile: projectile answers `project-current` with the true name also through a link (a scratch probe), so Flymake's project list keeps the true-name entries; no change there |
| T-193 | done (tier 1, no journal entry) | S | library index: the probe takes whichever server connects first | review 2026-12-05 (0156), D-131 | `lisp/emacs-cpp-library-index.el` pops the pending entry for any server that connects first (ty in a mixed project, traced); its sources prefix is compared with a percent-encoded URI, and a re-armed timer does not check `jsonrpc-running-p`; done when: fixed with tests that fail today; fixed 2026-12-07: the pending entry goes only to a server whose command holds the index's flags (`jsonrpc--process`, checked as an internal at load), the sources compared as paths (`eglot-uri-to-path`), a server that ended is asked no more; tests `emacs-cpp-library-index-on-connect-takes-only-its-clangd`, `emacs-cpp-library-index-probe-decodes-and-stops` (both fail on the old code) |
| T-194 | done 0177 | S | reverter: its buffer-local state is lost on a major-mode change | review 2026-12-05 (0156), D-153, D-163 | `--root`, `--stale`, `--answered` in `lisp/emacs-cpp-reverter.el` are not permanent-local: a mode change drops the root, `covers-p` answers t and the watch leaks (probe); the reverter is the risk register's S20 subsystem: tier to be ruled; done when: proposed with a test that fails today; proposed 2026-12-07: the test `emacs-cpp-reverter-state-survives-a-mode-change` (expected failure today), the fix and its tier in O-112; ruled 2026-12-07 (O-112 (a) at tier 2, D-242): done when the test passes unmarked, `make test` passes, a journal entry |
| T-195 | done 0184 | M | reverter on the Mac: a file named in another case, in NFD, or through a symlink inside the root is never reverted | review 2026-12-05 (0156), D-153, D-109 | fswatch reports the file system's spelling, the buffer holds another (probe on the Mac), while `covers-p` answers t so auto-revert stays off for it; tier 3 subsystem (S20); done when: proposed with options; S29 PASS on the Mac (0184): 8 of 11 name forms never reverted, one normalized key per buffer plus the predicate reverts all at +3.5 ms per 5000 records; O-135 asks, the build is its own row after the ruling; Arch's link forms H-52 |
| T-196 | done (tier 1, no journal entry) | S | leftovers check: old package archives and library index versions | review 2026-12-05 (0156), D-222 | `scripts/check-leftovers.sh` does not report an old `.pkg.tar.zst` (probe) or old `indexes/` versions; `scripts/build-library-index.sh` removes the old index before the new one builds (read); done when: fixed with a test; fixed 2026-12-07: the check names a package archive of another pkgver-pkgrel and, under `indexes/`, a library's version other than its stamp's, its logs, a `.dex.part` and a killed build's aside directory; the index build moves the previous sources and build directory aside and puts them back when any step fails ("the previous ... kept"), and removes the library's other versions once the new index is in place; `test/leftovers-test.el` (stand-ins for cmake, ninja and the indexer; both tests fail on the old scripts: no report, and a failed configure step leaves no build directory) |
| T-197 | done (tier 1, no journal entry) | S | Markdown export: pandoc's errors for HTML; a file named with a leading `-` | review 2026-12-05 (0156), D-184 | `lisp/init-writing.el`'s HTML export drops pandoc's stderr (read); a file name starting with `-` is read as a pandoc option; done when: fixed with tests; fixed 2026-12-07: the HTML export's error carries pandoc's standard error; a file name starting with `-` goes to pandoc as `./-name`; tests `init-writing-html-pandoc-errors-shown` and a case in `init-writing-pdf-command` (both fail on the old code) |
| T-198 | done (tier 1, no journal entry) | S | test gaps: library index, tool bar | review 2026-12-05 (0156) | `test/emacs-cpp-library-index-test.el`'s optional test passes vacuously, no test connects with a pending entry or covers a `baseUri` watcher, the pending table leaks between tests; `test/init-toolbar-test.el` does not check that dape is loaded; done when: the tests fail on a broken build; written 2026-12-07: the pending table bound fresh per test, the optional test and a connect test with T-193 (113dd98); `emacs-cpp-eglot-fswatch-base-uri-watchers` (a string and a WorkspaceFolder `baseUri`, one outside the root); `init-toolbar-state-without-dape` checks `features` unchanged; a mutation probe: `--watcher-base` answering nil, or only for a string, fails the first; a `require` of dape in `--session-p` fails the second |
| T-199 | done (tier 1, no journal entry) | S | `make packages` leaves byte-compiled files of removed sources | T-174 (0154) | after the diff-hl bump `lib/diff-hl/diff-hl-inline-popup.elc` stayed with no `.el` (moved aside in 0154); `scripts/build-packages.el` never removes an orphan; done when: an orphan is removed or reported, with a test; fixed 2026-12-07: `build-packages-compile` removes an `.elc` without its `.el` in a package's load-path directories, naming it (`build-packages-orphan-elc-files`); test `build-packages-compile-removes-orphan-elc` (fails on the old code); no orphan and no tracked `.elc` in `lib/` today |
| T-200 | done (tier 1, no journal entry) | S | dape: launch and attach no longer time out | T-174 (0154), review 2026-12-05 | dape 29a3cbf removed the launch / attach timeout: a debugger that never answers leaves the session waiting; done when: the behaviour checked on the Mac and kept or bounded, ruled by the owner; checked 2026-12-07 on the Mac (dape d4c2a11, a stub adapter on stdio that answers `initialize` and never `launch`; a probe in the session's scratch directory): only launch / attach wait without a limit (`initialize` keeps `dape-request-timeout`); 25 s later the session still waits, state `starting`, no message; `dape-quit` (`C-x C-a q`) ends it in 3.2 s, the tool bar's Stop (`dape-kill`, `C-x C-a K`) in 10.2 s (its `disconnect` waits jsonrpc's 10 s); ruled 2026-12-07 (O-124 (c), D-254): a dape patch file, a message after 10 s naming `C-x C-a q`, tested with a stub adapter |
| T-201 | done (tier 1, no journal entry) | S | `C-c l N`: the whole source list in one shell argument | review 2026-12-05 (0156), D-097 | `lisp/emacs-cpp-refactor.el` passes every source to `sh -c` in one argument; Linux limits one argument to 128 KiB (UNVERIFIED for deal.II's list); done when: the list's size on deal.II measured and the limit met or ruled out; measured 2026-12-07 (a probe in the session's scratch directory, Emacs's own quoting): deal.II's 420 sources (GitHub's tree of master) make about 27 KiB with a `/home/USER/source/repos/dealii/` prefix (the owner's path and build options UNVERIFIED), under Linux's 131072 bytes for one argument; this repository's LLVM build database (4218 entries) makes 581 KiB: "Argument list too long" on Arch for any database above about 1200 entries of 100-byte paths; the Mac limits all arguments and the environment together to 1 MiB (`getconf ARG_MAX`); the installed clang-change-namespace reads its sources from a response file (`@file`), same output; ruled 2026-12-07 (O-123 (a), D-253): a response file next to `compile_commands.json`, removed at the run's end |
| T-149 | waits on H-55 | M | patched clangd self-contained on Arch; one LLVM pin for both machines | owner 2026-11-18, D-207 | tier 2; done when agreed 2026-11-18 (owner: "Tier 2, agreed"): (1) on the Mac `make clangd` installs `~/opt/clangd-index-nav/bin/clangd` reporting the pinned version and `make test` with it passes (the session); (2) on Arch `make clangd MAKEPKG_FLAGS=-si` builds, passes `check()`, installs, `ldd /opt/clangd-index-nav/bin/clangd` names no `libLLVM` or `libclang`, `make test` passes (owner, H-55); (3) `make docs-check` passes |
| T-148 | done 0138 (D-202) | S | Markdown PDF export opened outside Emacs on `C-c C-c o` | owner 2026-11-09, D-202 | tier 2; done when agreed 2026-11-09 (owner: "Agree 1"): (1) `C-c C-c o`, through `markdown-open-command`, runs `C-c C-c x`'s export (pandoc options, glyph warning, error buffer); (2) on success the PDF opens with `emacs-cpp-default-pdf-open-command` (NEW: `open` on the Mac, `xdg-open` on Arch), not in Emacs; (3) the opener missing: an error naming it, no fallback; (4) ERT in `make test`: the opener gets the PDF's path, a missing opener errs, the export runs once; one real export opens in Preview on the Mac, checked by hand; (5) CHEATSHEET and DESIGN 12.1 updated, Arch's check on H-36 (`make test` passes, 0135; `C-c C-c o` by hand, owner 2026-11-09: "H-36 OK"). Built (0138): `make test` 177 run, 0 unexpected, 2 skipped on the Mac; the session's real export ran `open` (exit 0), but Preview did not list the PDF, likely the session's command sandbox: the hand check is H-37; owner 2026-11-09: "H-37 OK" (Preview showed the export of `direction_comparison.md`, which it had open already) |
| T-147 | done (D-205; tier 1, no journal entry) | S | Markdown PDF: Greek letters in text missing (main font lacks them) | owner report 2026-11-09, D-185 | found 2026-11-09 on the Mac (RMO-drafts `md/direction_comparison.md`, pandoc's verbose log): rho, theta, lambda, beta in plain text and tables missing from `lmroman10-regular`, xelatex's default main font; code spans (DejaVu Sans Mono, D-185) have them. `-V mainfont=DejaVuSerif.ttf` (TeX Live's copy, `kpsewhich` finds it): 0 missing; bold and italic need `mainfontoptions` naming DejaVuSerif-Bold/-Italic/-BoldItalic.ttf (without: "Font shape ... undefined", substituted); Arch UNVERIFIED; done when: ruled by the owner. Ruled 2026-11-09 (owner: "DejaVu Serif - configurable?"), built: `emacs-cpp-markdown-pdf-mainfont`, tests `init-writing-pdf-mainfont`, `-text-glyphs`; Arch passes 2026-11-09 (0135; `kpsewhich` finds DejaVuSerif.ttf) |
| T-146 | done (D-203; tier 1, no journal entry) | S | `C-c C-c p` HTML preview shows no images | owner report 2026-11-09 | read, not run: `markdown-preview` hands its output buffer, visiting no file, to `browse-url-of-buffer`, which writes it to a temporary file in `browse-url-temp-dir`, so relative image paths resolve there (`markdown-command` is pandoc); `C-c C-c v` (`markdown-export-and-preview`) writes the HTML beside the Markdown file; done when: the cause confirmed and a fix ruled by the owner. Confirmed 2026-11-09 (the browser got `file:///var/folders/.../T/burl*.html`); ruled (owner: "bind to export-and-preview"), built: `C-c C-c p` is `markdown-export-and-preview`, test `init-writing-html-preview-beside-the-file` |
| T-145 | done 0137 (D-201) | S | `M-o` previews PDFs in a narrower side window | owner 2026-11-09, D-201 | tier 2; done when agreed 2026-11-09 (owner: "A"): (1) in `M-o`, previewing a PDF candidate (recent file, project file, open buffer) shows it in a right side window, `emacs-cpp-go-pdf-preview-width` (NEW, 0.4 of the frame), pages at that window's width, the window `M-o` started from showing its buffer from before the prompt; (2) moving to a candidate that is no PDF, or `C-g`, removes the side window, the layout as before `M-o`; (3) `RET` on a PDF opens it as today (the original window, roll mode, `fit-width`); (4) the rules act only while `M-o`'s prompt is open, through `switch-to-buffer-obey-display-actions` and `display-buffer-alist`, no consult internals; (5) a GUI test covers 1 - 4; `make test` and `make test-gui` on the Mac; Arch on H-36. Built (0137): `make test-gui` 14 of 14 on the Mac (3 new tests driving the real `M-o` by keys); Arch 14 of 14, 2026-11-09 (0135) |
| T-144 | parked (owner 2026-11-09: "close/defer") | S | `M-o`'s preview of a PDF lost since pdf-tools | owner 2026-11-09, D-199, D-088 | found 2026-11-09 by a probe in a graphical Emacs on the Mac, consult 3.10: a PDF of 1 MB or more (`consult-preview-partial-size`) is never previewed: consult reads its first 10 KB as text and refuses it ("No partial preview of binary file"), DocView's case too; a 6-page PDF of 1.9 KB previews in `pdf-view-mode` without roll mode (consult delays mode hooks, D-199's setup is one), page drawn, also after consult's pre-command hook unsets `buffer-file-name` and the preview buffer is shown again. The owner's failing case not reproduced: which PDF, its size, what shows; done when: the owner's case is reproduced or the cause named, and a fix proposed |
| T-143 | done 0136 (D-200) | S | pdf-roll jumps at page breaks when scroll steps come between redraws | owner 2026-11-09 (Mac, trackpad, any PDF, under CPU load, only at page breaks), D-199 | confirmed 2026-11-09 by a probe in a graphical Emacs on the Mac, pdf-tools 1.3.0, 6-page PDF, page 700 px, `pdf-roll-scroll-forward` 3 lines (42 px) 120 times: a redraw after each step: every step 42 px (44 at a break), reaches the end; 5 steps per redraw: a burst crossing a break goes back 490 px, ends on page 3 of 6; 20 per redraw: 140 px per burst of 840; 60: page 1. Cause read, not yet tested: `pdf-roll-scroll-forward` starts from `window-start`, which only `pdf-roll-pre-redisplay` moves to the new page, at the next redraw; under load trackpad events queue and Emacs skips redraws while input waits. Fix: a patch file to pdf-tools (D-069), tier 2; done when (agreed 2026-11-09, owner: "Agree patch against pdf-tools"): a test that fails today, steps without redraw reach the same place as with. Built (0136): pdf-tools patch 0001; the test failed at (1 230) for (3 230), passes; `make test-gui` 11 of 11 on the Mac; Arch passes 2026-11-09 (`make test-gui` 14 of 14, 0135) |
| T-142 | done 0135 | M | pdf-tools opens every PDF, replacing DocView (the clamp of D-192) | T-138, D-199, D-192 | tier 2; done when agreed 2026-11-08 (owner: "T-142 agree, pdf-tools open every PDF"): (1) `lib/pdf-tools` (v1.3.0) and `lib/tablist` are pinned submodules, one `use-package` form in `lisp/init-writing.el`; (2) `make epdfinfo` (NEW, separate like `make clangd`) builds the server; missing or not loading: the error names `make epdfinfo`, no fallback; (3) any PDF, and `C-c C-c x`, opens in `pdf-view-mode` with roll mode, `fit-width`, links, isearch; (4) D-192's clamp written fresh, ERT test: a 6 -> 5 page revert with page 6 shown still draws a page (needs `make test-gui`, D-199); (5) D-187's fit code and the `mutool` requirement removed; install strings, CHEATSHEET, DESIGN 12.1 updated; (6) a PDF of about 1000 pages opened and scrolled on both machines, times recorded, no budget; (7) `make test` on both machines; Arch's run and a hand check of link click and text selection by an H-n. Built (0135): the Mac: `make test` 173 run, 0 unexpected, 2 gdb tests skipped; `make test-gui` 10 of 10; 1002 pages recorded; Arch 2026-11-09 (0135): `make test` 183 run, 0 unexpected, 1 skipped; `make test-gui` 14 of 14; 1002 pages recorded; the hand check passed (owner 2026-11-09: "H-36 OK") |
| T-134 | done 0129 | S | ty on the Mac with MacPorts' and the user's packages | D-182, O-88 | tier 2; done when PROPOSED 2026-11-05, owner agrees: (1) `lisp/defaults-darwin.el` names `("ty" "server")`, its install command `make macos-ports`; (2) on the Mac eglot starts ty with the directory of `python3`'s true name first on PATH; (3) `environment.extra-paths` = the user site-packages only under D-182 (u)'s conditions and while `emacs-cpp-ty-user-site-packages` (NEW, default t, safe local) is non-nil, Python asked once per session; (4) ERT tests in temporary projects: no environment (a MacPorts package and a user package resolve), a `.venv` project and a project naming its own `python` (no user path sent, their own packages resolve), a project whose `.dir-locals.el` sets the option nil (no user path sent); (5) `make test` passes on the Mac; Arch unchanged (ty, no settings); agreed 2026-11-05; built (0129): 154 run, 0 unexpected on the Mac |
| T-133 | done 0130 | S | "Projectile is indexing" on every `C-c p f` / `M-o`: caching or incremental updates | owner 2026-11-04 | research first; found: `lisp/` sets no projectile caching, and projectile caches only for `native` indexing by default (`alien` on Linux and macOS, `lib/projectile/projectile.el:130`, `:196`), so each call re-lists the project; researched (RESEARCH_go_to_anything 22): emacs-cpp 444 - 493 ms per listing (31 submodules), deal.II 68 ms; O-85 ruled (f), D-177; tier 3 (owner): S21 PASS with `m2` (0126); built (0127): `make test` 152 on Arch, the Mac on H-28; current call 1.9 / 0.4 / 10.2 ms (emacs-cpp / RMO-drafts / deal.II), first call 420 / 29 / 190 ms (deal.II's today 68); opt-out `emacs-cpp-keep-project-files` (D-178); benchmarks in RESEARCH 22; reverted (D-179, 0128): no call may be slower than today's listing; O-85 (h) ruled, tier 2 (D-183); done when PROPOSED 2026-11-05: (1) projectile's `use-package` form in `lisp/init-project.el` sets `projectile-git-submodule-command` nil and `projectile-git-use-fd` t; (2) startup signals an error naming fd and D-183 when `projectile-fd-executable` is nil or not found on `exec-path`; (3) ERT tests in a temporary git repository with a local submodule: every tracked and untracked file of root and submodule listed exactly once, ignored files absent; the check of (2) signals with fd absent; (4) `make test` passes on Arch; (5) the 14 trees of RESEARCH 22 timed again on Arch: emacs-cpp at most 50 ms, no tree's median above today's by more than 5 %, the same file sets; (6) MANUAL 6 says fd is required for project file lists; (7) the Mac's `make test` (an H-n item, added at build); agreed 2026-11-05; built (0130): `make test` 156 run, 0 unexpected on Arch; emacs-cpp 434.0 -> 15.5 ms, RMO-drafts 22.2 -> 10.9 ms, other trees as today (two small trees within noise, 0130); the Mac: `make test` 156 run, 0 unexpected, 2 gdb tests skipped (2026-11-06, fd 10.5.1 from MacPorts) |
| T-129 | done 0106 | S | why clangd stops reading its input during a reparse | D-155, O-79 | S20's eglot run, back-to-back pair: stock clangd flags against `--navigation-from-index --header-flags-from-index`, clangd's `--log=verbose` timestamps around didOpen against Emacs's stalled writes; done when: the stall is placed (a flag, a clangd lock, Emacs's send loop) or ruled out on the Mac, recorded in S20 RESULTS and O-79 |
| T-223 | done 0179 | L | O-114: a header shard's staleness, fix (a) against (b) measured on practical cases | owner 2026-12-07 (D-244), T-179 | PROPOSED done when: on RMO's copy (the Mac), three practical header changes (a leaf header, a mid-level one, a widely included one, picked from RMO's include graph); for (a) the extra shards a reindex rewrites and the reindex's time with and without them (a prototype in a scratch clangd build); for (b) the closure's size per opened header and the check's time per query (median of 20); a journal entry; O-114 asked again with the numbers . Result: (a) 3 / 8 / 25 more shards (33 - 254 KB), startup reindex 14.8 -> 15.1, 18.7 -> 19.1, 27.5 -> 30.6 s (medians of 3); (b) 1402 - 3127 files per opened header, 270 - 648 ms per query (104 - 260 ms in parallel, 92 - 192 ms `stat` only), and it needs new stored data to be right; O-114 asked again (DESIGN) |
| T-224 | done 0180 | M | clangd: a header waiting for its includer gives its parse slot back | D-241 (O-111 (b)), T-188 (0169) | PROPOSED done when: a new patch in `next/` with a ClangdTests case (a held load, as many waiting headers as slots: a source still parses); on RMO's copy with 11 headers opened first, a source's first diagnostics within 1 s of the time with none (5.0 - 5.6 s, 0169), three sessions; a journal entry; built as patch 0041 of 23.1.7-1 (0180, the plan put it into the pkgrel, not `next/`): the ClangdTests case passes (it failed without the release); RMO, 11 headers first, three sessions twice: the source's first diagnostics 6.6 - 10.3 s against 4.7 - 5.1 s alone at load 9 - 12 (14.8 - 21.1 s before, 0169): the 1 s criterion fails on stock's first-preamble slot, T-228; done when amended 2026-12-07 (O-131 (a), D-263): the source not held by the includer wait: met |
| T-225 | done 0178 | M | the patched clangd's shard load 0.4 - 0.7 s later than an unpatched build's | D-252 (O-122 (c)), T-205 (0173) | PROPOSED done when: the delay placed in a patch (the series bisected with `t202.sh`'s load times, the unpatched build as control) or in the build options, and a fix proposed or the cause ruled out with numbers; a journal entry . Result: ruled out: on one copy the patched and the unpatched binary load the shards alike (warm medians 2.66 - 2.90 s each); 0173's gap compared two copies |
| T-226 | done 0181 | L | `make doctor`: every check in one file, all failures listed at once | D-260 (O-130 (a)), T-026 | tier 2; PROPOSED done when: a DESIGN section; `lisp/emacs-cpp-checks.el` holds every module check as a named function and the nine modules call them (startup unchanged, `make test` passes); `make doctor` runs them in `emacs --batch` before and after `make packages`, with the shadowing init file, the two links, the submodules' pins and the patched clangd; each failure printed with its fix, exit 1 on any; ERT tests per check (pass and fail); a journal entry; DESIGN 5.1 written 2026-12-07 (machine checks only: dape's and diff-hl's guards stay beside the code they protect); built 2026-12-07 (0181): 21 checks in one file, the twelve modules, init.el, early-init.el and `make packages` call them, `make doctor` 28 lines on the Mac, all ok; 14 ERT tests |
| T-227 | done (tier 1, no journal entry) | S | `early-init.el` warns about an init file that shadows the config | D-260 (O-130 (c)), T-026 | tier 1; PROPOSED done when: with `~/.emacs`, `~/.emacs.el`, `~/_emacs` or `~/.emacs.d/init.elc` present, a start in a fresh HOME (a pty, as the 2026-12-07 probe) shows a warning naming the file and the fix; none without them; an ERT test of the check; built 2026-12-07: `~/.emacs`, `~/.emacs.el`, `~/.emacs.elc`, `~/.emacs.d/init.elc` (`~/_emacs` only on MS-DOS and Windows, startup.el); a fresh-HOME pty probe showed the warning for `~/.emacs` and `init.elc`, none without them; ERT `init-ui-shadowing-init-files` |
| T-228 | done 0180 | S | clangd: files opened at once before a source delay its first diagnostics (stock's first-preamble slot) | T-224 (0180), D-241 | found measuring T-224: a file's update request waits for its first preamble inside its parse slot (`ASTWorker::update`); 11 headers that end their includer wait together fill the slots, and the source's AST build after its preamble waits for the first header to finish: 1.5 - 5.6 s on RMO (load 9 - 12); options in O-131; done when: ruled (O-131) and, if changed, measured as T-224's criterion; ruled 2026-12-07 (O-131 (a), D-263): stock's scheduling kept, no change |
| T-229 | done 0180 | S | clangd: patch 0024's command check reindexes only TUs the database lists | D-265 (O-133 (a)), T-184 (0180) | found building T-184: 0024's startup check indexes a TU the database no longer lists once with an inferred command (interpolation drops `-o`; UNVERIFIED, from reading); done when: a ClangdTests case fails first (else reported, nothing changed), passes inside a new numbered patch of 23.1.7-1, ClangdTests pass whole; built as patch 0042 of 23.1.7-1 (0180): the case failed first (B.cc stored again), passes; ClangdTests 1468 / 1468 |
| T-230 | waits on H-51 (the Mac measured 0183; gdb on Arch) | S | debugger: breakpoints in a project whose path CMake records through another link never resolve | T-168 (0182), D-002 | found by T-168's RMO hand check (0182): a copy under `/private/tmp` was compiled as `/tmp/...` (CMake's spelling; the debug info's `DW_AT_name` reads `/tmp/.../energy.cc`), Emacs visited `/private/tmp/...`, and lldb never stopped at the breakpoint; the same copy reached as `/tmp/...` stopped at it (main, line 87); projects under `~/source/repos` have no such link (UNVERIFIED for other links); done when: which path forms lldb-dap and gdb match measured on a stub project under `/private/tmp`, the fix proposed as an O-n with options (none built before the ruling); measured on the Mac 2026-12-07 (0183, RESEARCH_platform_differences 2.9): lldb-dap matches the path as written (`verified: false`, no stop) under `/private/tmp` and through a link; dape's `prefix-local` / `prefix-remote` and lldb's `target.source-map` each make it stop, the frame in the breakpoint's buffer; O-134 written (the fix); gdb on Arch through `spikes/s2-dape-gdb/t230.sh` (H-51) |
| T-231 | waits on H-55 | S | Arch: a rebuild at the same pin after a patch change fails in `prepare()` (patch 0023 creates a file) | T-220, D-207 | found reading for T-220 (UNVERIFIED: no makepkg or GNU patch on the Mac): makepkg keeps `src/` without `-C` and extracts the tarball over the patched tree, which leaves the file 0023 created; `patch -Np1` then skips that patch as applied and exits 1, so `prepare()` fails; a pin change is not affected (a fresh tree); done when: reproduced or refuted on a stub PKGBUILD on Arch (an H-n step), and if reproduced the fix proposed as an O-n (build-macos.sh keeps a stamp of the sources' checksums for the same case); probe written 2026-12-08: `packaging/clangd-index-nav/probe-same-pin-rebuild.sh` (a stub PKGBUILD with the real `prepare()`, a patch that creates a file; `makepkg -o` fresh, then pkgrel 2 without and with `-C`; prints REPRODUCED, REFUTED or UNCLEAR); `sh -n` only on the Mac (no makepkg, no GNU patch); its Arch run goes into the Arch sitting's item; the probe's Arch run is H-55's step 3 (2026-12-08) |
| T-232 | waits on H-51 (built 2026-12-07, tier 1, no journal entry; gdb on Arch) | S | debugger: dape's path prefixes when the root and CMake's source directory differ by links, with a note (D-266) | D-266 (O-134 (a)), T-230 (0183) | ruled 2026-12-07; tier 1 (a few lines in `emacs-cpp-debug--prepare-build`, a test); done when: an ERT test on a stub project reached through a link stops at its breakpoint with `lldb-preset` (the Mac) and `gdb-preset` (skipped without gdb), the frame in the breakpoint's buffer, the echo-area line naming both spellings; with equal spellings no prefixes and no line; `make test` passes; the Arch run of the test with H-51's result; built 2026-12-07: `emacs-cpp-debug-path-prefixes` and `emacs-cpp-debug--local-root` in init-debug, `emacs-cpp-debug--prepare-build` sets the prefixes and the line; the local spelling is the starting buffer's, not the project root's (projectile resolves links; D-266 corrected); ERT `init-debug-lldb-preset-through-a-link` passes on the Mac, `init-debug-gdb-preset-through-a-link` skipped there (H-51 step 2 runs it on Arch) |
| T-233 | done 0186 | S | clangd: a file whose errors are gone is clean in the in-memory index at once (the upstream condition) | D-267 (O-93 (e)), RESEARCH_errored_retry 2, 5 | `index/Background.cpp` 484 skips exactly the clean-after-errors case its comment names: the clean shard reaches the disk, the in-memory version keeps `HadErrors` until a restart, so navigation from the index declines the file meanwhile (patch 0017); PROPOSED done when: a ClangdTests case (a source indexed with errors, the missing header created, reindexed in the same session) shows the in-memory flag cleared, failing before; the version check before `storeShard` too (amendment 5); ClangdTests whole on the Mac; a new patch for the pkgrel of T-236; a report upstream is the owner's to send (an `H-n` when the patch exists); built as patch 0044 of 23.1.7-2 (0186): the scenario as written cannot occur (a TU is indexed once a session, the queue drops a second task of a file); the case is a header two TUs share, stored flagged by the first, clean by the second: the clean run's references served at once and the header stored twice, not three times; fails before; ClangdTests 1471 / 1471; the upstream report in H-54 at the assembly |
| T-234 | done 0186 | S | clangd: one line at the default log level counts the sources retried for errors | D-267 (O-93 (e)) | 0009's line is a `vlog` per source, seen only with `--log=verbose`; PROPOSED done when: `Reindexing N files whose shards were indexed with errors` at the default level, as 0024's and 0022's lines read; seen in the second session's log of `spikes/s23-index-freshness/reproduce/flagged-control.py` without `--log=verbose`; a new patch for the pkgrel of T-236; built as patch 0045 of 23.1.7-2 (0186): `ErrorsRetriedCountedInOneLine` (NEW) fails before (no line), passes 20 repeats: one line per load (the database announces each source alone), a TU counted once for its own and a header's flagged shard; ClangdTests 1472 / 1472; the line in `flagged-control.py`'s log is T-236's check; at the assembly (T-236) the second session of `flagged-control.py` at the default log level (`--log=info` in a copy) holds `Reindexing 1 files whose shards were indexed with errors` |
| T-235 | waits on H-52 | M | reverter: one normalized key per buffer, buffers outside the true root to auto-revert (D-268) | D-268 (O-135 (a)), S29 (0184), T-195 | ruled 2026-12-07; tier 3 with S29's PASS, written fresh (never the spike's advice); PROPOSED done when: ERT tests with the real fswatch for the forms the machine can make (the Mac: a file and a root in another case, a non-ASCII name created by Emacs, a decomposed root, a link to a file, an untracked file behind a link to a folder, a link out of the root followed by auto-revert; Arch: the three link forms) fail before and pass after; `sh spikes/s29-reverter-names/probe.sh` shows no `MISS` in its `base` lines; an S20 `shipped` run on the Mac holds S20's criteria; `make test`; journal entry; DESIGN's "The reverter as built" updated; built 2026-12-08 in the working tree, not committed: one key per buffer, the predicate; 8 ERT cases (7 forms fail before, the control passes; 20 / 20 repeats after); `make test` 281, 0 unexpected; S29's probe `base` lines all `ok`, no `MISS`; held for S29's criterion 3 (T-251); committed with T-251's pre-filter 2026-12-08 (0187): `make test` 282, 0 unexpected; S20 `shipped` PASS in 3 runs on the Mac; done on the Mac, Arch's link forms wait on H-52 (its probe) and H-55 (`make test`) |
| T-236 | done 0186 | M | clangd 23.1.7-2: the patches of T-155, T-233, T-234 and of the review's rows T-245 - T-250 assembled, built and tested on the Mac | D-267, D-248's pattern, review 2026-12-07 (0185) | one pkgrel after those rows; done when: PKGBUILD pkgrel 2 with the new patches, `build-macos.sh` builds, ClangdTests whole pass on the Mac, journal entry; the installs (the Mac's `make clangd-install`, Arch's `make clangd`) are the owner's, an `H-n` then; built 2026-12-08 (0186): `pkgrel=2` with patches 0044 - 0052; `make clangd` on the Mac applies all 52 to a fresh tree (release build 11 min 9 s, both flags); ClangdTests 1477 / 1477 on the fresh tree; `make test` with this clangd 273 tests, 3 skipped; `flagged-control.py` (T-234's line), the review's `reopen.py` (T-246) and `above2.py` (T-247) answer right; installed on the Mac 2026-12-08 (H-53), Arch in H-55 |
| T-237 | done (tier 1, no journal entry) | S | doctor: tests for a complete machine (exit 0) and the `skipped ... needs make packages` line | review 2026-12-07 (0185) D#6, D-260, T-226 | DESIGN 5.1 claimed the exit 0 test; none exists (`test/emacs-cpp-checks-test.el` asserts exit 1 only); done when: two ERT tests on stubs (`emacs-cpp-doctor-batch` exits 0 when every check is met; a `:needs` entry without `lib/load-path.el` prints the skipped line), `make test` |
| T-238 | done (tier 1, no journal entry; POSTMORTEM 2026-12-07) | S | breadcrumb patch 0001 rescans without pause while Emacs is idle in a buffer with no Imenu entries | review 2026-12-07 (0185) L#1 (high), D-233, T-211 | the patch resets the tick after an empty scan; the redisplay then arms an idle timer that is ripe at once: 24162 scans in 8.5 s in a C++ buffer with only an `#include` (reviewer), 8437 `documentSymbol` requests in 8.5 s with eglot (refuter), upstream 1; D-233 ruled once per idle second; a key interrupts it; done when: the timer armed from an idle Emacs waits `bc-idle-time` past the current idle time (the patch file regenerated), an ERT test that fails on the loop (the armed delay exceeds the current idle time), the probe's count at most one scan per idle second, `make test`; POSTMORTEM entry (short) in the fixing commit |
| T-239 | done (tier 1, no journal entry) | S | `C-c l P` from a buffer that is not C++ shuts clangd down and does not start it again | review 2026-12-07 (0185) L#2, T-191 | `eglot-ensure` only adds a `post-command-hook` in the C++ buffer it is called in, so the reconnect waits for a command ending in that buffer; the test stubs `eglot-ensure`; done when: the server is connected at once in that buffer, an ERT test calling the command from a Python buffer with `eglot--connect` stubbed (not `eglot-ensure`) sees the connect, `make test` |
| T-240 | done (tier 1, no journal entry) | S | a second `C-c l N` while the first runs starts the tool without its response file | review 2026-12-07 (0185) L#3, D-253, T-201 | the first run's finish function deletes the file the second call has just written (one fixed name); the second run fails loudly on `@...rsp`; done when: the list is written after the old run is gone (`compilation-process-setup-function`), an ERT test with a slow stand-in tool whose second run sees its file, `make test` |
| T-241 | done (tier 1, no journal entry) | S | `C-c l R`: a finding is drawn on the wrong line when Flymake checks a narrowed buffer | review 2026-12-07 (0185) L#4, D-224, T-172 | `emacs-cpp-review--locate` returns an absolute line, `flymake-diag-region` counts from the narrowed `point-min`; done when: the region computed with the buffer widened, an ERT test in a narrowed buffer, `make test` |
| T-242 | done (tier 1, no journal entry) | S | debugger: D-266's prefixes are decided again after the build, from the compilation buffer | review 2026-12-07 (0185) L#5, D-266, T-232 | dape runs the configuration's `fn` again from the compilation sentinel, where `default-directory` is the true root; a session whose buffer and CMake agree (a project under `/tmp` on the Mac) then gets prefixes and D-266's line, and files not yet visited open under the true name; breakpoints still stop; done when: the prefixes are decided only in the call before the build, an ERT test (a second call from the true root after a first with equal spellings sets none and says nothing), `make test` |
| T-243 | done (tier 1, no journal entry; makepkg itself unchecked on Arch, H-55 step 2 runs it) | S | `make clangd` on Arch stops once the pin's package archive exists | review 2026-12-07 (0185) B#1, T-220 | `makepkg --verifysource` runs makepkg's already-built check (exit 13) before it verifies; `MAKEPKG_FLAGS` do not reach that call; the first build of a version is unaffected (H-55 step 2), a rerun or `-si` after a bare build stops; reproduced with makepkg's script on the Mac (refuter); done when: `makepkg --verifysource -f`, the test's makepkg stub asserts `-f` on the first call and fails without it when the pin's archive exists, `make test` |
| T-244 | done (tier 1, no journal entry) | S | a partial download (`.part`) of another LLVM version is neither removed nor reported | review 2026-12-07 (0185) B#5, T-170, T-220, D-222 | `others.sh` and `scripts/check-leftovers.sh` match whole tarballs only; at most one tarball's size (about 175 MB); done when: both match `llvm-project-*.src.tar.xz.part`, one stub file and expectation in `test/build-clangd-test.el` and `test/leftovers-test.el`, `make test` |
| T-245 | done 0186 | M | clangd: symbols declared at the cursor's range: a constructor at its own declaration or definition, a class through a using-declaration, an explicit specialization | review 2026-12-07 (0185) N#1 (medium), N#4, N#6; D-246, D-212 | patch 0035 drops the constructor at `Base();` and `Base::Base()`, so `M-.` answers the class and `M-?` the class's references; at a call of a class named by `using ns::Foo;` the constructor alone answers; on a using-declaration's name two targets; on an explicit specialization the specialization itself; PROPOSED done when: the index declines (the parse answers, D-246's rule) when a symbol is declared or defined at the cursor's range beside another, when only constructors are referenced there, and on a specialization's name; new points in `ConstructorCallsMatchTheAST` fail before; a call through a using-declaration omitting the using-declaration is recorded as a limit in DESIGN (the shard holds no reference to it); a new patch for T-236's pkgrel; built as patch 0051 of 23.1.7-2 (0186): `SymbolsDeclaredAtTheCursorAreLeftToTheAST` (NEW): seven points decline (a using-declaration's name, a constructor's declaration and out-of-line definition, a class template's constructor, an explicit specialization, a call and a `new` of a class named through a using-declaration), each failing before (the index answered); three controls answer as the AST (a qualifier, a call, a namespace-scope `Base g(1)`); 0035's `ConstructorCallsMatchTheAST` now expects answers at its call points: its `var` point (a local variable) never answered from the index (not indexed), its check was vacuous; 20 repeats; ClangdTests 1476 / 1476; N#6 (2) a limit in D-246 at the assembly; N#7's labels left (the function not touched) |
| T-246 | done 0186 | S | clangd: the last-parse digest is forgotten at didClose, so a reverted buffer answers the earlier draft's lines | review 2026-12-07 (0185) N#2 (medium), D-245, T-180 | `removeDocument` forgets the digest, the dynamic index keeps the closed file's symbols; eglot sends didClose and didOpen for `revert-buffer`, which the reverter calls: after a checkout back `M-.` lands on the edited draft's lines until the reparse (probe: 3 lines off for 395 ms on a stub; the window is the file's whole first parse); PROPOSED done when: the digest is kept across a close, a close and reopen step in `IndexAnswersOnlyWhileTheLastParseIsTheDraft` fails before; D-245's text amended; a new patch for T-236's pkgrel; built as patch 0049 of 23.1.7-2 (0186): a close and reopen step in `IndexAnswersOnlyWhileTheLastParseIsTheDraft` (the edit parsed, the file closed, reopened at the stored content with its parse held): the index declines and the parse answers; fails before (the edited draft's lines from the index), passes 20 repeats; ClangdTests 1474 / 1474; the dynamic index has no removal for a closed file (`FileIndex`), so the digest follows it; D-245's text at the assembly |
| T-247 | done 0186 | M | clangd: a header above a header changed on disk answers from its stale shard until the reindex | review 2026-12-07 (0185) N#3 (medium), D-269, D-217, D-262, T-179 | O-136 ruled (b) (D-269); PROPOSED done when: `navigationShard` declines a header while `AboveChanged` holds it; a ClangdTests case (a header above a changed header, opened before its includer's reindex stores, answers nothing from the index; after the store it answers from the index) fails before; a new patch for T-236's pkgrel; built as patch 0048 of 23.1.7-2 (0186): `HeaderAboveAChangedHeaderAnswersFromTheParse` (NEW, a server case on disk): with A.cc's reindex held, `M-.` in mid.h comes from the parse (f(int)); after the reindex is served, from the index; fails before (the index answered f(long)), passes 20 repeats; ClangdTests 1474 / 1474; a header is pending until its rewriting TU's reindex is served, not only until the store, and the header path now waits for the stored shards' load as the main-file path does |
| T-248 | done 0186 | S | clangd: with the cursor at the end of an identifier the index answers the identifier, the parse the token to its right | review 2026-12-07 (0185) N#5; patch 0001 (before the range) | `symbolsAtFromShard` counts a reference ending at the cursor; stock tries the right token first, so at `member^[0]` or `x^.f()` with a class-type operator the answers differ by which path wins; PROPOSED done when: a reference ending at the cursor counts only when the draft's next character is blank, `;` or the end of the text; a test point at `member^[0]` fails before; a new patch for T-236's pkgrel; built as patch 0052 of 23.1.7-2 (0186): `CursorAtANamesEndBeforeAnotherToken` (NEW): at `member^[0]` (a class type's operator[]) and `bi^.get()` the index declines, failing before (it answered the name); before `;` and a blank it answers as the AST; 20 repeats; ClangdTests 1477 / 1477 (no other case relied on a name's end before another token) |
| T-249 | done 0186 | S | clangd: a source the database no longer lists keeps a stale shard when a header it includes changes | review 2026-12-07 (0185) B#2, D-262, D-249, T-179, T-184 | a reached file flagged as a TU goes only to the TUs, and an unlisted one is skipped without being marked for rewriting; the listed source that includes it (a unity build) does not rewrite its shard; PROPOSED done when: an unlisted reached TU is marked as above the change, so its includer rewrites its shard as a non-TU file; patch 0037's test expects one store of it; a new patch for T-236's pkgrel; built as patch 0047 of 23.1.7-2 (0186): 0037's case `ChangedHeaderReindexesOnlyTheDatabasesTUs` now expects one store of B.cc, not flagged as a TU; fails before (no store, still a TU), passes 20 repeats; ClangdTests 1473 / 1473 |
| T-250 | done 0186 | S | clangd: a header closed and opened again during the includer wait keeps the guessed command | review 2026-12-07 (0185) B#3, D-230, D-238 | the closed document's task erases the reopened document's entry in `Guessed` when the wait ends, so patch 0023's reparse skips it; reproduced on a 601-source stub with a revert during the wait (refuter): the `#error` diagnostics and the `guessed` sign stay until an edit; PROPOSED done when: a call that waited does not erase the entry; a ClangdTests case closing and opening during the wait fails before; a new patch for T-236's pkgrel; built as patch 0050 of 23.1.7-2 (0186): `HeaderReopenedDuringTheIncluderWaitIsParsedAgain` (NEW, a server case on disk): the header waits, is closed and opened again (parsed with the guess), the load released, the client's reparse called: the header's diagnostics are the includer's; fails before (the guess kept), passes 20 repeats; ClangdTests 1475 / 1475; the reopened document does not wait at all (a header waits once), the review's mechanism confirmed |
| T-251 | done 0187 | S | reverter: the keyed handler within S29's 5 ms over the old one (a folder pre-filter) | T-235, D-268, S29 criterion 3 | found running T-235's outside checks (2026-12-08): S29's criterion 3 compared the old handler with the probe's record logger (an advice on `--handle`, about 4 ms) against R1c without it; like for like (no advice, 3 runs, the median of 5 each, interpreted as shipped, D-134) the old handler takes 6.3 ms (ASCII root) and 5.6 ms (decomposed root, 0 buffers found), T-235's keyed handler 14.0 and 13.4 ms: +7.7 ms, over the 5 ms limit; most of it is `downcase` (3.5 ms per 5000 paths) and the non-ASCII test (1.4 ms) on every record; a scratch variant that keys only records whose folder holds a buffer (a per-call table of folders, `file-name-handler-alist` nil inside the loop) takes 5.4 and 7.0 ms; PROPOSED done when: the pre-filter written fresh into `emacs-cpp-reverter--handle`, an ERT case for a record in a folder that holds no buffer, the name cases still pass, the like-for-like bench adds at most 5 ms over the old handler in 3 runs; asked of the owner at the plan's end (scope); the owner's yes 2026-12-08 ((a), the pre-filter); built 2026-12-08 (0187): records keyed only in a folder that holds a buffer, each folder once per call; like for like 5.1 - 5.5 ms (ASCII root) and 6.8 - 8.2 ms (decomposed root) against 6.3 and 5.6 ms, at most +2.6 ms; `emacs-cpp-reverter-named-only-watched-folders`; the name cases pass |
| T-252 | done 0188 | M | walkthroughs: groups W-1 - W-5 over every feature, their jobs, and a copy maker (`scripts/walkthrough-copy.sh`) | the standard's rule 38, owner 2026-12-08 ("1 first"), DESIGN Walkthroughs | tier 2, done when (the plan of 2026-12-08, approved): every feature of the README's usage parts, `docs/MANUAL.md`, `docs/CHEATSHEET.md` and the `C-c` maps in one group or named as left out; DESIGN's Walkthroughs table holds W-1 - W-5 with jobs ("do X - you should see Y", one command per step, literal paths) and a pass line; `scripts/walkthrough-copy.sh` writes a copy (its own HOME with the config's two links, a CMake project with presets, git history, a Python and a Markdown file, `start.sh`) outside the repository and prints its size; an ERT test makes a copy and configures it; `make test`; journal entry |
| T-253 | done 0189 | M | walkthroughs: every job of W-1 - W-5 rehearsed on a fresh copy before the owner walks | T-252, the standard's rule 38 | done when: each job run in a graphical Emacs on its group's copy (keys through `emacsclient`, results read back), each finding a row the walk waits on, each W row's status `ready` or `waits on T-nnn`; a group with no open row gets its H-n |
| T-254 | done 0190 | M | build: pick one CMake target of the active preset and build it | D-272 (O-141 (a)), owner 2026-12-08 ("then 2"), D-056, DESIGN feature map ("no target completion", "no target picker UI") | tier 2; searches, a DESIGN section and a proposed done when first, the owner's ruling before code |
| T-255 | done RESEARCH_cpp_checks | S | check: dape's memory and disassembly views with lldb-dap (and gdb from its docs) | owner 2026-12-08 ("check 3 premise"), DESIGN feature map ("no memory view parity") | done when: lldb-dap's capabilities read from an `initialize`, `dape-memory` and `dape-disassemble` run against a stopped stub on the Mac, gdb's support cited from its docs (UNVERIFIED on Arch), the findings in a RESEARCH doc |
| T-256 | done RESEARCH_cpp_checks | S | check: clangd's include-cleaner (unused and missing includes) on deal.II code | owner 2026-12-08 ("check if 4 is noisy on deal.ii") | done when: `clangd --check` over step-1 and RMO-drafts' sources as configured and with both diagnostics on, counted per file and kind; each "unused" compiled without the line; each "missing" classed by the header it names; the findings in a RESEARCH doc; the owner's projects not modified |
| T-257 | done RESEARCH_cpp_checks | S | check: header / source switch, clangd's `switchSourceHeader` against projectile | owner 2026-12-08 ("check 5 in more detail"), D-004 | done when: both algorithms read from their sources, eglot's support looked up, both measured on the owner's Mac projects, deal.II's tree and a stub with a split and a stem mismatch, the findings in a RESEARCH doc |
| T-258 | done RESEARCH_cpp_checks | S | check: Emacs's built-in error patterns against ASan and UBSan output | owner 2026-12-08 ("check 6 emacs built-in error patterns") | done when: `compile.el`'s patterns read for sanitizer forms, a stub's output put through `compilation-mode` under this config, the matched lines and `next-error`'s stops recorded in a RESEARCH doc |
| T-259 | done (tier 1, no journal entry) | S | walkthroughs: the copy's `custom.el` with its lexical-binding cookie, and the job texts the rehearsal corrected | T-253 (0189) F1, F5 | done when: a copy starts without `*Warnings*` (the test checks the cookie); DESIGN's jobs read as the rehearsal saw them: W-2.1 `y`, W-2.5 `M-g f` in `src/total.cc`, W-2.6 the save prompt, W-2.9 hints on from the start, W-2.12 point on `Rectangle` and `M-RET` for new names (until O-139), W-3.1 the message's wording, W-3.11 ` :args` added at the end, W-3.12 `C-x C-a i` hides first, W-3.14 job 10's mark first, W-4.3 `b`, W-4.4 `circle (feature branch)`, W-4.6 no `s` |
| T-260 | done (tier 1, no journal entry) | S | walkthroughs: one spelling of a copy's path on the Mac | T-253 (0189) F2, D-271 | D-273 (O-137 (a)): the default copy folder `~/walk-W-n`; evidence: W-1 job 14's breadcrumb `project/./././.../src/main.cc : main`, "are the same file" messages in every group; done when: the ruled option built, W-1 job 14 rehearsed again |
| T-261 | done (tier 1, no journal entry) | S | `C-c l T`: clang-tidy's fixes formatted by the project's `.clang-format` | T-253 (0189) F7, D-094 | evidence: W-2 job 6, the braces clang-tidy inserted in `src/total.cc` were left unformatted (run-clang-tidy runs without `-format`); done when: the command passes `-format` (with `-style file` if the tool needs it), an ERT case reads the argument list, W-2 job 6 rehearsed again |
| T-262 | done (tier 1, no journal entry) | S | docs: `M-;` adds an end-of-line comment; `C-x C-;` comments the line | T-253 (0189) F8 | evidence: W-2 job 10, `M-;` on a code line appended `// `; done when: MANUAL and CHEATSHEET name both keys as they behave |
| T-263 | done (tier 1, no journal entry) | S | `emacs-cpp-namespace-program`'s default follows HOME | T-253 (0189) F9, D-097 | evidence: the default `~/opt/clang-change-namespace/bin/...`; under a copy's HOME `C-c l N` and `make doctor` (W-4 job 9: "27 ok, 1 FAIL") fail; done when: the default names the install path without `~` (the defaults files, D-055), `make doctor` passes under a copy's HOME |
| T-264 | waits on T-277 | M | refactor commands under a root reached through a link: `C-c l N`'s file pattern, `C-c l M`'s paths and message | T-253 (0189) F10, F11, F15, D-266 | tier 2 proposed; evidence: `C-c l N` changed nothing until the pattern named the database's spelling; clang-move compared true names (`Move.cpp` 87 - 108) and moved nothing for `/tmp/...` paths, moved the class with `/private/tmp/...`; the closing message named `../../../tmp/...`; done when: both commands pass each path in the spelling its tool compares, ERT cases with a linked root, W-2 jobs 11 and 12 rehearsed again; 2026-12-08 (0197): job 11 rehearsed with patch 0002's build: no crash, the list and `C-x s !` as written, the build fails on T-277; the message `src/main.cc and /tmp/.../src/main.cc are the same file` showed once (the list's pass opens the `/private` spelling) |
| T-265 | done 0192 | M | `C-c l M`: refuse what moves nothing or breaks the build; the new files in the project's style | T-253 (0189) F12, F13, F16; F17 moved to T-270 (D-274) | tier 2 proposed; evidence: an unqualified name (the prompt's default) wrote two empty files and said "Moved"; To header = From header emptied it; the new files had 2-space indentation (`-style` defaults to llvm); a whole-file move emptied the old header with no include, 3 files stopped compiling; done when: the command refuses a name list clang-move matches nowhere and a target equal to a source, passes `-style=file`; ERT cases; W-2 job 12 rehearsed again |
| T-266 | done 0195 | S | eglot: the quickfix offered only after point moves (a stale suggestion) | T-253 (0189) F6 | evidence: W-2 job 4, `C-c l a` offered no fix until point left and came back (keys queued, UNVERIFIED by hand); done when: reproduced by hand in a copy or withdrawn; if it holds, a report drafted for Emacs's eglot (the owner sends it); 2026-12-08 (0195): reproduced with keys through the command loop in a W-2 copy and a four-include file (3 of 3 runs): eglot reuses the code actions it kept when point arrived, made before clangd's diagnostics; report `docs/upstream/eglot-code-action-suggestion-stale.md`, sending it H-60; no config change |
| T-267 | waits on T-274 | M | reverter: an edited buffer's question after a diff, a lost edit, an undone edit left stale | T-253 (0189) F18, F19, F20, D-191 | tier 2; evidence: W-4 job 5, after `d` and quitting ediff the question came again ("Wrong type argument: window-live-p, nil"); on the first attempt the unsaved edit was gone 1.5 s after the question, the buffer reloaded, its answered mark set; after `C-/` the buffer was unmodified with the other branch's text and nothing reloaded it; done when: F19 reproduced or ruled out by a probe repeating the first attempt, each confirmed one fixed with an ERT case, W-4 job 5 rehearsed again; 2026-12-08 (0193): F18 ruled out (the rehearsal called the question directly, leaving the buffer queued; through the reverter's timer it is asked once); F19 reproduced: the second question came as a dialog and its "load disk" was pressed, so its fix is T-274; F20 fixed (D-279, ERT `emacs-cpp-reverter-undone-after-keep`, job 5 rehearsed: reloaded after `C-/`); found meanwhile: T-275 |
| T-268 | done (tier 1, no journal entry) | S | auto-save, backup and lock files out of project folders | T-253 (0189) F21 | D-276 (O-140 (c)); evidence: `src/#rect_impl.cc#` untracked in W-4's magit status; done when: the ruled settings, an ERT case reads them; 2026-12-08: `use-package files` in `lisp/init-project.el`, ERT `init-project-file-state-out-of-the-project` (the names, and an auto-saved buffer leaving only its file in its folder) |
| T-269 | waits on O-139 | S | a new file name in a file prompt is taken as typed | T-253 (0189) F14 | evidence: W-2 job 12, `rect.h RET` took `rectangle.h`; done when: the ruled option built or written, W-2 job 12 rehearsed again |
| T-270 | waits on H-59 | L | clang-move from the patched LLVM tree: a whole-file move keeps the old header with an include of the new one | D-274 (O-138 (c)), T-253 (0189) F17, D-097 | done when: `packaging/` builds clang-move with a patch (a lit or unit case of its own: every declaration moved with `-old_depend_on_new` leaves the old header holding only the include), `C-c l M` runs that build (the defaults files, `make doctor`), W-2 job 12 rehearsed again with the includers compiling; upstream report drafted; the Mac built and tested, Arch as an H item; 2026-12-08 (0194): patch 0001 and `packaging/clang-move/build.sh` (D-280), `ClangMove.MoveAllAddDependentNewHeader` fails before and passes after (16 / 16 in `build-tests`), the script's check fails with the stock tool; `emacs-cpp-move-program`, `make doctor`'s `move`; W-2 job 12 passes with a scratch build (the old header includes the new one, every target builds); report in `docs/upstream/`; the install in `~/opt` refused to the session, so the Mac's install and Arch's build are H-59 |
| T-271 | done (tier 1, no journal entry) | S | docs: dape's memory and disassembly views | RESEARCH_cpp_checks 1, owner 2026-12-08 ("3: memory views docs") | done when: MANUAL and CHEATSHEET name `C-x C-a m`, `C-x C-a M`, `m` / `M` in the Scope and Stack buffers, an instruction step in the disassembly; gdb's side marked unverified; 2026-12-08: MANUAL 10 (the keys, what was tried live with lldb and what was read from dape's code, gdb UNVERIFIED), CHEATSHEET rows `C-x C-a m` / `M` |
| T-272 | waits on RMO-drafts:handoff 2026-12-08 | S | RMO-drafts: clangd's unused-include check over angled includes (`AnalyzeAngledIncludes`) | RESEARCH_cpp_checks 2, owner 2026-12-08 ("4: angled includes in RMO") | done when: a handoff to RMO-drafts asks for a `.clangd` with `Diagnostics: Includes: AnalyzeAngledIncludes: true` (MissingIncludes left off), with the 6 findings and their compile checks; this row then `waits on RMO-drafts:T-nnn`. Handoff written 2026-12-08 at RMO-drafts 5c19aeb: its 4 lines asked, step-1's 2 copies informational; compile checks rerun, 0 errors each; a user config wins over `.clangd` (`ConfigProvider.h` 84) |
| T-273 | waits on H-59 | M | clang-change-namespace: a crash when a source with an anonymous namespace runs before another | T-264 (0191), D-097, D-094 | found 2026-12-08 rehearsing W-2 job 11 once D-277's pattern matched: the patched tool dies in `isDeclVisibleAtLocation` (bus error 10 / exit 139); on the shapes copy (geo::util -> geo::calc, without `-i`) `circle.cc` then `total.cc` exits 139, `circle.cc` then `main.cc` 138, the other orders and `total.cc` alone 0, all six sources crash at `total.cc`; `circle.cc` holds an anonymous namespace inside `geo` (the trigger UNVERIFIED); every project not reached through a link already matched the pattern, so `C-c l N` crashes there too (UNVERIFIED on the owner's projects); done when: the cause found in the tool's source, patch 0002 in `packaging/clang-change-namespace` with build.sh's check running the crashing pair, installed in `~/opt` on the Mac, W-2 job 11 rehearsed again; Arch's build an H item; 2026-12-08 (0197): cause found: `UsingDecls`, `UsingNamespaceDecls`, `NamespaceAliasDecls`, `BaseCtorInitializerTypeLocs`, `ProcessedFuncRefs` (`ChangeNamespace.h` 153 - 166) kept nodes of the previous translation unit's AST; an anonymous namespace's implicit using-directive was read in the next one; patch 0002 clears them; `build.sh` applies both patches, its new check (a reduced pair: exit 138 / 139 in 5 of 5 runs before, 0 in 10 of 10 after) passes; built in the scratchpad (the install in `~/opt` is H-59); W-2 job 11 rehearsed: no crash, its build fails on T-277 |
| T-274 | open | S | reverter: its question as a dialog after a mouse or frame event | T-267 (0193), D-191 | evidence: W-4 copy 2026-12-08, the question asked after ediff's control frame closed came as a dialog, and its "load disk" dropped the edit (F19); `use-dialog-box-p` (`subr.el` 4134) picks a dialog when the last input is a mouse or frame event; done when: D-282 built (O-142 ruled (a) 2026-12-08: the minibuffer always), an ERT case with a mouse event as the last input, W-4 job 5 rehearsed again |
| T-275 | done (tier 1, no journal entry) | S | reverter: `d` compares with the file on disk, not a recent auto-save | T-267 (0193), D-191 | evidence: W-4 copy 2026-12-08, `d` after an auto-save asked "Buffer has been auto-saved recently.  Compare with auto-save file?" (`ediff-current-file`, `ediff.el` 380); `y` compared the buffer with its own auto-save, not with the file the checkout changed; done when: `d` compares with the file without that question, an ERT case, W-4 job 5 rehearsed with an auto-save; fixed 2026-12-08: `d` binds the buffer's `buffer-auto-save-file-name` to nil around `ediff-current-file`, which then asks nothing and compares with the file; ERT `emacs-cpp-reverter-diff-with-the-file` (failed before: the auto-save question asked); W-4 job 5 rehearsed in a fresh copy with an auto-save: no auto-save question, ediff's buffers `FILE=.../src/rect_impl.cc` and the buffer, then `q` `y` `C-/` left main's text, unmodified |
| T-276 | open | S | `make test` stopped once in `init-writing-pdf-export`: pandoc killed by signal 9, Emacs exit 255 | T-173 (0196) | found 2026-12-08 20:10 on the Mac: the suite ended after 277 of 298 with `error in process sentinel: emacs-cpp: pandoc failed (exit 9)` and make's `Error 255`, no ERT summary; no Emacs crash report, no jetsam kill in `log show` 20:08:30 - 20:10:30 (cause UNVERIFIED); the 19 `init-writing-pdf` tests alone passed (31.8 s) and the full rerun passed (298, 0 unexpected, 141.5 s); done when: the signal's sender found or the abort reproduced, or withdrawn after 5 full runs without it |
| T-277 | open | M | clang-change-namespace: a nested namespace definition (`namespace geo::util {`) loses its outer names | T-273 (0197), D-097 | found 2026-12-08 rehearsing W-2 job 11: `geo::util` -> `geo::calc` rewrote `namespace geo::util {` in `total.h` and `total.cc` as `namespace calc {` (the code in the global namespace; the build: `use of undeclared identifier 'Shape'`, `no member named 'calc' in namespace 'geo'`); the same with patch 0001 alone (a reduced pair, the order that does not crash); upstream `main`'s `ChangeNamespace.cpp` is 23.1.7's (no nested-definition handling); MANUAL 8 warns meanwhile; done when: the cause found in the tool's source, the clangd-index-nav package's next patch with a nested definition in the PKGBUILD's `_check_tools` (D-283), W-2 job 11 rehearsed again (its text then names the LLVM formatting of moved code and `C-c l f`, DESIGN's `C-c l N` decision), the upstream draft extended |
| T-278 | waits on H-59 | M | clang-move and clang-change-namespace built in the clangd-index-nav package, installed to `/opt/clangd-index-nav/bin` | D-283, D-097, D-280, D-240, T-270, T-273 | owner 2026-12-08: "Clearly if clangd-index-nav is installed to /opt, then so should clang-change-namespace and clang-move", then "(a)"; tier 2; done when: the package builds both tools from its pin with the three patches as 0053 - 0055 (pkgrel 3); the PKGBUILD's `check()` and `build-macos.sh` both run the three reproductions on the built tools (`_check_tools`); `make clangd-install` copies them with clangd to `/opt/clangd-index-nav/bin` and refuses a build without them; `emacs-cpp-move-program` and `emacs-cpp-namespace-program` default to those paths and `make doctor`'s messages name `make clangd`; `packaging/clang-move/` and `packaging/clang-change-namespace/` removed; met when the Mac build passes its checks, ClangMoveTests and ChangeNamespaceTests pass, `make test` passes, W-2 jobs 11 and 12 are rehearsed with the session's build; the installs are the owner's (H-59 on the Mac, H-55 on Arch); 2026-12-09 (0198): built on the Mac (24 min 14 s, the three checks pass, the tools 41 MB each), ClangMoveTests 16 / 16, ClangChangeNamespaceTests 73 / 73, `make test` 301 with 0 unexpected, W-2 job 12 passes and job 11 does not crash (its build fails on T-277); the Mac's install is H-59, Arch's build H-55 |

- T-005: done when: preset build errors jump to source. Code and tests: 0021 (C-c p c
  o / c c / c t on the active preset from any buffer, D-035). Left: the owner's RMO
  check. Owner 2026-10-08: RMO check passed (v0.2.0, 0022).
- T-006: dape `gdb-preset` (D-031, D-032); done when (agreed 2026-10-08): in RMO with
  the `debug` preset, `C-x C-a d gdb-preset RET`, picking `main`, builds it and stops at
  a breakpoint in `src/main.cc` with stack, Locals (incl. `opts`) and a watch shown;
  step over, step in and quit work, no gdb left; with `emacs-cpp-debug-lazy-symbols` t
  the first stop takes about 2 s instead of 17 s; ERT covers program choice, gdb
  arguments, refusals and a toy session; make check / make test pass. Code and tests:
  0019. Owner's first RMO try: no program offered (build/debug never built); targets
  now come from build.ninja (D-033, 0020). Owner 2026-10-08: RMO check passed
  (v0.2.0, 0022).
- v0.4 rows (opened 2026-10-08, owner): T-007 also covers inlay hints, which eglot 31
  already turns on in every managed buffer; `C-c l I` toggles them. T-007 done when:
  every D-004 letter under `C-c l` runs its command (test), which-key lists them.
- T-016: done when: in a git file buffer, changed lines are marked in the right
  fringe (margin in a terminal), refreshed after magit stages or commits; test on a
  toy repository.
- T-017: done when: C++ buffers show the project-relative path and the function at
  point in the header line; test on a toy project.
- T-018 (opened 2026-10-08, O-19): needs `sudo pacman -S tree-sitter-python pyright
  python-debugpy` (owner). Done when: `.py` files open in `python-ts-mode` (startup
  stops with the fix if the grammar is missing, as for C++); eglot starts pyright in
  Python files of a project (`pyproject.toml`, `setup.py` or a git root), not in files
  outside one; `M-.` and `C-c l r` work through it; dape's `debugpy` config stops at a
  breakpoint in a toy script; the C++ tests unchanged; make test / make check pass.
- T-019: done when (agreed 2026-10-08): a clangd unit test asks a header's command
  before the project broadcast and gets the includer's; ClangdTests all pass; pkgrel 4
  carries 0006; S9 rerun on RMO (owner): header first 10 / 10 from the index, 0
  errors, decision under 1.5 s after opening; make test passes. Code, tests, package:
  0028. S9 run 2 (pkgrel 4): 10 / 10 from the index, 0 errors, but 1.48 - 1.56 s
  (5 of 10 over 1.5 s); owner chose patch 0007 (0029, pkgrel 5), same done-when.
  S9 run 3 (pkgrel 5, owner 2026-10-08): 10 / 10 from the index, 0 errors, 0.91 -
  1.02 s after opening; make test 42 / 42 with pkgrel 5. Done.
- T-020 (opened 2026-10-08 by the code review, 0031): patch 0008 for the local clangd:
  `includerOf` looks up a known includer before waiting for the compile database (no
  stall while its broadcast thread is busy with another project, nor for headers that
  have no includer); the load counter's increment and decrement paired in one place;
  the long doc comment of 0007 wrapped at 80 columns. Done when: ClangdTests pass, a
  unit test shows a known includer answered while the database is busy, pkgrel 6
  built, S9 unchanged on RMO (owner). Owner 2026-10-09: build now. Built 2026-10-09
  (0041): ClangdTests 1413 / 1413 on macOS with the new test (fails without the
  change), PKGBUILD pkgrel 6, `build-macos.sh` builds it. Owner 2026-10-09 went
  straight to pkgrel 7 (0008 and 0009) on Arch; S9 run 4 on RMO: header first 10 / 10
  from the index, 0 errors, 0.85 - 0.90 s after opening (run 3: 0.91 - 1.02 s). Done.
- T-021 (opened 2026-10-09, D-050): make the config start and test cleanly on the
  owner's Mac (DESIGN 3 macOS observations). Known so far: `init-cmake.el` names only
  `/usr/share/emacs/site-lisp` (MacPorts: `/opt/local/share/emacs/site-lisp`);
  `${hostSystemName}` in presets is an error outside GNU/Linux; a build-script test
  fails on `/var` vs `/private/var`; the other 14 failures not yet examined (most may
  follow from the startup stop). Tier 2. PROPOSED done when (owner to agree): Emacs
  starts on the Mac with no errors; `make test` passes there except tests that need
  gdb or the patched clangd, which skip with a reason until T-022 / T-023 are done;
  `make test` still passes on Arch. Agreed 2026-10-09. Built 2026-10-09 (0034): the
  Mac part is met (startup clean, the gdb tests skip, the rest pass). Arch
  2026-10-09: `make packages && make test` 54 / 54, none skipped. Done.
- T-022 (opened 2026-10-09, D-051): `lldb-preset` in `lisp/init-debug.el`, built like
  `gdb-preset` from dape's `lldb-dap` configuration; lldb-dap from the Arch `lldb`
  package and, on macOS, the MacPorts `lldb-23` port (D-053; its installed name not yet
  checked). Tier 2. PROPOSED done when (owner to agree): `C-x C-a d lldb-preset RET`
  picks a target of the active preset, builds it, stops at a breakpoint and steps, on
  Arch and on the Mac; a missing lldb-dap refuses the session with the fix; an ERT
  test like `init-debug-gdb-preset-builds-stops-and-steps` covers it; the gdb tests
  are unchanged; make test passes on Arch. Agreed 2026-10-09. Built 2026-10-09
  (0035): on the Mac the session test passes (3 of 3 runs) and the refusal test.
  Arch 2026-10-09 (lldb 23.1.1, `/usr/bin/lldb-dap`): make test 54 / 54, the session
  test 3 of 3 runs, the refusal and gdb tests pass. Done.
- T-023 (opened 2026-10-09, D-052): a script (NEW, proposed
  `packaging/clangd-index-nav/build-macos.sh`) doing the steps of `docs/CHEATSHEET.md`
  macOS item 6: download the 23.1.1 tarball into `packaging/clangd-index-nav/`
  (git-ignored), check the PKGBUILD's sha256, apply every patch the PKGBUILD lists,
  build clangd and the builtin headers with MacPorts cmake and ninja, check both hidden
  flags, install to `~/opt/clangd-index-nav`. Tier 2. PROPOSED done when (owner to
  agree): run by the owner on the Mac, it installs a clangd that lists
  `--navigation-from-index` and `--header-flags-from-index`; a wrong checksum, a patch
  that does not apply or a missing tool stops it with the reason;
  `init-cpp-patched-clangd-navigates` passes on the Mac with that clangd; the steps in
  CHEATSHEET are replaced by a pointer to the script. Agreed 2026-10-09. Built
  2026-10-09 (0036): a test run into scratch directories (owner's tarball, no
  download) installed a clangd with both flags, and the test passes with it; the
  failure paths stop with the reason; left: the owner's run to `~/opt`.
  Run to `~/opt` on the Mac at the owner's request (0086: "Rebuild clangd"), again for
  `clangd-indexer` (0098). Done.
- T-024 (opened 2026-10-09, owner): consider separate initialization files per
  platform, with different defaults (Linux: gdb, macOS: lldb). Today the platform
  differences are `system-type` branches inside the modules: cmake-mode's directory
  (`init-cmake.el`), eglot's file watches (`init-cpp.el`, D-054), lldb-dap's path
  (`init-debug.el`), `${hostSystemName}` (`emacs-cpp-presets.el`). Touches the load
  model (DESIGN 5: module order is the contract; one `use-package` form per package).
  PROPOSED done when (owner to agree): a DESIGN section rules between per-platform
  files and inline branches, lists every platform branch, and names how the default
  debugger is chosen at `C-x C-a d`; code only after that ruling. Ruled 2026-10-09
  (D-055): separate files for defaults only, platform differences stay in the
  modules; the code's done-when is proposed in D-055.
- T-025 (opened 2026-10-09, owner): research functional alternatives to pyright and
  debugpy on macOS; evaluate performance and stability. Seen so far: pyright exited
  when Emacs ran out of file descriptors (fixed by D-054); the debugpy test failed
  twice under load because dape waits a fixed 3 s for the adapter (0034). Candidates
  to check, not yet verified: basedpyright, python-lsp-server, jedi-language-server,
  Astral's ty, Meta's pyrefly; for debugging, other DAP adapters for Python if any.
  PROPOSED done when: `RESEARCH_python_macos.md` with, per candidate on the Mac,
  startup, memory, `M-.` / rename / diagnostics on a toy and a real project, and
  failures over repeated runs (idle and under load); verdicts then ruled in DESIGN.
  Round 1 2026-10-09 in `RESEARCH_python_macos.md`: six servers on three projects
  (no crash in 64 sessions; ty fastest but blind to user site-packages, pyrefly's
  references limited to the open file, pylsp the only ported alternative); debugpy
  misses dape's 3 s wait 7 of 10 times under load. Left: the items of its section 4.
  Round 3 2026-12-07 (its section 5): the server item settled by D-180 - D-182 (ty);
  debugpy started within dape's wait 10 of 10 times with 11 cores busy (median 2.61 s,
  slowest 2.80 s) and the suite's session stopped 5 of 5 times loaded; O-129 asks
  whether that closes the row; ruled (c) the same day (D-259): closed.
- T-026 (opened 2026-10-09, owner): research a setup wizard like Doom Emacs's `doom
  doctor` / `doom install`: initialize the submodules and `make packages`, offer to
  build the patched clangd (makepkg on Arch, `build-macos.sh` on macOS) and set
  `emacs-cpp-clangd-program`, back up `~/.emacs` and `~/.emacs.d`, create the two
  symlinks, and check the system tools per platform. Touches the owner's live
  configuration (DESIGN 4 principle 5) and adds a network step (D-014).
  PROPOSED done when: `RESEARCH_setup_wizard.md` describing what doom's commands check
  and do, the checks this config needs on Arch and macOS, a dry-run mode, how a
  backup is restored, and shell vs Emacs Lisp; a DESIGN ruling before any code.
  Written 2026-12-07 (`RESEARCH_setup_wizard.md`, sources read); options O-130, ruled
  (a) + (c) the same day (D-260): T-226, T-227.
- T-027 (opened 2026-10-09, owner; O-24 b): further load measurements, macOS included
  in DESIGN 11. First number: startup 0.77 - 1.23 s on the Mac under load 4 (0034)
  against 0.15 s on Arch (D-038). PROPOSED done when: `scripts/measure-startup.sh`
  on both machines idle (10 runs each) plus the first `M-.` and memory on RMO, the
  numbers in DESIGN 11 per platform, and O-24 (b) put to the owner with them. Mac
  part measured 2026-10-09 (0038): startup, first `M-.` stock / patched, memory, in DESIGN
  11; O-24 (b) has the numbers. Arch 2026-10-21 (0091), run by the session: in DESIGN
  11; O-24 (b) was ruled already (D-057). Done.
- T-028 (opened 2026-10-09, owner): code review of `lisp/init-debug.el` and
  `lisp/emacs-cpp-presets.el` for simplicity and against hardcoded or brittle parsing
  (the build.ninja regular expressions, which already broke on CMake 3.31 in 0034;
  the preset macro expansion; the platform paths). D-033 rejected CMake's file API
  before; the review may reopen it. PROPOSED done when: a review journal entry with
  findings, each taken or not taken with a reason, and the taken ones fixed with
  tests. Done 2026-10-09 (0037): preset conditions, `$env{}` as CMake, lldb-dap by
  name, one build step; the file API instead of build.ninja is O-25.
- T-046 (opened 2026-10-10, D-072): code-cells and ESS as submodules, configured. Tier
  2. Done when (agreed 2026-10-10): `lib/code-cells` (b99013b) and `lib/ess` (v25.01.0,
  `load-path = lisp`, `info = doc/ess.texi`) are submodules and `make packages` builds
  them without errors; `.R` files open in `ess-r-mode`, no eglot for R; in
  `python-ts-mode` and `ess-r-mode` buffers `code-cells-mode` is on: `C-c C-c` runs the
  cell at point in the buffer's REPL (`run-python` or R, started if needed, R in the
  project root without a question), `M-n` / `M-p` move between cells, `C-c % s` runs and
  steps, Python's send-buffer stays on a key; ERT: Python and R cells share state (cell
  2 sees cell 1's variable; R tests skipped with a message where R is missing), the
  keys, `ess-r-mode` for `.R`, R's start directory; `make test` passes on Arch; MANUAL,
  cheat sheet, README (R from pacman `r` / MacPorts `R`), DESIGN 12 updated; startup
  median on Arch within D-057's budget; owner: an RMO R script and a plotting script
  with `# %%` cells run cell by cell. Built 2026-10-10 (0047): all met but the owner's
  RMO check; startup median 0.161 s.
- T-049 (opened 2026-10-11, D-074): the go-to-anything command in
  `lisp/init-completion.el` (`consult--multi`, sources as D-074) on the key O-31
  rules (D-076: `M-o`), with D-077's speed settings. Tier 2. Done when (proposed
  2026-10-11, owner agrees before code): `M-o` opens one prompt from any buffer;
  buffers, recent files, bookmarks and the project's files (listed before the
  prompt opens, S11 run 2 finding 3) from the first key, clangd symbols from the
  third, no request for an empty input, commands and project roots behind narrow
  keys; D-077's settings bound only around the prompt; `make test` covers the
  sources, the empty-input rule and the key; S11 run 2's criteria hold on RMO when
  `prompt.sh`'s timing is repeated against the shipped command; owner's hand check
  on RMO and the deal.II tree. Agreed 2026-10-11. Built 2026-10-11 (0050): all met
  but the owner's S11 run 3 on RMO and hand check; 80 tests; startup median 0.179 s.
  S11 run 3 PASS 2026-10-11 (0051): opening 54 - 74 ms, keys 2 - 30 ms, symbols
  122 - 150 ms on RMO. Owner's hand check 2026-10-11: pass. Done.
- T-120 (opened 2026-10-21, D-140): the Python server per platform, ty on Arch.
  Tier: 2. Done when (agreed by the owner 2026-10-21: "Agree"):
  1. `emacs-cpp-default-python-server` (NEW) in `lisp/defaults-gnu-linux.el`
     (`("ty" "server")`) and `lisp/defaults-darwin.el` (`("pyright-langserver"
     "--stdio")`); `lisp/init-python.el` hands it to `emacs-cpp-lsp-server`; a
     missing program stops startup naming its package (Arch `sudo pacman -S ty`,
     macOS `sudo port install pyright`), as the search program does (D-081).
  2. Tests on the platform's server: `test/init-python-test.el`'s navigate-and-rename
     test (cross-file `M-.`, rename in both files) and `test/init-lsp-test.el`'s
     fswatch test (a registration gets an fswatch process, the server alive after
     3 s, none left after shutdown), renamed from pyright; a test that the defaults
     name the server.
  3. Text naming pyright as the server updated: `lisp/init-python.el`,
     `lisp/init-lsp.el`, `lisp/init-go-to-anything.el:167`,
     `lisp/emacs-cpp-eglot-fswatch.el` commentary, README (Arch install line, module
     table), `docs/CHEATSHEET.md:169`, `docs/MANUAL.md:432`; D-045 marked superseded
     in part.
  4. `make test` passes on Arch; startup within 10 ms of today
     (`scripts/measure-startup.sh 10`); the Mac's run is the owner's (pyright there,
     nothing changes but the defaults line).
  Built 2026-10-21 (0095): items 1 - 4 met on Arch; 146 tests; startup 0.182 s
  against 0.183 s. Done.
- T-123 (opened 2026-10-21, D-142): ty's return type inference, opt-in per project.
  Tier: 2. Done when (agreed by the owner 2026-10-21: "Agree T-123"):
  1. `emacs-cpp-ty-return-type-inference` (NEW defcustom, `lisp/init-python.el`,
     default nil, safe as a directory variable when a boolean; `ty` in its name since
     pyright, on the Mac, ignores it, owner 2026-10-21): non-nil makes the config
     answer ty's `ty` section with `(:configuration (:analysis
     (:return-type-inference "always")))`.
  2. `emacs-cpp-lsp-settings` (`lisp/init-lsp.el`) also takes a function for
     SETTINGS, called where eglot asks, so a project's `.dir-locals.el` decides
     (`((nil . ((emacs-cpp-ty-return-type-inference . t))))`);
     `eglot-workspace-configuration`'s default becomes a function joining the
     sections; texlab's settings (`lisp/init-latex.el`) unchanged.
  3. Tests (ERT, the real ty): in a temporary project with that `.dir-locals.el`,
     `reveal_type(ret())` shows `Literal[1]` in flymake's diagnostics, without it
     `Unknown`; the section is empty for a project that does not set it.
  4. MANUAL and CHEATSHEET name the switch and that it applies after `M-x
     eglot-reconnect`; `make test` on Arch; startup within 10 ms of today.
  Built 2026-10-21 (0097): items 1 - 4 met on Arch; 150 tests; startup 0.183 s. Done.
- T-133 (opened 2026-11-04, D-177): projectile's lists cached, checked by directory
  times. Tier 3 (owner 2026-11-05), spike S21 first. Proposed done when (after S21):
  1. `emacs-cpp-project-files` (NEW, `lisp/init-project.el`): `:around` advice on
     `projectile-project-files` (config code, no patch to `lib/projectile`): per
     root, the list and the modification times of the directories holding its
     files, their ancestors and their subdirectories git does not ignore (S21);
     served while all are unchanged or a changed directory's names differ only by
     Emacs's own lock, auto-save and backup names (S21 `m2`); listed anew
     (projectile's own cache off) otherwise.
     `projectile-invalidate-cache` (`C-c p i`) drops it as well.
  2. ERT tests in a temporary git repository: a second call lists nothing (the
     listing counted); a file created, removed or renamed outside Emacs, a new
     directory with a file, each seen by the next call; `C-c p i` empties it.
  3. Measured in batch Emacs on Arch, medians of 7: a call with the list current at
     most 10 ms on emacs-cpp (S21: 4.1) and at most 50 ms on deal.II's checkout
     (S21: 27.7); the first call as today. Editing 20 files lists nothing anew.
  4. `make test` passes on Arch; the Mac's `make test` an H-n.
- T-124 (opened 2026-10-21, D-143): ruff for Python without its server. Tier: 2.
  DEFERRED by the owner 2026-10-21: "Defer T-124 until performance with ty alone
  becomes an actual problem, due to additional maintenance overhead from ignore
  lists". Proposed done when, kept for then:
  1. `emacs-cpp-python-ruff-flymake` (NEW, `lisp/init-python.el`): a flymake backend
     that runs `ruff check --output-format json --stdin-filename FILE -` on the
     buffer's text (asynchronous, a running check replaced by the next), each finding
     a flymake diagnostic (warning, with ruff's code, `F401: ...`), added beside
     eglot's backend in Python buffers (after `eglot-managed-mode-hook`, since eglot
     sets `flymake-diagnostic-functions` to its own, eglot.el:2450). Both backends
     show (owner's question 2026-10-21): the codes the language server already
     reports are left out, `emacs-cpp-python-ruff-ignore` (NEW, default `("F821"
     "F841")`: undefined name, unused variable; ty reports both, checked on a test
     file; pyright the first as an error, the second as a hint over LSP,
     RESEARCH_python_ty 4a), passed as `--extend-ignore`; F401 (unused import) stays,
     ty did not report it there.
  2. `emacs-cpp-python-format` (NEW): `C-c l f` and Format Buffer in Python buffers
     run `ruff format --stdin-filename FILE -`, with a region `--range START-END`;
     only what differs is replaced, in one undo step (as `emacs-cpp-latex-format`,
     D-101); ruff's messages shown when it fails.
  3. ruff missing stops startup with its install command (Arch `sudo pacman -S
     ruff`, macOS `sudo port install ruff`), as the Python server does (D-140).
  4. Tests (ERT, real ruff): `import os` unused gives `F401` in flymake's
     diagnostics; `y  =  2` formats to `y = 2`; a region formats only its lines;
     the project's `pyproject.toml` `[tool.ruff]` settings apply (`--stdin-filename`).
     Speed on SymPy's `solvers.py` (3674 lines): diagnostics within 100 ms. `make
     test` on Arch; startup within 10 ms of today. Not covered: ruff's fixes as code
     actions (`C-c l a` stays the server's).
- T-126 (opened 2026-10-25, D-145): remove R and LaTeX. Tier: 2. Done when (agreed
  by the owner 2026-10-25): `lisp/init-r.el` and `lisp/init-latex.el` deleted;
  `lib/ess`, `lib/auctex` and `patches/auctex` removed; R cells dropped (Python cells
  stay); `C-c l b`, LaTeX yasnippet hooks, pdf-viewer defaults and the MacTeX PATH
  entry gone; tests adjusted, `make test` passes on the Mac; D-145 supersedes D-072
  (R part), D-090, D-101, D-103; O-39 closed; T-079 dropped; README, MANUAL,
  CHEATSHEET updated, `docs/CHEATSHEET-AUCTEX.md` and `docs/upstream/texlab-*`
  deleted. Built 2026-10-25 (0099): 142 tests, 139 passed, 3 skipped (gdb, ty) on the
  Mac; D-102 superseded too, `/usr/local/bin` left D-089's list with R. Done.
- T-125 (opened 2026-10-21, D-144): `make test` on the Mac (H-15 step 3) failed
  `emacs-cpp-eglot-fswatch-real`: a change of a file created moments before came as
  created (1), not changed (2); FSEvents keeps `Created` on recent files. Tier: 2.
  Done when (the owner's ruling 2026-10-21 named the fix and the check: "fswatch patch
  0005, verify per-path time map memory usage on larger projects"): patch 0005 in
  `packaging/fswatch-no-loss` (pkgrel 3); `check.sh` checks a change of a file created
  before the start and after a report, and a file created again; its memory measured
  on S18's tree; installed on the Mac; `make test` passes there. Built 2026-10-21
  (0098): the per-path map cost about 250 bytes per changed path and broke
  `check.sh`'s memory bound, so it holds inodes of files created since the start only
  (48 bytes each, old files nothing); 11 of 11 checks; 150 tests, 147 passed, 3
  skipped (gdb, ty). Done.
- T-122 (opened 2026-10-21, D-141): a match's gaps stay inside a word; `M-o`'s words
  match the file name. Tier: 2. Done when (agreed by the owner 2026-10-21:
  "Agree"); built 2026-10-21 (0096), items 1 - 4 met on Arch:
  1. `lisp/init-completion.el`: `orderless-flex` replaced in
     `orderless-matching-styles` by `emacs-cpp-orderless-in-word` (NEW): the letters
     in order, a gap only over letters and digits (never a separator); tier 3 of
     `emacs-cpp-match-tier` is that match, no longer "anything else".
  2. `lisp/init-go-to-anything.el`: `emacs-cpp-go--highlight-first` compiles each
     word so it matches within the last path component (`/` never crossed); a word
     with `/` matches the part after its last `/` in the file name and the parts
     before in the directories, in order. Symbols are untouched (clangd matches them).
  3. Tests (ERT): `ect` misses
     `~/source/repos/RMO-gross-pitaevskii/include/rmo/gpe/metric.h` in `M-o` and in
     `C-x b`-style prompts, `metric` and `gpe/met` find it, `gpe` alone does not;
     D-120's 15 tier rows still hold; `C-x C-f` keeps partial-completion.
  4. Speed: a key's filtering of RMO's file list (projectile's, all files) timed in
     batch before and after, within S11's 100 ms for a key's first screen; `make
     test` passes on Arch; startup within 10 ms of today.
- T-121 (opened 2026-10-21, D-140 (c), deferred by the owner): ty on the Mac. Install
  (a local port, RESEARCH_python_ty 7, or Astral's binary), then the measurements of
  RESEARCH_python_ty 4b there and round 1's user site-packages case. Steps written
  as an H-n item when the owner takes it up.
- T-119 (opened 2026-10-21, D-127, S18 PASS): the fswatch backend in the config.
  Tier: 2 (the spike passed). Done when (agreed by the owner 2026-10-21: "Agree
  T-119"):
  1. DESIGN 7.1 rewritten for the built-in eglot, in the shape of S18's `dedup` mode;
     contradicted text of 7.1 / 7.2 marked superseded.
  2. `lisp/emacs-cpp-eglot-fswatch.el` (NEW), written fresh (spike code not
     promoted): `eglot--watch-globs` overridden by one patched fswatch per
     registration and root; URIs from the root's URI and the relative path; a filter
     call's records merged per path; globs matched by one regexp each; the processes
     end with their registration and with the server.
  3. The fswatch program per platform in the defaults files (D-055); a missing or
     unpatched one refuses at startup with the command that installs it (D-127).
  4. `lisp/emacs-cpp-eglot-watch.el`'s kqueue advice (D-121) removed with its tests,
     since `file-notify` no longer carries eglot's watches; its other duties checked
     and kept or moved.
  5. ERT tests with the real fswatch on a temporary tree: created, changed and deleted
     files reported with the right types; a registration's end and the server's
     shutdown leave no process; the refusal names the fix.
  6. Startup within 10 ms of today (`scripts/measure-startup.sh 10`); on Arch S18's
     runner against the shipped backend (a new mode) passes its five criteria; the
     Mac run is the owner's.
  Built 2026-10-21 (0094): items 1 - 6 met on Arch; 144 tests; startup 0.182 -
  0.184 s against 0.182 - 0.183 s; S18 run 5 `shipped` 48 - 49 ms per 1000 records
  (limit 50, thin margin). Item 2 hooks the registration methods, not
  `eglot--watch-globs` (DESIGN 7.1 as built). Waits on the owner's Mac run (H-15).
  Mac 2026-10-21 (0098, the session): S18 run 6 `shipped` PASS (2 ms per 1000
  records, ready 0.07 s); `make test` failed once on `Created` (T-125, D-144), passes
  with fswatch pkgrel 3. Left: H-15's mouse buttons (T-067), not T-119's.
- T-118 (opened 2026-10-21, D-130, D-131): a project's library index reaches clangd.
  Tier: 2. Done when (agreed by the owner 2026-10-21: "Agree T-118"; item 4's indexer
  by D-133):
  1. A project naming `dealii` in `.dir-locals.el` (`emacs-cpp-project-libraries`,
     NEW) gets `--index-file=<path>` in `emacs-cpp-presets--clangd-command`
     (`lisp/emacs-cpp-presets.el`), the path from `emacs-cpp-library-indexes` (NEW, an
     alist set in `lisp/defaults-gnu-linux.el` and `lisp/defaults-darwin.el`, D-055).
  2. When that clangd connects, a `workspace/symbol` probe for the library's probe
     symbol (stored with the index, item 4), every 0.5 s until a result lies in the
     library's sources, at most 10 s (D-131 as amended: the first reply is always
     empty).
  3. Diagnostics, each with an ERT test: (a) a library unknown to
     `emacs-cpp-library-indexes`: eglot refused, the error names the library and the
     variable; (b) the index file missing or unreadable: refused, the error names the
     path and the command that builds it; (b2) the file does not start with `RIFF`:
     refused likewise (clangd would load it as an empty index without a word); (c)
     clangd's `Can't open` or `Bad index file`
     on its stderr: one `display-warning` per server with clangd's line; (d) the
     index's version stamp (NEW, written next to the index when it is built) differs
     from the installed library's version (pacman / MacPorts): a warning naming both;
     (e) the probe fails, times out or finds nothing in 10 s: a warning with the
     error or "no symbol from <library>", saying that `M-.` gives declarations until
     clangd loads the index on its own.
  4. `make library-index LIBRARY=dealii` (NEW) builds the index offline as S10's runner
     does (written fresh, not promoted), with its stamp (library version, probe
     symbol); `make help` lists it.
  5. `make test` passes on Arch; on RMO with the shipped config, `M-.` on a deal.II
     call in a source opened 2 s earlier lands in deal.II's `.cc` (owner's hand check).
  Built 2026-10-21 (0092): items 1 - 4 met, `make test` 141 of 141 on Arch; the
  end-to-end check on the S10 copy of RMO passes with the system and the patched
  clangd. Optional throughout (owner 2026-10-21): test
  `emacs-cpp-library-index-optional`. pkgrel 10 installed (owner, 2026-10-21); the
  index rebuilt with it. Left: the owner's hand check on RMO (H-14).
- T-117 (opened 2026-10-21, D-130, owner: "research patch clangd for waiting for
  library index, and possible downsides"): research a clangd patch so that the first
  `M-.` after an open waits for a static index still loading (S10 run 2, criterion
  1). Tier: research (findings in a RESEARCH doc, verdict to the owner). Done when:
  the loading path read in clangd's source, the patch's shape and its downsides
  written with evidence or marked UNVERIFIED, the ruling asked as an O-n. Done
  2026-10-21: RESEARCH_library_sources_index 7, O-73.
- T-116 (opened 2026-10-20, D-127): spike S18, an fswatch backend over the built-in
  eglot on both machines (`spikes/s18-fswatch-backend`, NEW). Tier: 3 (spike first).
  Built 2026-10-20 (0087): RUN.md, pass criteria proposed; Mac dry run 5 of 5
  (20000 of 20000 changes with Emacs blocked, 7 - 9 ms per 1000 records; Emacs's own
  watches: 0, kqueue refuses at 975). Criteria confirmed by the owner; the owner's
  own run was on the Mac too (run 3, 5 of 5). Owner's Arch run 2026-10-20 (0089):
  FAIL on cost only (194 ms per 1000 records, at most 50). Session's run 2 on Arch
  2026-10-21 (0090): PASS in mode `dedup` (URIs from the root's, records merged per
  path; 37 - 39 ms). Owner's Mac run 4 2026-10-21 (0093): PASS, 2 ms. Done; the
  build is T-119. Corrected 2026-11-03 (O-80): the Mac's figures (7 - 9 ms, 2 ms) read
  41.7 times too small; measured 2026-11-04 (D-164, 0114): 61 - 64 ms.
- T-115 (opened 2026-10-20, review 0084 fold-in): `lib/load-path.el` still named the
  removed `lib/eglot` after D-121 until `make packages` ran again, and the session
  loaded the old eglot (1.24); `init-packages-are-built-and-fresh` does not see a load
  path naming a directory that is no submodule. Proposed tier 1: the test checks
  that every load-path entry is a submodule's; the owner removes the untracked
  `lib/eglot/` (H-11; the owner removed it 2026-10-20). Owner 2026-10-21: tier 1.
  Done (tier 1): `init-load-path-names-only-submodules` compares lib/load-path.el's
  directories with the current submodules' both ways; fails naming a stale entry
  (checked with an injected `eglot`); `make test` 136 of 136 on Arch.
- T-114 (opened 2026-10-20, 0084 review:B-3 - review:B-5, deferred by the owner): send the
  drafted upstream reports and patches in the review's order: treemacs and
  clang-change-namespace first, then consult, projectile, yasnippet-snippets,
  consult-eglot's ordering half; clangd 0009, 0010, then 0005 - 0008 squashed, then
  0001 - 0004 as an RFC (answer review:B-5a's staleness question in 0001's message); fswatch
  0002 and 0004 (O-70). Each accepted one deletes a patch file here (D-116).
- T-113 (opened 2026-10-20, D-125): spike S17, compiled `lisp/`
  (`spikes/s17-compiled-lisp`). Tier: 3 (spike first). Mac dry run 2026-10-20
  (0084): bytecode free, native modules +510 ms (they load magit). Owner's Arch run
  2026-10-20: FAIL, native +222 ms, bytecode -9 ms (`RESULTS.md`). Session's runs 2, 3
  on Arch 2026-10-21 (0091): the JIT's own Emacs lacks init.el's use-package settings
  and loads every deferred package; with them at compile time PASS (0.194 against
  0.199 s); criteria confirmed by the owner 2026-10-21. Run 4 (benchmarks): little
  gain without D-124. Closed 2026-10-21 by D-134 (owner: "O-74 keep current interp"):
  no build step; the spike stays as the starting point of a revisit.
- T-112 (opened 2026-10-20, D-124): spike S16, the match tiers as a function
  (`spikes/s16-match-function`). Tier: 3 (spike first). Mac dry run 2026-10-20
  (0084): spec and agreement hold, faster only compiled. Owner's Arch run 2026-10-20
  (0089): PASS byte and native, FAIL interpreted; criteria confirmed by the owner.
  Closed 2026-10-21 by D-134: with `lisp/` interpreted the function is slower than
  today's regexps, so it is not built.
- T-111 (opened 2026-10-20, D-123, 0084 review:B-1): the Arch clangd package at the
  installed LLVM's version through `make clangd`. Tier: 2 (owner ruled). Done when:
  as D-123. Built 2026-10-20 (0085) on the Mac: the two refusals tested, `make
  test` passes. On Arch 2026-10-20 (0089): `clangd-index-nav 23.1.3-9` installed
  (`pacman -Q`, read by the session). Owner 2026-10-21: done.
- T-110 (opened 2026-10-20, D-121, O-69 (c) + (d)): drop the vendored eglot; the
  macOS watch fixes as config Lisp. Tier: 2. Done when (agreed 2026-10-20, owner
  adding "also remove vendored xref": none exists, 0003 goes with eglot): submodule
  `lib/eglot` and `patches/eglot/0001 - 0003` removed, `make packages` 33 packages, 6
  patches, 9 manuals, both machines on Emacs 31.1's eglot 1.24.31 with its manual
  listed once; `lisp/emacs-cpp-eglot-watch.el` (NEW), loaded from init-lsp's eglot
  form on macOS only, carrying 0001 / 0002 as advice and refusing loudly at load for
  any eglot but 1.24.31; init-lsp's type-definition click on
  `eglot-find-typeDefinition`; tests: the module off on Arch, the shipped profile on
  the built-in eglot, 0001 / 0002's tests with the advice switched on (on Arch too),
  the finders with built-in names; `make test` on Arch, the Mac's by the owner;
  docs. Done 2026-10-20 (0083): `make test` 133 / 133 (Arch); both watch tests fail
  with the advice stubbed out; project-only watches on both platforms (owner, after
  pyright died on Arch's library watch). Left: the Mac's `make test`.
- T-109 (opened 2026-10-20, D-120): LSP 3.18 matching with tiers on the Emacs side.
  Tier: 2. Done when (proposed 2026-10-20, owner to agree): orderless's matching
  styles literal, regexp, initialism and flex, case always ignored
  (`orderless-smart-case` nil, `completion-ignore-case` t), `C-x C-f` unchanged
  (`partial-completion`); `M-o`'s static sources filtered by orderless's compiler
  (consult's regexp compiler replaced, the first-100 highlighting kept); a tier
  function (NEW, `emacs-cpp-match-tier`) and a stable sort by tier for vertico's
  prompts and `M-o`, `M-o` sorting within each source and leaving symbol sources in
  clangd's order. ERT: `eto` finds `Vector.cc` in `C-c p f` and `M-o`, below
  `ectorial.h`-style unbroken matches; `VT` and `vt` find `VectorTools.cc`; tier
  order on a fixed list; `M-o`'s groups stay in source order; `C-x C-f` still
  completes `/u/s/e`. Speed: S11's harness (`spikes/s11-go-to-anything`) on RMO on
  Arch (D-057) meets run 2's criteria: opening under 150 ms, each key's results
  under 100 ms; `make test`. DESIGN D-120, journal. Agreed 2026-10-20. Built
  2026-10-20 (0082): `make test` 132 / 132 (Arch). Done 2026-10-20: S11 run 6 on RMO
  PASS (opening 88.6 - 101.0 ms, keys at most 87.8 ms); the Mac's `make test` when
  next there (D-058).
- T-108 (opened 2026-10-19, D-119, S15 PASS): clangd patch 0013, rule R4 written
  fresh (`spikes/s15-mid-word-rank/RESULTS.md`, Decision) with clangd unit tests,
  pkgrel 9, a Mac rebuild. Tier: 2. Done when (agreed 2026-10-19): patch 0013 in
  `packaging/clangd-index-nav`: matches contiguous from a word start keep their
  order; scattered fuzzy and mid-word matches follow by the share of the name they
  cover (doubled at a word end), in Dex, MemIndex and `getWorkspaceSymbols`; a
  second-tier score -1 / (1 + score), replacing 0012's -1 times quality and minus
  1e6; behind `middleMatch`, no new field or Emacs option. Unit tests: the tiers and
  coverage scores; on a toy index `ector` puts `Vector` before an `E` + `Ctor`
  constructor and keeps quality order among mid-word matches; a limit keeps the best;
  code completion unchanged; the other ClangdTests pass. pkgrel 9: `makepkg -si`
  (Arch), `build-macos.sh` (Mac); `make test` on both; terminal check on RMO:
  `C-c l s ector` shows `dealii::Vector` first. Built 2026-10-19 (0081): patch 0013,
  ClangdTests 1426 passed (Arch), pkgrel 9 built from the clean tarball; left: the
  owner's install (`pacman -U`), `make test` with it, the RMO check, the Mac build
  and `make test`.
  Mac 2026-10-20 (owner: "Rebuild clangd and fswatch"; 0086): `build-macos.sh` applied
  0001 - 0013 to 23.1.3, both hidden flags present, installed to
  `~/opt/clangd-index-nav`; `make test` with it 135 tests, 133 passed, 2 skipped (gdb).
  Arch install 2026-10-20 (H-1). Owner 2026-10-21: done.
- T-107 (opened 2026-10-19, D-119): spike S15, mid-word matches ranked by shape in
  clangd (`spikes/s15-mid-word-rank/RUN.md`, pass criteria proposed 2026-10-19).
  Done when: RESULTS.md has a verdict on criteria 1 - 7 from the owner's run on
  RMO on Arch (owner 2026-10-19; was step-1 on the Mac; a dry run here first). Dry
  run 3 (2026-10-19, Arch toy): 7 of 7, criteria refined in dry runs 1 - 2. Owner's
  run 1 (2026-10-19, RMO, `build-release`): 6 of 7, criterion 4 failed for `ass`
  only, where baseline run 1 held 24 Boost type-traits symbols that baseline run 2
  and the spike lack (the spike equals baseline run 2 in all 32 queries); owner:
  "Rerun first". Done 2026-10-19 (0080): PASS, owner's run 2, 7 of 7.
- T-106 (opened 2026-10-19, D-117, O-65 (a)): eglot patch 0003, the finders with
  Emacs 31's xref. Tier: 2. Done when (O-65 (a)): patch 0003 after 0002 in
  `.gitmodules`, `make packages` applies 9 patches; an ERT test runs
  `eglot-find-implementation`, `-declaration`, `-type-definition` and the old
  `eglot-find-typeDefinition` against clangd on a toy class hierarchy, with no
  prompt for the identifier, and fails without the patch; `init-lsp.el` names the
  new command; `make test`; the patch joins the upstream report (T-032). DESIGN
  D-117, journal. Done 2026-10-19 (0079): met on Arch (`make test` 126 / 126; the
  test fails with `(void-function xref-read-identifier)` without 0003); the
  report is the owner's (T-032).
- T-105 (opened 2026-10-19, D-116, owner after the Arch run): `make packages` resets
  the files a patch series touches to the pinned commit before applying it, and stops
  naming each submodule not checked out or not at the pin. Tier: 2. Done when: ERT on
  throw-away repositories: an earlier version of a patch in the working tree gives way
  to the current one, a file the series creates is made again on a second run, a hand
  edit in an untouched file stays; a submodule at another commit and one not checked
  out each stop the build with the `git submodule update` command that fixes it (both
  tests fail with the old script); on the repository consult-eglot's earlier 0001
  applied by hand is replaced, and a deinitialised `lib/s` stops the build; `make
  test` on Arch. DESIGN D-116, journal. Done 2026-10-19 (0078).
- T-104 (opened 2026-10-15, D-112, D-113, S14 PASS): clangd patches 0011 (loose
  qualifier) and 0012 (mid-word matches), written fresh from S14's findings, switched
  per request and announced as a capability (D-113), with clangd unit tests; built with
  O-50's 0010; the Emacs side (`M-o` and `C-c l s` options, the capability warning).
  Tier: 2. Done when: clangd: `packaging/clangd-index-nav/0011-...` (loose qualifier)
  and `0012-...` (mid-word), written fresh on 0001 - 0009 (0010 stays O-50's): request
  fields `looseScope` (bool) and `middleMatch` (minimum length, 0 off) in
  `WorkspaceSymbolParams` next to `limit` (`Protocol.h` / `.cpp`), passed through
  `ClangdLSPServer::onWorkspaceSymbol`, `ClangdServer::workspaceSymbols` and
  `getWorkspaceSymbols`; `FuzzyFindRequest` gets the mid-word length (also in `==` and
  its JSON); Dex and MemIndex as S14 found (identifier before `<`, negative score);
  `getWorkspaceSymbols` ranks them after every fuzzy match; the `initialize` reply
  announces `workspaceSymbolMatchesProvider`; off unless sent. clangd unit tests in
  `FindSymbolsTests.cpp` and `DexTests.cpp` (each rule, off by default, ranked last,
  template arguments not matched, completion's request unchanged). `PKGBUILD` pkgrel 8
  with both patches and checksums, and its `prepare()` glob `000*.patch` widened to four
  digits (it would skip 0011 / 0012); `build-macos.sh` builds them (it reads the
  PKGBUILD); the Mac build installed to ~/opt. Emacs: `emacs-cpp-symbol-loose-scope` (t)
  and `emacs-cpp-symbol-middle-match` (3; nil off) sent by `M-o`'s symbol request and,
  through consult-eglot patch 0001 extended (a function giving each server's extra
  request parameters), by `C-c l s`, in both only to a server announcing
  `workspaceSymbolMatchesProvider` (owner 2026-10-15; pyright and texlab ignore the
  fields, checked, but get none); a server whose `serverInfo` names clangd but lacks the
  capability gets one warning naming the options (pyright and texlab are not warned
  about). ERT: the fields sent or not per option and per server capability, in both
  prompts; the warning. Terminal check on a toy with the Mac build: `M-o` and `C-c l s`
  find `GeometryInfo::vertices_per_cell` for `gi::vert` and `TangentVector` for `ector`;
  the owner's hand check on step-1. `make test` on the Mac; the Arch package and
  `make test` by the owner. DESIGN D-113, journal. Agreed 2026-10-15, with patch 0010 (S13,
  D-114, its unit test in `BackgroundIndexTests.cpp`) in the same pkgrel and rebuild,
  and both Emacs options on by default (owner).
  Built 2026-10-19 (0077): met on the Mac (ClangdTests 1419 passed, Mac build
  installed, terminal check, `make test`). Arch 2026-10-19: pkgrel 8 installed,
  `make test` 123 / 123 with the patched-clangd test run. Left: the owner's hand
  check on step-1.
- T-103 (opened 2026-10-15, D-112): spike S14, CLion's mid-word and loose-scope
  symbol matches in clangd (`spikes/s14-symbol-matches/RUN.md`, pass criteria
  proposed 2026-10-15). Done when: RESULTS.md has a verdict on criteria 1 - 5 from
  the owner's run on step-1 (a dry run here first). Dry run 5 (2026-10-15): all five
  pass; criteria refined during the dry runs. Done 2026-10-15: PASS, owner's run.
- T-102 (opened 2026-10-15, D-111): shared watches as `patches/eglot/0002`. Tier: 2.
  Done when: the revised draft
  (`docs/upstream/eglot-watch-shared-directories.patch`) as patch 0002 after 0001 in
  `.gitmodules`; `make packages` applies 8 patches. Tests in the shipped profile:
  with pyright, cap 500, on 400 directories the watches never exceed 401 and 401
  remain after pyright drops its first registrations (0001 alone: 0); a simulated
  `stopped` forgets the directory and the parent's `created` gives it a valid watch
  again; a failing handler leaves the other's notification and warns; removing the
  last registration on a directory stops its watch; `eglot-describe-connection`
  still lists watches per registration. `make test` on the Mac; Arch by the owner.
  DESIGN D-111, journal. Agreed 2026-10-15. Done 2026-10-15 (0076): met on the Mac.
  Arch 2026-10-19: `make packages` applies 8 patches, `make test` 123 / 123.
- T-101 (opened 2026-10-15, owner: "Revisit shared watches (e)"): review the (e)
  draft against the vendored eglot. Done when: its downsides re-examined, those found
  fixed in the draft and checked with pyright, DESIGN 7.2 updated. Done 2026-10-15.
- T-100 (opened 2026-10-15, owner on DESIGN 7.1, O-62, 7.2): one scope paragraph
  instead of two overlapping ones, O-62 rulings into 7.1 (stock fswatch detected by
  `--queue-limit`, pre-filter benchmark, manual restart), downsides of shared watches.
  Done when: DESIGN 7.1 / 7.2 revised, D-110, D-111, the benchmark run. Done
  2026-10-15.
- T-099 (opened 2026-10-15, owner): design the fswatch backend for eglot and revisit
  the open file-watch questions. Done when: DESIGN 7.1 with the backend (switch,
  scope, process, records to changes, failures, tests) and 7.2 with each open item's
  state and a recommendation. Done 2026-10-15: O-62.
- T-098 (opened 2026-10-15, D-109): package the patched fswatch. Tier: 2.
  Done when: `packaging/fswatch-no-loss/` holds
  a `PKGBUILD` (Arch, installs to /opt/fswatch-no-loss, next to the `extra`
  package) and `build-macos.sh` (to ~/opt/fswatch-no-loss, tools from MacPorts),
  both from the 1.22.0 release with the checksum pinned, and the patches split
  0001 writer thread with a cap (200000 waiting records, then the queue is emptied
  and one `Overflow` record written), 0002 drops as overflow, 0003 present state by
  `lstat`, 0004 numbers parsed in the C locale; `check.sh` next to them builds
  nothing and runs the installed binary in a temporary tree: 10000 creations while
  the reader pauses arrive whole, a created-then-removed file reads `Removed` only,
  the cap gives one `Overflow` and bounded memory, `-l 0.1` is accepted under
  `de_DE.UTF-8`. The Mac build and check run here; the Arch build and check are
  the owner's. Nothing in the Emacs config uses it yet. DESIGN D-109, journal.
  Agreed 2026-10-15, with the cap configurable (owner). Built 2026-10-15 (0074):
  met on the Mac (check.sh: 7 of 7, installed to ~/opt/fswatch-no-loss); left: the
  owner's `makepkg -si` on Arch (its `check()` runs check.sh). Arch 2026-10-19:
  pkgrel 2 (0074's Arch run) passes, installed; left: the Mac re-check of pkgrel 2.
  Mac 2026-10-20 (0086): the installed binary is pkgrel 1 (2026-10-15) and passes
  pkgrel 2's `check.sh`, 7 of 7. Rebuilt at pkgrel 2 the same day (owner: "Rebuild
  clangd and fswatch"): `check.sh` 7 of 7. Done (0086).
- T-097 (opened 2026-10-15, owner with D-109): check change 2 of the fswatch
  prototype and its memory use. Done when: `RESEARCH_platform_differences.md` 3.13
  with a real drop reported, memory with a reader that never reads, measured.
  Done 2026-10-15.
- T-096 (opened 2026-10-15, owner): can fswatch be patched not to lose events and
  to tell created from deleted? Done when: `RESEARCH_platform_differences.md` 3.13
  with the cause in fswatch's code, a prototype built and checked against the
  stock fswatch, ways to carry it. Done 2026-10-15
  (`docs/upstream/fswatch-fsevents-no-loss-present-state.patch`).
- T-095 (opened 2026-10-15, owner): research O-61 (h), a tree watcher for eglot
  with `fswatch` or Watchman. Done when: `RESEARCH_platform_differences.md` 3.12
  with both measured on an LLVM-sized tree (cost, latency, a burst read and
  unread), path spelling, Arch packages, how eglot would use them, options. Done
  2026-10-15.
- T-094 (opened 2026-10-15, owner): research what CLion, Xcode and Qt Creator do on
  macOS for file watches and large repositories. Done when:
  `RESEARCH_platform_differences.md` 3.11 with each from sources (CLion's
  `fsnotifier`, JetBrains' tracker, Qt's and Qt Creator's code, Apple's docs), what
  could not be established, what follows for eglot. Done 2026-10-15: option O-61 (h).
- T-093 (opened 2026-10-15, owner): draft fixes for O-61 (e) and (g). Done when:
  drafts in `docs/upstream/` against the mirror with 0001, compiled, checked with
  pyright on toys including an event through the watch callback. Done 2026-10-15
  (`eglot-watch-shared-directories.patch`, `eglot-watch-retry-cut-short.patch`).
- T-092 (opened 2026-10-15, owner): draft a patch for the vendored eglot with
  watch patterns per server. Done when: a draft in `docs/upstream/` checked against
  the mirror (with patch 0001), measured on deal.II's and LLVM's file lists and on a
  toy with pyright; `RESEARCH_platform_differences.md` 3.10. Done 2026-10-15
  (`docs/upstream/eglot-watch-file-patterns.patch`); found 0001's zero watches after
  pyright's unregistering (O-61 (g)).
- T-091 (opened 2026-10-15, owner with D-108): other ways to define the watched
  files; large repositories. Done when: `RESEARCH_platform_differences.md` 3.9 with
  the mechanisms checked on a toy, counts for deal.II and LLVM, options. Done
  2026-10-15: options as O-61.
- T-090 (opened 2026-10-15, D-108, O-60 (b)): vendor eglot with the watch patch.
  Tier: 2. Done when:
  `.gitmodules` lists submodule `eglot` (`lib/eglot`,
  https://github.com/emacs-straight/eglot, pinned c79f727, `info = eglot.texi`,
  `patch = patches/eglot/0001-...`), the patch being the watch change on that
  commit; `make packages` compiles it and applies 7 patches. No startup check
  that eglot comes from `lib/eglot` (owner 2026-10-15: "this is user
  responsibility"); settings for patched features stay harmless with a stock eglot.
  Tests: eglot's file is under `lib/eglot` in the shipped profile; with
  `eglot-max-file-watches` 5 on a toy of 20 package directories pyright still runs
  after the registration (it exits without the patch); the existing eglot tests
  (clangd, pyright, texlab, `M-o`, `C-c l s`) pass. `make test` on the Mac; startup
  time on the Mac noted (budgets bind on Arch, D-057); the owner runs `make test`
  on Arch. DESIGN D-108, journal. Agreed 2026-10-15 (D-111). Done 2026-10-15
  (0075): met on the Mac. Arch 2026-10-19: `make packages` (34 packages, 8 patches)
  and `make test` 123 / 123.
- T-089 (opened 2026-10-15, owner with D-107): can eglot run on untracked `.py`
  buffers with tracked-only lists, and research a patch for eglot's watch cap.
  Done when: `RESEARCH_platform_differences.md` 3.8 with both answered by checks,
  the patch in `docs/upstream/` checked with the repro script, options. Done
  2026-10-15: options as O-60.
- T-088 (opened 2026-10-15, owner: "verify" a `*Messages*` excerpt from step-1):
  why pyright exits there, and the auto-save message. Done when:
  `RESEARCH_platform_differences.md` 3.7 with the cause, checked in the project
  read-only, and options. Done 2026-10-15: options as O-59.
- T-087 (opened 2026-10-15, D-106, O-58 (d)): `M-o` symbol sources per server. Done
  when: `emacs-cpp-go--symbol-sources` makes,
  for each server `consult-eglot--servers` returns, its own `s` source (the
  project's symbols) and `l` source (all, hidden), each asking that server alone.
  Order: the server of the buffer `M-o` was called from first, then the others in
  eglot's order (newest started first). Heading: `Symbol (NAME)` and
  `All Symbols (NAME)`, NAME the server program's file name (`clangd`,
  `pyright-langserver`, `texlab`), also with one server. Narrow keys stay `s` and
  `l`, one entry each in the narrow list (`:narrow (?s . "Symbol")`), narrowing
  shows every server's. Known and accepted: a server ranked higher that answers
  later pushes rows below it down. Tests: two servers give four sources in that
  order with those headings and keys, each source's request goes to its server
  only; the calling buffer's server first though started first; `< s` shows both
  `s` sources (`consult--multi-visible-p`), the narrow list has one `s` and one
  `l`; existing tests adjusted. Terminal check: toy with a `.cc` and a `.py` file,
  clangd and pyright running, `M-o` `vector` from the `.cc` buffer lists clangd's
  heading above pyright's, from the `.py` buffer the other way round. `make test`
  on the Mac. DESIGN D-106, journal. Agreed 2026-10-15. Done 2026-10-15 (0073):
  met on the Mac.
- T-086 (opened 2026-10-15, owner approving T-084): research the order of several
  servers' symbols. Done when: `RESEARCH_go_to_anything.md` 17 with which servers
  answer, how the order arises, options. Done 2026-10-15: options as O-58, with
  `C-c l s`'s kind groups found in T-084's check.
- T-085 (opened 2026-10-15, owner with D-105: "research Optional"): research the
  symbol matches CLion makes and clangd refuses. Done when:
  `RESEARCH_go_to_anything.md` 16 with where clangd refuses each, the change and
  files each needs, options. Done 2026-10-15: options as O-57.
- T-084 (opened 2026-10-15, D-105, O-55 (a) + (b)): symbols in clangd's order, `M-o`
  ignoring case. Done when:
  `emacs-cpp-go--symbol-request` keeps each reply's order (no sort by `:score`),
  servers' replies one after the other in arrival order; `C-c l s` the same through
  consult-eglot patch 0001 (`patches/consult-eglot/`, D-069) dropping its re-sort,
  `:sort nil` kept; `M-o` binds `completion-ignore-case` t while its prompt is open
  (always, as CLion; not smart case). Tests: a reply with descending names and
  ascending scores keeps its order in `M-o`'s source and in consult-eglot's
  patched source; `readme` matches `README.md` through `M-o`'s static filter with
  the prompt's bindings; the patch applies at the pin. Terminal check on the toy:
  `count` lists `count` before `count_vertices_globally` in `M-o` `< s` and in
  `C-c l s`. `make test` on the Mac. DESIGN D-105, journal. Agreed 2026-10-15.
  Built 2026-10-15 (0072): all met but the `C-c l s` `count` check, which
  consult-eglot's kind groups reorder (O-58); waived by D-106 (h). Done.
- T-083 (opened 2026-10-15, owner: "O-55 - comparison to CLion"): compare O-55's
  findings with CLion's matching. Done when: `RESEARCH_go_to_anything.md` 15 with
  CLion's rules and their sources, a side-by-side table, O-55's options against it.
  Done 2026-10-15; owner's hand check in CLion 2026-10-15 recorded there.
- T-082 (opened 2026-10-15, owner): research a theme following the OS's dark / light
  setting, stage 1 macOS. Done when: `RESEARCH_dark_theme.md` with what Emacs 31.1's
  NS build offers, how to read the setting and its cost, options. Done 2026-10-15:
  options as O-56.
- T-081 (opened 2026-10-15, owner): research fuzzy matching in `M-o` and `C-c l s`.
  Done when: `RESEARCH_go_to_anything.md` 14 with each prompt's matcher, checked
  by hand, options. Done 2026-10-15: options as O-55.
- T-080 (opened 2026-10-14, D-104, O-54 (b)): tests in a temporary HOME. Done when:
  `make test` creates an empty temporary HOME (mktemp -d), runs ERT with HOME set to
  it, deletes it afterwards, keeps ERT's exit status. The runner checks first, in that
  Emacs, that HOME is not the real home (`~` vs `~USER`) and stops with an error
  otherwise. `make test REAL_HOME=1` runs in the real HOME as before, no check. Test
  files unchanged; they still run by hand in any HOME; the e217df7 project-list-file
  redirect stays. Evidence: make test on the Mac leaves the real home unchanged
  (snapshot before/after, ~/.python_history included), REAL_HOME=1 still passes, the
  check refuses when the temporary HOME is bypassed. Arch run by the owner. DESIGN
  D-104 resolves O-54; CLAUDE.md Tests and README note REAL_HOME; journal. Agreed
  2026-10-14. Done 2026-10-14 (0071): met on the Mac; Arch run left (owner).
- T-079 (opened 2026-10-14, D-101, D-103): send
  `docs/upstream/texlab-range-formatting.md` to texlab's issue tracker (github.com/
  latex-lsp/texlab); outward, so the owner sends it. Done when: sent, issue number
  noted here. DROPPED 2026-10-25 by D-145: LaTeX left the config; the report was
  deleted unsent.
- T-078 (opened 2026-10-14, D-103, O-53 (a), (b)): latexindent as texlab runs it.
  Done when: C-c l f (buffer and region) passes --local and runs latexindent from the
  nearest directory upward (within the project) with .latexmkrc / latexmkrc /
  .texlabroot / texlabroot, else the file's directory. Without a yaml there
  (localSettings.yaml, .localSettings.yaml, latexindent.yaml, .latexindent.yaml) and
  without a user indentconfig.yaml (~/indentconfig.yaml, ~/.indentconfig.yaml,
  ~/.config/latexindent/indentconfig.yaml) it adds -y=defaultIndent: with
  LaTeX-indent-level spaces, a tab when indent-tabs-mode. Tests: project yaml
  defaultIndent "    " gives 4 spaces (also from a subdirectory with .latexmkrc
  above); no yaml gives 2 spaces (AUCTeX's level); indent-tabs-mode gives a tab;
  existing tests adjusted; make test on the Mac. DESIGN D-103 (amends D-101, resolves
  O-53), journal. Agreed 2026-10-14. Done 2026-10-14 (0070): met on the Mac.
- T-077 (opened 2026-10-14, owner: "spike for (c)"): spike S13, clangd patch naming
  the background index's main files by their real directory
  (`spikes/s13-symlinked-paths/RUN.md`, pass criteria proposed 2026-10-14). Done
  when: RESULTS.md has a verdict on criteria 1 - 5. Arch 2026-10-14 (0069): criteria
  1 - 4 PASS. Criterion 5 (macOS under `/tmp`) PASS 2026-10-15, run here. Owner confirmed
  the criteria 2026-10-15; patch 0010 in T-104 (D-114). Done.
- T-076 (opened 2026-10-14, owner, O-50 (c)): research a clangd patch for projects
  reached through a symlink. Done when: `RESEARCH_platform_differences.md` 2.8 with
  the comparison that drops the main file, the patch's place and cost, what a spike
  checks. Done 2026-10-14; the Arch run of 2.6 recorded there.
- T-075 (opened 2026-10-12, owner): research a server-side path filter for `M-o`
  symbols (project files only, `a` for all). Done when: `RESEARCH_go_to_anything.md`
  13 with clangd's request path, why existing knobs do not fit, options. Done
  2026-10-12: options as O-52.
- T-074 (opened 2026-10-14, D-101, O-51 (a)): LaTeX formatting by latexindent.
  Done when: `C-c l f` in a LaTeX buffer with an active region writes the buffer to a
  temporary directory, runs `latexindent -c DIR --lines A-B` (the region's lines) and
  replaces only those lines (the rest and point kept, one undo step); without a
  region latexindent formats the whole buffer (owner, amended: latexindent for both,
  not texlab); latexindent missing or exit != 0: user-error with the fix or its
  stderr, buffer untouched. Tests: real latexindent (skipped if absent) changes only
  the region's lines and matches the buffer result there; stubbed failure and missing
  program; make test on the Mac. DESIGN D-101, CHEATSHEET, journal. Agreed
  2026-10-14. Done 2026-10-14 (0068): met on the Mac; 111 tests.
- T-073 (opened 2026-10-14, D-100): the patched clangd on macOS at LLVM 23.1.3.
  Done when: build-macos.sh builds 23.1.3 with patches 0001 - 0009, checksum-checked;
  run on the Mac it installs to ~/opt/clangd-index-nav a clangd whose `--version`
  says 23.1.3 and that lists both hidden flags; `init-cpp-patched-clangd-navigates`
  and make test pass on the Mac; DESIGN (D-100), README and a journal entry updated.
  Agreed 2026-10-14. Done 2026-10-14 (0067): installed, 23.1.3 with both flags;
  make test 107 / 109, 2 skipped (gdb); one flaky lldb timeout on a first run.
- T-072 (opened 2026-10-14, D-097): clang-change-namespace with the crash fix. Done
  when: packaging/clang-change-namespace/: the patch file and a build script (Mac:
  against MacPorts' llvm-23 into ~/opt/clang-change-namespace; Arch: against the
  system clang, same script) with the program path as a defcustom (refused loudly
  when missing). `C-c l N` asks old and new namespace, runs the tool on all sources
  of the database in a compilation buffer, then replaces `old::` with `new::` in the
  project's files through an editable list (as MANUAL 8's namespace route) for
  review. Run on a generated project: compiles after; tests with stubbed processes;
  make test. Agreed 2026-10-14. Done 2026-10-14 (0065): met on the Mac; the script
  not run on Arch (owner); 108 tests.
- T-071 (opened 2026-10-14, D-095, O-45 (b)): snippets. Done when: yasnippet 0.14.3
  (GNU ELPA git) and yasnippet-snippets 1.0 (NonGNU ELPA git) as pinned submodules;
  yasnippet on in code and LaTeX buffers; `C-c y` expands a snippet key before point;
  TAB / S-TAB next / previous field only while a snippet is active, corfu's popup
  keeping TAB; TAB elsewhere unchanged (D-020); clangd completions insert argument
  placeholders (eglot announces snippets). Tests: keys, TAB unchanged without a
  snippet, field moves, a collection snippet expanding in c++-ts-mode,
  python-ts-mode, LaTeX-mode; startup cost measured (snippets loaded on first use if
  > ~20 ms); Mac hand check; make test. Agreed 2026-10-14. Done 2026-10-14 (0064):
  all met but the owner's Mac hand check; the collection pinned to the branch tip,
  not the 1.0 commit (D-095); it loads on first use (130 - 150 ms); 105 tests.
- T-070 (opened 2026-10-14, D-094): send
  `docs/upstream/clang-change-namespace-multiple-sources.md` to LLVM's issue
  tracker; outward, so the owner sends it. Done when: sent, issue number noted here.
- T-069 (opened 2026-10-14, O-43 (b)): spike S12, a change-signature code action in
  clangd (`spikes/s12-change-signature/RUN.md`, pass criteria agreed 2026-10-13).
  Done when: RESULTS.md with a verdict against them. Done 2026-10-14 (0066): FAIL;
  0 wrong edits, but 5 of 9 operations break on calls in templates the index cannot
  settle (reported, not edited); clangd 57 - 259 ms, the whole command 1.7 - 5.1 s.
- T-068 (opened 2026-10-13, D-094, O-43 (c)): commands around clang's tools. Done
  when: `C-c l T` run-clang-tidy -fix (checks asked), `C-c l N` clang-change-namespace,
  `C-c l M` clang-move, each in a compilation buffer on the active preset's
  database, buffers reverted; tool directory a D-055 default, checked loudly; tests
  with stubbed processes; a run of each on a generated project. Agreed 2026-10-13.
  Done 2026-10-14 (0063): T and M met; N not built (the tool crashes, D-094); 100
  tests.
- T-067 (opened 2026-10-13, O-44 (c)): the mouse's side buttons for back / forward
  (`xref-go-back` / `xref-go-forward`). Owner first: in the Mac's Emacs, `C-h k` then
  the back button, and the forward button; report the event names (or that nothing
  arrives). Done when: bound to the events reported, test.
  Owner 2026-10-21: "mouse-back -> button-8, mouse-forward -> button-9" (D-138).
  Built 2026-10-21: `<mouse-8>` / `<mouse-9>` globally, test in
  init-lsp-mouse-bindings. Done; the Mac's NS events checked by hand (H-15 step 6).
- T-066 (opened 2026-10-13, D-093, O-44 (a), (b2)): navigation clicks and the
  right-click menu. Done when: Cmd+Click (Mac) / Ctrl+Click (Arch) definition, or
  references on the definition; Opt / Alt implementations; Shift type; right click
  a menu with the server's entries; tests for the bindings per platform, the
  definition / references choice, the menu; owner's hand check in the GUI, Arch by
  the owner. Agreed 2026-10-13. Built 2026-10-13 (0062): all met but the owner's
  checks; 96 tests. 2026-10-14 (owner): Super instead of Ctrl on Arch, Ctrl's clicks
  kept.
- T-065 (opened 2026-10-13, D-090, O-42 (b)): LaTeX with AUCTeX and texlab. Done
  when: AUCTeX 14.2.0 as a submodule from GNU ELPA's git (pinned to the 14.2.0
  commit), built by `make packages` with its manual, one `use-package` form; `.tex`
  opens in AUCTeX's `LaTeX-mode`; texlab through eglot for `LaTeX-mode` /
  `bibtex-mode` files of a project, named explicitly; `C-c l b` builds through texlab
  (asynchronous, status in the echo area) and shows the line in the viewer (Skim on
  macOS, zathura on Arch, D-055); AUCTeX's keys unchanged; tests: mode, eglot
  program, build request and its report, viewer per platform; hand-on check on the
  Mac; `make test`; owner's hand check; zathura on Arch by the owner. Agreed
  2026-10-13. Done 2026-10-13 (0061): all met but the owner's two checks; 93 tests.
  With it D-091 (owner): eglot's form moved to lisp/init-lsp.el.
- T-064 (opened 2026-10-13, D-088, O-41 (b)): `M-o` previews 0.3 s after typing,
  at once when browsing. Done when: `M-o` binds that preview key; other prompts
  unchanged; terminal check: `answer` at 50 ms per key on a session's first `M-o`
  handles every key without the freeze, preview after the pause, `<down>` previews
  at once; test that the setting is bound; `make test`. Agreed 2026-10-13. Done
  2026-10-13 (0060): all met; 90 tests.
- T-063 (opened 2026-10-13, D-086, owner's T-060 hand check): `M-o` `< l` behaves as
  `C-c l s`. Done when: empty input asks clangd for "" and lists its 100; 1 - 2
  characters keep that list; from 3, clangd's matches; `s` unchanged; opening `M-o`
  sends no extra request; test for the request steps; terminal check on the toy
  (empty 100, a 100, an 100, ans 15, as `C-c l s`); `make test`. Agreed 2026-10-13.
  Done 2026-10-13 (0059): all met; requests at opening 0; 89 tests.
- T-062 (opened 2026-10-13, D-085): replace D-083's per-server spellings. Done
  when: the spellings go; a symbol is kept when its URI starts with the root's safe
  prefix and, decoded, with the root path (as given or true name), ignoring case on
  macOS; tests: four spellings x three roots, sibling and library not, upper case on
  macOS only, symlinked root, `%` in the root's name; clangd and pyright under toy,
  TOY, `c++ (x)@y`, `a:b` + U+00E4, `py a:b c++` list the project's symbols; filter
  <= 5 ms per 6673 symbols as shipped; `make test`. Agreed 2026-10-13. Done
  2026-10-13 (0058): all met, 3.7 - 4.2 ms; 88 tests. Owner's hand check 2026-10-13
  (`M-o` `typ` in step-1): pass.
- T-061 (opened 2026-10-13, D-083): risks of D-082 measured; cap and filter fixes.
  Done when: defcustom `emacs-cpp-go-symbol-limit`, default 10000 (0 = none), sent
  as clangd's limit for `s`; a reply reaching it shows a message; the root also
  matched in clangd's encoding, and ignoring case on macOS; tests for each; the toy
  checks re-run (`TOY/`, `c++ (x)@y` give 2); `make test`. Agreed 2026-10-13. Done
  2026-10-13 (0057): toys 2 / 2 / 2; step-1 `typ` at 5000: 87 and the message, at
  10000: 111; 87 tests.
- T-060 (opened 2026-10-13, D-082): `M-o` `s` lists the project's symbols, hidden
  `l` all of them. Done when: `s` asks clangd with limit 0 and lists only symbols
  whose URI is under the project root (as projectile gives it or its true name);
  hidden `l` ("All Symbols") lists clangd's best 100 of everything, as `s` did;
  `C-c l s` unchanged; tests for the request's parameters and filter, the sources
  and keys; `make test`; owner's hand check: `M-o` `opt` and `< l` in step-1. Agreed
  2026-10-13. Built 2026-10-13 (0056): all met but the owner's hand check; 86 tests.
  The `s` part passed in the owner's checks of D-083 and D-085 (`M-o` `typ`, step-1);
  `< l`: owner 2026-10-13, empty input listed nothing (`opt`: deal.II and the
  standard library) -> T-063, D-086.
- T-059 (opened 2026-10-13, O-37): owner runs S11 run 5
  (`spikes/s11-go-to-anything/scope.sh`, RUN.md run 5) on RMO. Done when:
  `results-run5.log` handed back and RESULTS.md has run 5; O-37 then goes to the
  owner with the numbers. Done 2026-10-13 (owner ran it on `~/CLionProjects/step-1`
  on the Mac, not RMO): no limit loses nothing, slowest 15.9 ms.
- T-058 (opened 2026-10-13, D-081): send
  `docs/upstream/projectile-find-references-file-list.md` to projectile's issue
  tracker; outward, so the owner sends it. Done when: sent, issue number noted here.
- T-057 (opened 2026-10-13, D-081): projectile patch 0001, `C-c p ?` over
  projectile's file list with the platform's search program. Done when: on the Mac,
  `C-c p ?` for `make_array_view` in deal.II lists its matches in about 12 s or less
  (from 156 s); a test on a toy project gives tracked and untracked files, not
  git-ignored ones, and fails without the patch; startup fails loudly without the
  program; `make test`; owner measures on Arch. Agreed 2026-10-13. Built 2026-10-13
  (0055): 10.6 - 11.3 s, same 607 / 9429 matches; all met but the owner's Arch
  measurement and hand check.
- T-056 (opened 2026-10-12, D-080): which-key lists consult's narrow keys 0.2 s
  after `<` in any prompt that has them. Done when: in such a prompt, `<` lists them
  after about 0.2 s; ESC, `C-x` and other prefixes still wait 3 s, in the prompt and
  outside it; after the prompt closes every prefix waits 3 s again; an ERT test
  checks the delays for `<` and ESC inside and outside a prompt; owner's hand check
  with `M-o` and `C-x b`. Agreed 2026-10-12. Built 2026-10-12 (0054): all met but
  the owner's hand check; 82 tests.
- T-055 (opened 2026-10-11, D-079): consult patch 0001 (D-069) and narrowing with `<`
  documented. Done when (from O-34 (a), (c)): narrowed to symbols on the stand-in
  tree, updates at most about 5 ms per key; widening brings the files back; a test
  fails without the patch. Done 2026-10-11 (0052): 0.2 - 4.2 ms; widening about 30 ms;
  `init-completion-go-narrowing-drops-hidden-candidates` fails unpatched (renamed
  `init-go-to-anything-narrowing-drops-hidden-candidates`, D-099).
- T-054 (opened 2026-10-11, owner): S11 run 4, `M-o` narrowed to symbols against
  `C-c l s` at 100 ms per key, in a deal.II project (RUN.md run 4). Done when:
  `results-run4.log` handed back and RESULTS.md has run 4. Done 2026-10-11 (0053),
  setup (1): narrowed `M-o` median 1.4 ms per key, `C-c l s` 3.0 - 3.3 ms.
- T-053 (opened 2026-10-11, D-079): send `docs/upstream/consult-async-hidden-sources.md`
  to consult's issue tracker; outward, so the owner sends it. Done when: sent, issue
  number noted here.
- T-052 (opened 2026-10-11, owner report): `M-o` narrowed to symbols against
  `C-c l s` in a deal.II-sized tree. Done when: `RESEARCH_go_to_anything.md` 9 with
  the measured difference, its cause and checked options. Done 2026-10-11: cause in
  consult's async narrowing, a GC bug of T-049 fixed (103cc6a); options as O-34.
- T-051 (opened 2026-10-11, D-077): owner runs S11 run 2
  (`spikes/s11-go-to-anything/prompt.sh`, RUN.md run 2). Done when:
  `results-run2.log` handed back and RESULTS.md has run 2. Done 2026-10-11 (0049):
  PASS on RMO.
- T-050 (opened 2026-10-11, owner): research how to make the go-to-anything prompt
  faster. Done when: `RESEARCH_go_to_anything.md` 8 with measured options. Done
  2026-10-11: prototype in a terminal Emacs, four variants timed; GC is 69 % of the
  first letter; options put to the owner as O-33.
- T-048 (opened 2026-10-11, D-074): owner runs spike S11
  (`spikes/s11-go-to-anything/RUN.md`); pass criteria proposed there, agreed before
  the run. Done when: `results.log` handed back and `RESULTS.md` written. Done
  2026-10-11 (0048): FAIL in one part, one letter over deal.II 31.8 ms; O-32.
- T-047 (opened 2026-10-11, owner): research a "go to anything" key like CLion's
  Search Everywhere (symbols, project files, bookmarks, ...). Done when:
  `RESEARCH_go_to_anything.md` with what CLion does, what the config has, what consult
  and consult-eglot offer at their pins, the key, and options. Done 2026-10-11: one
  batch check of a static plus an async source in `consult--multi`; clangd symbols in
  the combined prompt not checked by hand; options put to the owner as O-30.
- T-045 (opened 2026-10-10, owner): research cell modes for Python and R, notebooks,
  Quarto and other options. Done when: `RESEARCH_notebooks_cells.md` with the
  candidates, what is built in, what was checked by hand, and the external tools per
  machine. Done 2026-10-10: code-cells with `run-python` and with ESS verified, org-babel
  Python and R verified (an R session needs ESS loaded first); Jupyter, EIN and Quarto
  not checked; options put to the owner as O-29; ruled 2026-10-10 (D-072).
- T-044 (opened 2026-10-10, D-069): done when (agreed 2026-10-10): a repeatable
  `.gitmodules` key `patch` (repository-relative); `make packages` applies each series
  before compiling, a second run is safe, a patch that does not apply stops the build
  naming submodule, patch and git's message; a missing listed patch and an unlisted
  file under `patches/<name>/` are errors; T-041's fix moves into
  `patches/treemacs/0001` and the Lisp workaround goes, `init-treemacs-follow-options`
  still passes; tests in `test/build-packages-test.el` fail on the old code; DESIGN 12,
  README, journal. Done: 0046.
- T-043 (opened 2026-10-10): `init-python-pyright-navigates-and-renames` failed once in
  six runs on the Mac (one full `make test`; it passed three times alone and in the
  other full runs), right after D-068's hook was added; the hook returns at once in a
  project without CMakePresets.json. The condition was not captured. Done when: the
  next failure's condition is recorded here and explained, or 20 full runs pass.
  Arch, 2026-10-10 (all of D-067 .. D-072 in): 20 of 20 full runs pass, 75 tests each;
  left open, since the failure was on the Mac: 20 full runs there close it.
- T-042 (opened 2026-10-10, D-068): done when (agreed 2026-10-10): opening an existing
  C++ source that the active preset's database does not list shows one warning per
  session naming the file and the fix, clangd still manages it; listed sources,
  headers and files not yet saved get none; `make test` passes. Done: 0045.
- T-041 (opened 2026-10-10, D-067): turning `treemacs-project-follow-mode` off signals
  `(wrong-type-argument timerp nil)` (unchecked `cancel-timer`); worked around in
  `emacs-cpp-tree--apply-follow`, test `init-treemacs-follow-options`; since D-069 the
  fix is `patches/treemacs/0001-...` (the upstream draft's fix) instead. Drafted:
  `docs/upstream/treemacs-project-follow-mode-off.md`; outward, so the owner sends it.
  Done when: sent, issue number noted here.
- T-040 (opened 2026-10-10, D-065): indent rules for the two gaps left on RMO after
  D-062 (452 lines re-indented): `case` labels one step in from `switch`
  (`IndentCaseLabels: true`), and arguments after a `(` that ends a line one step in
  rather than aligned with the `(`. Tier 1 (rules with tests, as T-039). Done
  2026-10-10: measured against clang-format's own output of RMO, Emacs's re-indent
  differs on 244 -> 62 lines (case labels, argument lists via
  `c-ts-common-list-indent-style` `simple`, constructor initializers, `requires`); test
  `init-cpp-indent-like-clang-format` re-indents a clang-format sample from nothing to
  the same text. RMO's `.dir-locals.el` gains `emacs-cpp-indent-case-labels`.
- T-039 (opened 2026-10-10, owner report: `explicit ...` after `public:` typed at column
  0): the workaround is in (D-062, test `init-cpp-indent-members-after-a-blank-line`).
  Drafted 2026-10-10: `docs/upstream/c-ts-mode-member-after-blank-line.md`, reproduction
  `c_ts_mode_member_blank_line_repro.el`, with a one-line fix tested over master
  (c-ts-common's baseline rule, "Condition 2 for initializer list", catches
  `field_declaration_list`; same in master); outward, so the owner sends it. Done when:
  sent, bug number noted here.
- T-038 (opened 2026-10-10, owner: "update dir-locals.el, preferably without
  executable code"; D-062): tier 2 in `lisp/init-cpp.el`. Done when (agreed
  2026-10-10): ERT shows a dir-local `bsd` applies, the brace rule holds, the option
  flattens namespaces with no prompt; the RMO re-indent count stays at 2955 with data
  only; MANUAL 8 drops the `eval`; `make test` passes. Done 2026-10-10 (0044); RMO's
  `.dir-locals.el` now data only (uncommitted there, the owner's to commit).
- T-037 (opened 2026-10-10, owner): send
  `docs/upstream/c-ts-mode-local-indent-style.md` (reproduction
  `c_ts_mode_local_style_repro.el`): `c-ts-mode-indent-style` from `.dir-locals.el` or
  a `-*-` line is set but not applied (31.1 and master). Outward, so the owner sends
  it. Done when: sent, and the bug number noted here and in MANUAL 8.
- T-036 (opened 2026-10-10, D-061, O-28 (e)): send
  `docs/upstream/c-ts-mode-namespace-class-braces.md` (reproduction
  `c_ts_mode_namespace_repro.el`) to the Emacs bug tracker (`M-x report-emacs-bug` or
  bug-gnu-emacs@gnu.org); outward, so the owner sends it. Done when: sent, and the
  bug number noted here and in D-061.
- T-035 (opened 2026-10-10, D-061): RET in eglot-managed C++ buffers indents the new
  line by clangd's on-type formatting, the line above kept as typed. Tier 2, in
  `lisp/init-cpp.el`. Done when (agreed 2026-10-10, owner: "implement (b)"): ERT with
  clangd on a toy project carrying RMO's `.clang-format`: RET after a declaration in an
  unindented namespace lands at column 0, after `public:` at 4, inside a function body
  at 8, and the hand-aligned line above (`int  x   = 1;`) is unchanged; typing `}` is
  still re-indented by Emacs's rules; without eglot, and after `eglot-shutdown`, RET
  indents as before (electric indentation, newline among its characters); an error from
  clangd's reply is shown, not swallowed; MANUAL 8 and the cheat sheet say what RET and
  TAB follow; `make test` passes on Arch; RET on RMO (owner, `src/main_coarse.cc`) feels
  immediate (batch: 2 - 6 ms per RET on a toy file, 2026-10-10). Built 2026-10-10
  (0043): all met but the owner's RMO check. Superseded 2026-10-10 by D-065.
- T-034 (opened 2026-10-09, owner): research packages that guess a project's
  indentation or format style, after MANUAL 8 was applied to RMO. Done when:
  `RESEARCH_indent_guessing.md` with the candidates, their state, and what each
  would change on RMO. Done 2026-10-09: dtrt-indent guesses only step and tabs,
  whatstyle / unformat are unproven at clang-format 23; Emacs 31.1's rules miss
  namespace and class braces; clangd's on-type formatting is overridden by
  electric indentation. Options put to the owner as O-28; ruled 2026-10-10 (D-061).
- T-033 (opened 2026-10-09, D-060): patch 0009 in `BackgroundIndex::loadProject`: a
  loaded shard with `HadErrors` schedules its `DependentTU` like a stale one; a log
  line names the source. Tier 2. PROPOSED done when (owner to agree): a unit test (a
  source indexed while an included header is missing; the header created; a new
  index re-indexes the source and its shard is clean) fails without the change and
  passes with it; ClangdTests pass on macOS; PKGBUILD pkgrel 7 and `build-macos.sh`
  build it; on the owner's `step-1` the five flagged sources get clean shards in one
  session, and after the next restart their first `M-.` comes from the index (no
  "indexed with errors" in clangd's log); pkgrel 7 on Arch with S9 unchanged (owner).
  Agreed 2026-10-09. Built 2026-10-09 (0042): all met on the Mac. pkgrel 7 installed
  on Arch 2026-10-09 (owner), S9 run 4 unchanged (see T-020). Done.
- T-032 (opened 2026-10-09, O-26 (d)): send
  `docs/upstream/eglot-watch-cap-partial-watches.md` to the Emacs bug tracker
  (`M-x report-emacs-bug` or bug-gnu-emacs@gnu.org); outward, so the owner sends it.
  Done when: sent, and the bug number noted here and in D-054.
- T-031 (opened 2026-10-09, D-055): the per-platform defaults files; done when as
  written in D-055 (agreed 2026-10-09).
- T-030 (opened 2026-10-09, D-056): replace the build.ninja reading in
  `lisp/init-debug.el` (`emacs-cpp-debug-programs`) by CMake's file API reply, and
  write the query file from `emacs-cpp-presets-configure-command` and the debug
  presets. Tier 2. PROPOSED done when (owner to agree): `gdb-preset` / `lldb-preset`
  list the same targets as before on RMO (Ninja) and on a Makefiles preset; a build
  directory without a reply refuses the session naming `C-c p c o`, which writes the
  query and, after configuring, makes the targets appear; the CMake 3.31 and 4
  `build.ninja` fixtures are replaced by reply fixtures from both CMake versions;
  the lldb and gdb session tests unchanged; make test passes on the Mac and on Arch.
  Agreed 2026-10-09. Built 2026-10-09 (0040): all met on the Mac (RMO's CLion build:
  the same 11 targets as from build.ninja). Arch 2026-10-09 (CMake 4.4.4): make
  test 54 / 54. Done.
- T-029 (opened 2026-10-09, owner; D-054): research the file descriptor per watched
  directory issue on macOS and its effects on C++ work in Emacs. Open: why Emacs
  stopped at descriptor 975; which parts watch files in a C++ session (eglot for
  clangd, auto-revert, treemacs, magit, diff-hl); whether a deal.II-sized tree hits
  the limit. PROPOSED done when: `RESEARCH_file_watches_macos.md` with the mechanism
  (kqueue, Emacs's limit), descriptor counts measured in a C++ session on RMO on the
  Mac, and a proposal to keep or change D-054. Done 2026-10-09:
  `RESEARCH_file_watches_macos.md` (superseded 2026-10-14 by
  `RESEARCH_platform_differences.md` 3); options for D-054 put to the owner as O-26.
  Revisited 2026-10-09 (owner): the Dock-start limit of 207 was wrong (975, real
  Launch Services start); at eglot's cap pyright exits; pyright does not watch by
  itself; O-26 options revised.
- T-014: the config runs the patched clangd (D-026) installed from
  packaging/clangd-index-nav (D-027); done when (agreed 2026-10-08): the config starts
  the patched clangd with --navigation-from-index when its path is set (customize
  variable, default: the system clangd), fails loudly if the configured binary is
  missing or lacks the flag; make test covers both the system and the patched server;
  on RMO, after a restart, M-. on a deal.II / std name answers within 2 s.
  Extension (owner report, agreed 2026-10-08): after a restart, M-. on an `#include`
  line of an unchanged file answers from the index (unit test in BackgroundIndexTests,
  synthetic project under 1 s); ambiguous or unmatched includes take the old path;
  ClangdTests pass; the package carries the patch. Done: 8df32dbe5, patch 0004,
  pkgrel 2. Owner 2026-10-08 with pkgrel 3: M-. on names and #include lines works on
  RMO; O-13 closed.
- T-013 (closed, superseded by D-026): hybrid per D-023 / D-024, built on branch
  `t013-ccls-hybrid`; done when (agreed
  2026-10-08): in a fresh Emacs on RMO with a .clang-tidy, after ccls's first indexing:
  `M-.` on a deal.II / std name answers within 2 s of opening any source; a header
  opened first shows no "not found" errors; a clang-tidy finding appears in flymake for
  a source; `make test` covers ccls navigation, header-first and the clang-tidy
  backend; D-018 refusals still work. Blocked by the ccls abort (O-10).
- T-011: mechanism D-028 (patch 0005; owner ruled tier 2 instead of spike S4); done
  when (agreed 2026-10-08): after a restart with the index on disk, a header without a
  database entry gets the flags of a source file that includes it, per the stored index
  (log: "inferred from src/main.cc"); on the fmt toy and on RMO, `option.h` reached by
  `M-.` on its `#include` line and `include/rmo/fe/assemble.h` opened first show no
  flymake errors; the config refuses loudly a clangd lacking the flag; ClangdTests and
  `make test` pass; pkgrel 3 carries the patch; first sessions unchanged. Done on the
  toy (b704ffd66, pkgrel 3); owner 2026-10-08 on RMO: no errors in either case.
