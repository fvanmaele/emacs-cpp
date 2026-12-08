# emacs-cpp - implementation journal

A teaching + decision log that runs alongside `git log`. Two jobs:

1. **Understand the code.** Each entry explains, in plain English, WHAT was built, WHY, and
   the language idioms it used, so the owner can open the code and ask informed questions.
2. **Recover / postmortem.** Each entry carries an assumptions + risks ledger. Milestone
   tags give clean revert points; `POSTMORTEM.md` reads the ledgers to update DESIGN.

## How it works
- One entry per feature / work chunk / spike result (may span several commits).
- `docs/journal/NNNN-slug.md` (zero-padded), newest listed on top here. Copy
  `docs/journal/TEMPLATE.md`.
- Committed WITH the code it describes; links commit hash + D-nnn; does not duplicate
  the diff. Tier 1 changes (see CLAUDE.md) get no entry.
- Milestone tags `vX.Y.Z` only when the owner confirms; risky directions branch from a tag.
- Plain teaching English, not chat style.
- An external review (LLM chat, human critique) is folded in as an entry: each point taken
  / not taken with a reason, attribution and date; the transcript is deleted afterwards.

## Index (newest first)
| #    | date       | title | commits | decisions |
|------|------------|-------|---------|-----------|
| 0162 | 2026-12-05 | T-213: references of methods from the index with their overrides (patch 0025); the 5 s wait, O-106 | T-213 | D-234, O-106 |
| 0163 | 2026-12-06 | T-214: the navigation wait for the stored shards without a time limit (patch 0026); T-213 done | T-214, T-213 | D-236 |
| 0164 | 2026-12-06 | T-215: clangd's wait for a header's includer measured on RMO; file opens slower on an idle Mac | T-215 | O-107 |
| 0165 | 2026-12-06 | T-218: what G DATA's on-access scan costs the patched clangd | T-218 | D-239, O-110 |
| 0166 | 2026-12-06 | T-219: the Mac's patched clangd copied to /opt by `make clangd-install` | T-219 | D-240 |
| 0167 | 2026-12-06 | T-216: a header's wait for its includer without a time limit (patch 0027) | T-216 | D-238 |
| 0168 | 2026-12-06 | T-217: a header's wait and its guessed command in the mode line (patch 0028) | T-217 | D-238 |
| 0169 | 2026-12-07 | T-188: a header's wait for its includer holds a parse slot; a stop during it | T-188 | D-238, O-111 |
| 0170 | 2026-12-07 | Five wrong answers of the patched clangd proposed with failing tests | T-178 - T-182 | O-113 - O-117 |
| 0171 | 2026-12-07 | T-170: build-macos.sh removes other LLVM versions' trees and tarballs | T-170 | D-222 |
| 0172 | 2026-12-07 | Three lower clangd findings proposed with failing tests | T-184, T-185, T-187 | O-119 - O-121 |
| 0173 | 2026-12-07 | T-205: an unpatched clangd of the pin as T-202's control; a partial first `M-?` | T-205, T-202, T-221 | O-122 |
| 0174 | 2026-12-07 | T-189: ClangdTests cases for the series' untested paths; a destructor's wrong answer | T-189, T-222 | O-126 |
| 0175 | 2026-12-07 | T-190: stale comments, the capability's type, the reindex log's count, the graph only when stale | T-190 | D-213, D-214, D-219 |
| 0176 | 2026-12-07 | T-165: a startup warning for a Customize-saved `default` face with its own colours | T-165 | D-220 |
| 0177 | 2026-12-07 | T-194: the reverter's buffer state survives a major-mode change | T-194 | D-242 |
| 0178 | 2026-12-07 | T-225: the patched clangd's later shard load is not the patches' | T-225, T-205 | D-252 |
| 0179 | 2026-12-07 | T-223: a header shard's staleness, O-114's (a) and (b) measured on RMO | T-223, T-179 | D-244, O-114 |
| 0185 | 2026-12-07 | Multi-agent review and refutation of be8b8d4..9c1e784 folded in (24 confirmed; docs corrected, 14 rows) | T-237 - T-250 | O-136 |
| 0186 | 2026-12-07 | clangd-index-nav 23.1.7-2: the remaining clangd fixes | T-233, T-234, T-155, T-245 - T-250, T-236 | D-267, D-269 |
| 0187 | 2026-12-08 | T-235, T-251: the reverter finds a buffer by one normalized key, with a folder pre-filter | T-235, T-251, S29, S20 | D-268 |
| 0188 | 2026-12-08 | T-252: walkthrough groups W-1 - W-5 and their copy maker | T-252 | D-271 |
| 0189 | 2026-12-08 | T-253: walkthroughs W-1 - W-5 rehearsed, 19 findings, rows T-259 - T-269 | T-253 | D-271, O-137 - O-140 |
| 0190 | 2026-12-08 | T-254: `C-c p c b` builds one target of the active preset, picked by name | T-254 | D-272 |
| 0191 | 2026-12-08 | T-264: refactor commands pass paths in the spelling their tools compare; a clang-change-namespace crash found (T-273) | T-264 | D-277 |
| 0192 | 2026-12-08 | T-265: `C-c l M` refuses what moves nothing or overwrites an old file; new files in the project's style | T-265 | D-278 |
| 0193 | 2026-12-08 | T-267: undone edits reload a kept buffer; the question's dialog (O-142, T-274) and the auto-save diff (T-275) found | T-267 | D-279 |
| 0194 | 2026-12-08 | T-270: a patched clang-move keeps the old header, including the new one, when every class moves | T-270 | D-280 |
| 0195 | 2026-12-08 | T-266: eglot's code-action menu can miss a quickfix (a kept answer); reproduced, reported | T-266 | - |
| 0196 | 2026-12-08 | llm_vibecoding_standard 2.21.0 -> 2.24.0.1: `docs-check` green, `standard.toml`, rules 4, 26, 33 | T-173, T-169 | - |
| 0197 | 2026-12-08 | T-273: clang-change-namespace's second crash on two sources (AST nodes kept), patch 0002; nested definitions T-277 | T-273 | - |
| 0198 | 2026-12-09 | T-278: clang-move and clang-change-namespace built in the clangd package (0053 - 0055, pkgrel 3), installed to `/opt/clangd-index-nav/bin` | T-278 | D-283 |
| 0184 | 2026-12-07 | S29: PASS, the reverter and the names it never matches (8 of 11 forms missed today) | T-195, S29 | O-135 |
| 0183 | 2026-12-07 | T-230: breakpoints through a link, measured on the Mac | T-230 | O-134 |
| 0182 | 2026-12-07 | CTest's tests one at a time: by name, the file's, the failed, debug one | T-168, T-230 | D-261 |
| 0181 | 2026-12-07 | `make doctor`: every check of the machine in one file | T-226 | D-260 |
| 0180 | 2026-12-07 | clangd-index-nav 23.1.7-1: the pin to LLVM 23.1.7 and the fixes ruled 2026-12-07 | T-177 - T-190, T-221, T-222, T-224, T-228, T-229 | D-248, D-207, D-241 - D-252, D-262 - D-265 |
| 0161 | 2026-12-05 | T-212: a TU indexed with another compile command is reindexed at startup (patch 0024) | T-212 | D-235 |
| 0160 | 2026-12-05 | S28: PASS, references of methods from the index with overrides through its relations | S28, T-209 | D-229, D-231, O-105 |
| 0159 | 2026-12-05 | T-203: a header parsed with a guessed command is parsed again once its includer is known (patch 0023) | T-203, T-157 | D-230 |
| 0158 | 2026-12-05 | T-210: `parsing` in the mode line while clangd parses the buffer | T-210 | D-232 |
| 0157 | 2026-12-05 | S27: FAIL, a header gets its includer's command but never answers from the index; S28's relations present | S27, S28, T-204, T-206 | O-101, O-102 |
| 0156 | 2026-12-05 | T-175: multi-agent review folded in | T-175 | D-212, D-213, D-217 |
| 0155 | 2026-12-05 | S26: FAIL, virtual methods cost nothing extra; headers opened first answer wrong | S26, T-176 | O-99, O-100 |
| 0154 | 2026-12-05 | T-174: every package at its branch's tip | T-174 | D-225, D-153 |
| 0153 | 2026-12-03 | T-172: an agent's review as Flymake diagnostics (`C-c l R`) | T-172 | D-224 |
| 0152 | 2026-12-03 | llm_vibecoding_standard 2.17.1 -> 2.21.0; leftovers measured | standard | D-222, D-223 |
| 0151 | 2026-12-03 | T-167: collections every 32 MB, hover's packages loaded ahead | T-167 | D-221 |
| 0150 | 2026-12-03 | S25 FAIL on the Mac: typing lag is the first hover reply and garbage collection, not eglot | T-166 | O-98 |
| 0149 | 2026-11-23 | T-164: reindex every TU that includes a changed file (patch 0022) | T-164 | D-219 |
| 0148 | 2026-11-23 | S24: reindex every includer of a stale file | S24 | D-218, O-97 |
| 0147 | 2026-11-23 | T-162: reindexed TU rewrites its shard, no answer while queued (pending) | T-162 | D-217, O-96 |
| 0146 | 2026-11-23 | T-161: header shards keep their command (patch 0020) | T-161 | D-217 |
| 0145 | 2026-11-23 | S23: stale answers from index navigation, cost of a check | S23 | O-95 |
| 0144 | 2026-11-22 | T-160: debug arguments per project for both machines | T-160 | D-216 |
| 0143 | 2026-11-22 | T-159: line numbers toggle breakpoints | T-159 | D-215 |
| 0142 | 2026-11-22 | T-152 .. T-154: clangd patches 0014 - 0019 after an adversarial review | T-152, T-153, T-154 | D-212, D-213, D-214 |
| 0141 | 2026-11-22 | T-151: the tool bar after an adversarial review | T-151 | D-211 |
| 0140 | 2026-11-20 | T-150: an icon tool bar for the common commands | T-150 | D-210 |
| 0139 | 2026-11-18 | T-149: the patched clangd self-contained on Arch, one LLVM pin | T-149 | D-207 |
| 0138 | 2026-11-09 | T-148: the Markdown PDF opened outside Emacs on `C-c C-c o` | T-148 | D-202 |
| 0137 | 2026-11-09 | T-145: `M-o` previews PDFs in a side window | T-145 | D-201 |
| 0136 | 2026-11-09 | T-143: roll-mode scrolling in step without a redisplay | T-143 | D-200 |
| 0135 | 2026-11-09 | T-142: every PDF in pdf-tools | T-142 | D-199, D-192 |
| 0134 | 2026-11-08 | S22: pdf-tools PASS on both machines | T-138 | D-190, D-192 |
| 0133 | 2026-11-08 | llm_vibecoding_standard 2.15.1 -> 2.17.1 | - | D-193 |
| 0132 | 2026-11-08 | T-139: edited buffer whose file changed asked as CLion | T-139 | D-191 |
| 0131 | 2026-11-07 | T-135: Markdown to PDF through pandoc and LaTeX | T-135 | D-184 |
| 0130 | 2026-11-05 | T-133: one fd listing per project, submodule pass off | T-133 | D-183 |
| 0129 | 2026-11-05 | T-134: ty on the Mac, MacPorts' and the user's packages found | T-134, T-121 | D-180 - D-182 |
| 0128 | 2026-11-05 | T-133 reverted: no call slower than today's listing | T-133 | D-179 |
| 0127 | 2026-11-05 | T-133: projectile's lists kept while their directories hold | T-133 | D-177 |
| 0126 | 2026-11-05 | S21: projectile's lists checked by directory times, PASS with m2 | S21, T-133 | D-177 |
| 0125 | 2026-11-04 | S19 criterion 6 on RMO-drafts: FAIL, S19 FAIL | S19, T-132 | D-174, O-84 |
| 0124 | 2026-11-04 | S19 on hp-elitedesk: criteria 1 - 5 pass, criterion 6 open | S19, T-132 | D-171 .. D-173, O-83 |
| 0123 | 2026-11-04 | T-131: refresh first, S20 `shipped` PASS on the Mac; T-131 done | T-131 | D-169 |
| 0122 | 2026-11-04 | T-131: shown buffers refreshed before the remaining reverts; Arch PASS | T-131 | D-169 |
| 0121 | 2026-11-04 | D-168 revisited: refresh first keeps the bound, shown buffers current sooner | S20 | D-168, O-82 |
| 0120 | 2026-11-04 | S20 probes: the slow revert is GC, the filter's lookups per record, steps leave gaps | S20 | D-168 |
| 0119 | 2026-11-04 | The rewritten reverter: S20 `shipped` PASS on Arch; T-128 done | T-128, S20 | D-168 |
| 0118 | 2026-11-04 | The reverter reverts in timer steps | T-128, S20 | D-167, D-168 |
| 0117 | 2026-11-04 | S20 `fswatch-chunked`: PASS on the Mac | S20 | D-167 |
| 0116 | 2026-11-04 | S20 `fswatch-chunked`: PASS on Arch, the Mac on H-25 | S20 | D-167 |
| 0115 | 2026-11-04 | S20 on Arch: `fswatch-shown` runs 4 - 6 and `shipped` fail criterion 3 | S20, T-128 | D-166 |
| 0114 | 2026-11-04 | D-164: S18 rerun on the Mac with a correct CPU clock | S18 | D-164 |
| 0113 | 2026-11-04 | T-128: project buffers follow their files through one fswatch per root | T-128 | D-153, D-161 - D-163 |
| 0112 | 2026-11-04 | D-161: O-79 closed; with the on-access scan off the freeze is gone | S20 | D-161 |
| 0111 | 2026-11-03 | D-160: the residual stall traced; the Mac's on-access scan, not the pipe | S20 | D-160, O-80 |
| 0110 | 2026-11-04 | S20 `fswatch-shown`: PASS on Arch, S20 passes on both machines | S20 | D-153 |
| 0109 | 2026-11-03 | D-159: the residual write stall sampled, clangd in read | S20 | D-159 |
| 0108 | 2026-11-03 | D-158: clangd waits in read; Emacs's timers were the freeze, (e) cuts it | S20 | D-158, D-156 |
| 0107 | 2026-11-03 | D-157: CPU contention does not explain the stalled writes | S20 | D-157 |
| 0106 | 2026-11-03 | T-129: the stall is the header-flags flag plus timers inside Emacs's write | T-129 | D-155 |
| 0105 | 2026-11-03 | S20 D-154: writes to clangd are the back-to-back block | S20 | D-154 |
| 0104 | 2026-11-03 | S20 eglot's share on RMO-drafts: PASS on the Mac; O-79 | S20 | D-153 |
| 0103 | 2026-11-03 | S20 `fswatch-shown`: PASS on the Mac, Arch left | S20 | D-153, D-151, D-152 |
| 0102 | 2026-11-02 | S20 Mac runs 1 - 6: FAIL on VC refresh steps | S20 | D-148, D-149 |
| 0101 | 2026-11-02 | S20 Arch runs 1 - 3: PASS, Mac left | S20 | D-148 |
| 0100 | 2026-10-29 | T-127: unedited buffers follow their files | T-127 | D-147 |
| 0099 | 2026-10-25 | T-126: R and LaTeX removed | T-126 | D-145 |
| 0098 | 2026-10-21 | The Mac run of H-15; fswatch 0005: `Created` once per file | T-125, T-119 | D-144 |
| 0097 | 2026-10-21 | T-123: ty's return type inference, opt-in per project | T-123 | D-142 |
| 0096 | 2026-10-21 | T-122: gaps inside a word; `M-o` matches file names | T-122 | D-141 |
| 0095 | 2026-10-21 | T-120: the Python server per platform, ty on Arch | T-120 | D-140 |
| 0094 | 2026-10-21 | T-119: eglot's file watches through the patched fswatch | T-119 | D-127, D-121 |
| 0093 | 2026-10-21 | S18 PASS on the Mac (`dedup`); D-127 gated through | S18 | D-127 |
| 0092 | 2026-10-21 | T-118: a project's library index reaches clangd | T-118 | D-130, D-131, D-133 |
| 0091 | 2026-10-21 | T-027 on Arch; S17: use-package in the JIT's Emacs | T-027, S17 | D-131 |
| 0090 | 2026-10-21 | S10, S18 run 2; ty's diagnostics explained | S10, S18 | D-130 |
| 0089 | 2026-10-20 | Arch runs: S10, S16, S18, bench; ty researched | S10, S16, S18 | none (O-72) |
| 0088 | 2026-10-20 | Standard 2.15.1, without `B-n` | standard | D-129 |
| 0087 | 2026-10-20 | S18 fswatch backend: Mac dry run, 5 of 5 | S18 | D-127 |
| 0086 | 2026-10-20 | Standard 2.14.0; O-70, O-71 revisited | standard | none |
| 0085 | 2026-10-20 | T-111: Arch clangd follows the installed LLVM | T-111 | D-123 |
| 0084 | 2026-10-20 | Review of 5a23316 folded in; S16, S17 dry runs | review | D-122..125 |
| 0083 | 2026-10-20 | T-110: Emacs's own eglot, macOS watch advice | T-110 | D-121 |
| 0082 | 2026-10-20 | T-109: LSP 3.18 matching with tiers in every prompt | T-109 | D-120 |
| 0081 | 2026-10-19 | T-108: clangd 0013, mid-word ranked by shape | T-108 | D-119 |
| 0080 | 2026-10-19 | S15: mid-word ranked by shape, PASS on RMO | S15, T-107 | D-119 |
| 0079 | 2026-10-19 | T-106: eglot finders with Emacs 31's xref | T-106 | D-117 |
| 0078 | 2026-10-19 | T-105: `make packages` resets patched files | T-105 | D-116 |
| 0077 | 2026-10-19 | T-104: clangd 0010 - 0012, symbol options | T-104 | D-113, D-114 |
| 0076 | 2026-10-15 | T-102: one shared watch per directory | T-102 | D-111 |
| 0075 | 2026-10-15 | T-090: eglot vendored with the partial-watch patch | T-090 | D-108 |
| 0074 | 2026-10-15 | T-098: fswatch built without event loss | T-098 | D-109 |
| 0073 | 2026-10-15 | T-087: `M-o` symbol sources per server | T-087 | D-106 |
| 0072 | 2026-10-15 | T-084: symbols in clangd's order, `M-o` ignores case | T-084 | D-105 |
| 0071 | 2026-10-14 | T-080: `make test` in a temporary HOME | T-080 | D-104 |
| 0070 | 2026-10-14 | T-078: latexindent as texlab runs it | T-078 | D-103 |
| 0069 | 2026-10-14 | S13: index through a symlink, PASS on Arch | S13, T-077 | none |
| 0068 | 2026-10-14 | T-074: LaTeX buffers and regions by latexindent | T-074 | D-101 |
| 0067 | 2026-10-14 | T-073: patched clangd on macOS at LLVM 23.1.3 | T-073 | D-100 |
| 0066 | 2026-10-14 | S12: change signature, FAIL; calls in templates | S12, T-069 | none |
| 0065 | 2026-10-14 | patched clang-change-namespace, `C-c l N` | T-072 | D-097 |
| 0064 | 2026-10-14 | snippets: yasnippet, its collection on `C-c y` | T-071 | D-095 |
| 0063 | 2026-10-14 | clang-tidy fixes and clang-move on `C-c l` | T-068 | D-094 |
| 0062 | 2026-10-13 | navigation clicks, right-click menu | T-066 | D-093 |
| 0061 | 2026-10-13 | LaTeX: AUCTeX, texlab, `C-c l b`; init-lsp.el | T-065 | D-090..91 |
| 0060 | 2026-10-13 | `M-o` previews after a pause in typing | T-064 | D-088 |
| 0059 | 2026-10-13 | `M-o` `< l` lists as `C-c l s` for empty input | T-063 | D-086 |
| 0058 | 2026-10-13 | project symbols: one URI matcher for every server | T-062 | D-085 |
| 0057 | 2026-10-13 | project symbols: cap, URI encoding, case | T-061 | D-083 |
| 0056 | 2026-10-13 | `M-o` symbols: the project's, all on `l` | T-060 | D-082 |
| 0055 | 2026-10-13 | `C-c p ?` over projectile's files, ripgrep on macOS | T-057 | D-081 |
| 0054 | 2026-10-12 | narrow keys listed 0.2 s after `<` | T-056 | D-080 |
| 0053 | 2026-10-11 | S11 run 4: narrowed `M-o` as calm as `C-c l s` | S11 | D-079 |
| 0052 | 2026-10-11 | consult patch: hidden sources leave the list | T-055 | D-079 |
| 0051 | 2026-10-11 | S11 run 3: PASS, the shipped command on RMO | S11 | D-074..78 |
| 0050 | 2026-10-11 | T-049: go to anything on `M-o` | T-049 | D-074..78 |
| 0049 | 2026-10-11 | S11 run 2: PASS, the whole prompt on RMO | S11 | D-077 |
| 0048 | 2026-10-11 | S11 run 1: go to anything, one letter slow on deal.II | S11 | D-074 |
| 0047 | 2026-10-10 | T-046: `# %%` cells in Python and R, ESS | T-046 | D-072 |
| 0046 | 2026-10-10 | T-044: fixes to vendored packages as patch files | T-044 | D-069 |
| 0045 | 2026-10-10 | T-042: warning for a source not in the database | T-042 | D-068 |
| 0044 | 2026-10-10 | T-038: C++ indentation from plain dir-locals | T-038 | D-062 |
| 0043 | 2026-10-10 | T-035: RET by clangd (superseded, D-065) | T-035 | D-061 |
| 0042 | 2026-10-09 | T-033: patch 0009, re-index flagged shards | T-033 | D-060 |
| 0041 | 2026-10-09 | T-020: patch 0008, a known includer at once | T-020 | D-059 |
| 0040 | 2026-10-09 | T-030: debug targets from CMake's file API | T-030 | D-056 |
| 0039 | 2026-10-09 | T-031: platform defaults files | T-031 | D-055 |
| 0038 | 2026-10-09 | T-027: load measurements on the Mac | T-027 | O-24 |
| 0037 | 2026-10-09 | T-028: review of the debug and presets code | T-028 | D-016, O-25 |
| 0036 | 2026-10-09 | T-023: the patched clangd built on macOS | T-023 | D-052 |
| 0035 | 2026-10-09 | T-022: lldb-preset next to gdb-preset | T-022 | D-051 |
| 0034 | 2026-10-09 | T-021: the config starts on macOS | T-021 | D-050, D-054 |
| 0033 | 2026-10-08 | v0.4.1: the tree opens only on C-c t again | v0.4.1 | D-049 |
| 0032 | 2026-10-08 | Milestone v0.4.0: polish | v0.4 | D-038..D-048 |
| 0031 | 2026-10-08 | Code review v0.2.0..HEAD folded in | review | D-045, D-048 |
| 0030 | 2026-10-08 | T-018: Python rides along | T-018 | D-045 |
| 0029 | 2026-10-08 | T-019: patch 0007, header wait ends at the includers | T-019 | D-047 |
| 0028 | 2026-10-08 | T-019: patch 0006, header waits for the handover | T-019 | D-046 |
| 0027 | 2026-10-08 | S9 run 1: PASS, header races the index handover | S9 | none |
| 0026 | 2026-10-08 | T-016, T-017: diff-hl and breadcrumb | T-016, T-017 | D-042, D-043 |
| 0025 | 2026-10-08 | T-007: code commands on `C-c l` | T-007 | D-004 |
| 0024 | 2026-10-08 | T-010: package manuals in `C-h i` | T-010 | D-039 |
| 0023 | 2026-10-08 | T-008: performance baseline, startup GC | T-008 | D-038 |
| 0022 | 2026-10-08 | Milestone v0.2.0: build and debug | v0.2 | D-030..D-037 |
| 0021 | 2026-10-08 | T-005: build the active preset from any buffer | T-005 | D-035 |
| 0020 | 2026-10-08 | T-006 fix: `gdb-preset` targets from build.ninja | T-006 | D-033 |
| 0019 | 2026-10-08 | T-006: dape `gdb-preset`, a preset program | T-006 | D-031, D-032 |
| 0018 | 2026-10-08 | S2 run 1: PASS, dape + gdb on RMO | S2 | D-002 |
| 0017 | 2026-10-08 | Milestone v0.1.0: navigation | v0.1 | D-001..D-029 |
| 0016 | 2026-10-08 | Project tree on `C-c t`, following the project | owner | D-029 |
| 0015 | 2026-10-08 | T-011: header flags from the index (patch 0005) | T-011 | D-028 |
| 0014 | 2026-10-08 | T-014: the patched clangd in the config | T-014 | D-026, D-027 |
| 0013 | 2026-10-08 | S8 run 2: PASS, patched clangd 7x faster on RMO | S8 | D-025 |
| 0012 | 2026-10-08 | S8 run 1: 7x faster, a references bug found and fixed | S8 | D-025 |
| 0011 | 2026-10-08 | clangd answers navigation from its index (local patch) | S8 | D-025 |
| 0009 | 2026-10-08 | S6 PASS: ccls answers from its disk index | S6 | none yet |
| 0008 | 2026-10-08 | S5 closed; ccls and PR 175209 spikes set up | S5-S7 | D-021, D-022 |
| 0007 | 2026-10-08 | S5 run 1: warm-up tenfold faster, FAIL | S5 | none |
| 0006 | 2026-10-08 | T-004 fixes: library headers, completion | T-004 | D-019, D-020 |
| 0005 | 2026-10-07 | T-004: eglot + clangd from the active preset | T-004 | D-016..18 |
| 0004 | 2026-10-07 | T-003: completion stack | T-003 | D-006 |
| 0003 | 2026-10-07 | S1 run 2: PASS, cold headers open | S1 | D-016 |
| 0002 | 2026-10-07 | T-002: config skeleton and pinned packages | T-002 | D-006, D-014 |
| 0001 | 2026-10-07 | S1 run 1: database found, standard missing | S1 | D-011..13 |
