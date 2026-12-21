#!/usr/bin/env bash
# Prints the newest release of NODE_MAJOR from https://nodejs.org/dist/index.json (without the leading v).
set -euo pipefail
cd "$(dirname "$0")/.."
. ./config.env
curl -fsS --retry 3 https://nodejs.org/dist/index.json | python3 -I -c '
import json, sys
major = sys.argv[1]
d = json.load(sys.stdin)
v = [x["version"][1:] for x in d if x["version"].startswith("v" + major + ".")]
key = lambda s: tuple(int(p) for p in s.split("."))
if not v: sys.exit("no release for major " + major)
print(max(v, key=key))' "$NODE_MAJOR"
