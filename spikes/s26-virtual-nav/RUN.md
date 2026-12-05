# S26 - M-. and M-? on virtual methods (T-176)

**Question.** How long do the first and a repeated `M-.` and `M-?` take on a virtual
method, against non-virtual controls, with the patched clangd and with stock clangd, and
which path answers (owner 2026-12-05: "Performance on M-. / M-? for virtual functions";
measure and propose, no prototype)? Patch 0016 (D-212) leaves the references of every
instance method, destructor and conversion function to the parse, virtual or not; the
owner saw "M-? on a virtual method right, with a longer delay" (0142).

**Machine.** The session runs it on the Mac (binding numbers are Arch's, D-057; an Arch
run is an owner item if the result needs one).

**Sites** (`nav.el`'s `s26-sites`), on a copy of RMO-drafts at preset `port-debug`:
- V1: `m.inner(u, u)`, a virtual call through `const rmo::MetricBase&`, in
  `src/s26_sites.cc` (`sites.cc`, added to the copy's database with `src/main.cc`'s
  command). RMO calls its virtual methods only inside templates over an `Oracle`
  parameter, where clangd resolves nothing; the synthetic file includes the real headers.
- V2: `inner` in `virtual double inner(...) const = 0`, the pure virtual declaration in
  `include/rmo/ropt/metric.h`.
- V3: `inner` in the first `double inner(...) const override` of `metric.h`
  (`OperatorMetric`).
- C1: `m.norm(u)`, a non-virtual inline member function (control, still an instance
  method, so 0016 sends its references to the parse).
- C2: `free_control(a)`, a free function (control).

**Method.** `run.sh` (copies, one index session per clangd, then rounds). Each session is
a fresh batch Emacs with the shipped config (`init-test--load`) and a fresh clangd: it
opens the site's file, waits for eglot to connect, then asks the query twice at once
(`xref-backend-definitions` / `xref-backend-references`, what `M-.` / `M-?` call) and
records both times, the distinct locations, and the path the patched clangd's verbose log
names (`index`, `ast`, `?`; stock is `stock`). `M-.` and `M-?` run in separate sessions,
so each first query is the first of its clangd. jsonrpc's 10 s request timeout is raised
to 300 s; a time over 10 s is an error in the shipped config.

**Criteria** (agreed with the session's plan 2026-12-05):
1. Per site and query, the patched clangd's distinct locations equal stock's.
2. The patched first `M-.` is at most 1 s at every site (D-218's limit; binding on Arch
   only, advisory on the Mac).
3. Recorded: first and repeated `M-?` per site, patched against stock, and the answering
   path. A slow path gets an O-n with options.
PASS: criteria 1 and 2 hold in all three runs.

**Run.**
```
S26_WORK=<scratch dir> sh spikes/s26-virtual-nav/run.sh 3 </dev/null
```

**Disk.** Two copies of RMO-drafts' committed files with fmt's sources, their clangd
indexes, Emacs's output and clangd's preamble files, all under `S26_WORK` (measured with
`du` in RESULTS.md).
