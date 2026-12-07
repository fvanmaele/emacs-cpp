#!/usr/bin/env python3
"""O-93: positive control for flagged.py, and patch 0009's retry in the log.

A stub project in RUN_DIR (a fresh directory the caller made): a.cc includes a
missing header (errors), b.cc is clean, both include common.h.  Session 1
indexes; session 2 restarts, and its verbose log must name a reindex for
errors.  Then `python3 -I flagged.py RUN_DIR/proj/.cache/clangd/index` must
count 1 flagged TU.  Nothing outside RUN_DIR is written.
Usage: python3 -I flagged-control.py CLANGD RUN_DIR
"""
import json
import os
import sys
import time

clangd, run = sys.argv[1], sys.argv[2]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import lsp  # noqa: E402  (this folder's lsp.py)

src = os.path.join(run, "proj")
os.makedirs(src)
files = {
    "common.h": "#pragma once\ninline int common() { return 1; }\n",
    "a.cc": '#include "common.h"\n#include "generated.h"\nint a() { return common() + gen(); }\n',
    "b.cc": '#include "common.h"\nint b() { return common(); }\n',
}
for name, text in files.items():
    with open(os.path.join(src, name), "w") as f:
        f.write(text)
db = [{"directory": src, "file": os.path.join(src, n),
       "arguments": ["c++", "-std=c++17", "-c", n]} for n in ("a.cc", "b.cc")]
with open(os.path.join(src, "compile_commands.json"), "w") as f:
    json.dump(db, f)

argv = [clangd, "--background-index", "--log=verbose", "--enable-config=false"]
for session in (1, 2):
    log = os.path.join(run, "session%d.log" % session)
    c = lsp.Client(argv, src, log)
    c.initialize(src)
    c.did_open(os.path.join(src, "b.cc"))
    ended = c.wait_index_end(120)
    time.sleep(1)
    c.stop()
    print("session %d: index end %s" % (session, ended))
    with open(log) as f:
        for line in f:
            if "indexed with errors" in line:
                print("  log: " + line.strip()[:160])
