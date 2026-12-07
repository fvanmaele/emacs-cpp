"""S29 setup: the two git roots and the outside folder in RUN_DIR (fresh, real path).

Usage: python3 -I setup.py RUN_DIR
Names are written as bytes, so the decomposed (NFD) one reaches the disk as given.
"""
import os
import subprocess
import sys

run = sys.argv[1]
env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t",
           GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def git_root(root, files):
    for name, text in files.items():
        write(os.path.join(root, name), text)
    subprocess.run(["git", "init", "-q", "-b", "main", root], check=True, env=env)


proj = os.path.join(run, "Proj")
git_root(proj, {
    "src/a.cc": "// C0\n",
    "src/Foo.cc": "// C1\n",
    "src/a\u0308.cc": "// C3\n",  # NFD: a + COMBINING DIAERESIS
    "src/\u00f6.cc": "// C4\n",   # NFC: o with diaeresis
    "src/a2.cc": "// C5\n",
    "include/b.h": "// C6\n",
    ".gitignore": "out/\n",
    "out/gen/x.h": "// C6u\n",     # untracked: VC does not follow the link
})
os.symlink("src/a2.cc", os.path.join(proj, "link.cc"))
os.symlink("include", os.path.join(proj, "inc"))
os.symlink("../outside", os.path.join(proj, "ext"))
os.symlink("out/gen", os.path.join(proj, "gen"))
write(os.path.join(run, "outside", "c.h"), "// C7\n")
git_root(os.path.join(run, "Proj2"), {"src/d.cc": "// C2\n"})
# C8: the root's own name decomposed (U + COMBINING DIAERESIS), as Emacs makes it.
proj8 = os.path.join(run, "ProjU\u0308")
git_root(proj8, {"src/e.cc": "// C8\n"})
for root in (proj, os.path.join(run, "Proj2"), proj8):
    subprocess.run(["git", "-C", root, "add", "."], check=True, env=env)
    subprocess.run(["git", "-C", root, "commit", "-qm", "s29"], check=True, env=env)
print("names in Proj/src:", sorted(ascii(n) for n in os.listdir(os.path.join(proj, "src"))))
