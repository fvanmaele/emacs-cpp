"""S26 (T-176): the copy's compile database. Spike code, never promoted.

Usage: python3 -I database.py DATABASE SOURCE COPY > COPY/build/<preset>/compile_commands.json
Rewrites SOURCE's paths to COPY and adds src/s26_sites.cc with src/main.cc's command.
"""
import json
import sys

database, source, copy = sys.argv[1], sys.argv[2].rstrip("/"), sys.argv[3].rstrip("/")
text = open(database).read().replace(source + "/", copy + "/")
entries = json.loads(text)
main = [e for e in entries if e["file"].endswith("/src/main.cc")]
if len(main) != 1:
    sys.exit("s26: expected one src/main.cc entry in %s, found %d" % (database, len(main)))
sites = dict(main[0])
for key in ("command", "file", "output"):
    if key in sites:
        sites[key] = sites[key].replace("src/main.cc", "src/s26_sites.cc")
if "arguments" in sites:
    sites["arguments"] = [a.replace("src/main.cc", "src/s26_sites.cc") for a in sites["arguments"]]
entries.append(sites)
json.dump(entries, sys.stdout, indent=2)
print()
