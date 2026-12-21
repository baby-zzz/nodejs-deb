#!/usr/bin/env bash
# test-install.sh <expected-version> : run as root in a clean Ubuntu container with the .deb in /debs.
set -euo pipefail
exp="$1"
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq /debs/nodejs_*_"$(dpkg --print-architecture)".deb
dpkg -s nodejs | grep -E '^(Package|Version|Architecture|Provides|Conflicts|Replaces):'
echo "node -v   = $(node -v)";  [ "$(node -v)" = "v$exp" ]
echo "npm -v    = $(npm -v)"
echo "npx -v    = $(npx -v)"
abi=$(node -p process.versions.modules); echo "modules   = $abi"; [ "$abi" = 127 ]
real=$(readlink -f /usr/bin/node); dir=$(dirname "$real"); echo "real node = $real"
[ -x "$dir/npm" ] && [ "$(readlink -f "$dir/npm")" = "$(readlink -f /usr/bin/npm)" ] || { echo "npm is not next to the real node" >&2; exit 1; }
# the deploy's NODE_BIN_DIR logic
NODE_BIN_DIR=$(dirname "$(readlink -f "$(command -v node)")"); PATH="$NODE_BIN_DIR:$PATH" npm --version >/dev/null
node -e 'require("crypto").createHash("sha256").update("x").digest("hex"); console.log("openssl", process.versions.openssl)'
[ -e /usr/bin/corepack ] && corepack --version
t=$(mktemp -d); cd "$t"; echo '{"name":"t","version":"1.0.0"}' > package.json; npm install --offline --no-audit --no-fund >/dev/null 2>&1 || npm ci --offline >/dev/null 2>&1 || true
echo NODE TESTS PASSED
