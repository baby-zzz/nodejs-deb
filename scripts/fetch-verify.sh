#!/usr/bin/env bash
# fetch-verify.sh <version> <outdir>: downloads SHASUMS256.txt, its signature and the linux-x64 and linux-arm64
# tarballs, verifies the signature against the pinned release keys, then every tarball's sha256. Fails closed.
set -euo pipefail
v="$1"; out="$2"
root="$(cd "$(dirname "$0")/.." && pwd)"
"$root/scripts/verify-keyring.sh"
mkdir -p "$out"; cd "$out"
base="https://nodejs.org/dist/v$v"
curl -fsSL --retry 3 -O "$base/SHASUMS256.txt" -O "$base/SHASUMS256.txt.sig"
gh=$(mktemp -d); trap 'rm -rf "$gh"' EXIT; chmod 700 "$gh"; export GNUPGHOME="$gh"
st=$(gpgv --status-fd 1 --keyring "$root/keys/node-release-keys.gpg" SHASUMS256.txt.sig SHASUMS256.txt 2>/dev/null) || { echo "signature check FAILED" >&2; exit 1; }
printf '%s\n' "$st" | grep -q '^\[GNUPG:\] GOODSIG ' || { echo "no good signature" >&2; exit 1; }
primary=$(printf '%s\n' "$st" | awk '$2=="VALIDSIG"{print $NF}')
grep -q "^$primary " "$root/keys/FINGERPRINTS" || { echo "signer $primary is not a pinned key" >&2; exit 1; }
echo "SHASUMS256.txt signed by pinned key $primary"
for a in x64 arm64; do
  t="node-v$v-linux-$a.tar.xz"
  curl -fsSL --retry 3 -O "$base/$t"
  grep " $t\$" SHASUMS256.txt | sha256sum -c - 
done
