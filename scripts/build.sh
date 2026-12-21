#!/usr/bin/env bash
# build.sh <version> <revision> <workdir>: fetches and verifies the official tarballs and packages
# nodejs_<version>-1babyzzz<revision>_{amd64,arm64}.deb into <workdir>/out. No compilation.
set -euo pipefail
v="$1"; rev="$2"; work="$3"
root="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$work/src" "$work/out"; work=$(cd "$work" && pwd)
"$root/scripts/fetch-verify.sh" "$v" "$work/src"
ver="$v-1babyzzz$rev"
for pair in amd64:x64 arm64:arm64; do
  arch=${pair%%:*}; nodearch=${pair##*:}
  d="$work/pkgroot-$arch"; rm -rf "$d"; mkdir -p "$d/DEBIAN" "$d/usr/lib/nodejs" "$d/usr/bin" "$d/usr/include" "$d/usr/share/doc/nodejs" "$d/usr/share/man/man1"
  tar -xJf "$work/src/node-v$v-linux-$nodearch.tar.xz" -C "$d/usr/lib/nodejs" --strip-components=1
  L="$d/usr/lib/nodejs"
  [ -x "$L/bin/node" ] && [ -e "$L/lib/node_modules/npm/bin/npm-cli.js" ] || { echo "unexpected tarball layout" >&2; exit 1; }
  npmver=$(python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))["version"])' "$L/lib/node_modules/npm/package.json")
  # docs, licence, man page, headers
  mv "$L/LICENSE" "$d/usr/share/doc/nodejs/copyright"
  mv "$L/README.md" "$L/CHANGELOG.md" "$d/usr/share/doc/nodejs/"
  gzip -9n "$d/usr/share/doc/nodejs/CHANGELOG.md"
  gzip -9n -c "$L/share/man/man1/node.1" > "$d/usr/share/man/man1/node.1.gz"; rm -rf "$L/share/man"
  ln -s ../lib/nodejs/include/node "$d/usr/include/node"
  # the tarball's bin/ links (npm, npx, corepack) stay inside /usr/lib/nodejs/bin, next to the real node
  for b in node npm npx corepack; do
    [ -e "$L/bin/$b" ] || { [ "$b" = corepack ] && continue; echo "missing bin/$b" >&2; exit 1; }
    ln -s "../lib/nodejs/bin/$b" "$d/usr/bin/$b"
  done
  cat >> "$d/usr/share/doc/nodejs/copyright" <<'C'

---
This package repackages the official, signature-verified Node.js binary release from https://nodejs.org/dist/
without changes (https://github.com/baby-zzz/nodejs-deb). Node.js is released under the MIT licence (above);
it bundles V8, OpenSSL, ICU, npm and others under their own licences, see the text above and the CHANGELOG.
Source: https://github.com/nodejs/node
C
  size=$(du -sk "$d/usr" | cut -f1)
  cat > "$d/DEBIAN/control" <<C
Package: nodejs
Version: $ver
Architecture: $arch
Maintainer: Baby Zzz's APT Repository <apt@babyzzz.app>
Installed-Size: $size
Section: web
Priority: optional
Depends: libc6 (>= 2.28), libgcc-s1, libstdc++6 (>= 8)
Recommends: ca-certificates
Provides: npm (= $npmver), node-corepack
Conflicts: npm, nodejs-legacy, nodejs-doc, libnode-dev
Replaces: npm, nodejs-legacy, nodejs-doc, libnode-dev, node-corepack
Homepage: https://nodejs.org/
Description: Node.js $v (official binary) with npm, npx and corepack
 Node.js JavaScript runtime repackaged from the official nodejs.org binary
 release after its PGP signature and SHA-256 checksum were verified. npm,
 npx and corepack come from the tarball. /usr/bin/node, npm and npx point
 into /usr/lib/nodejs/bin, so npm is next to the real node.
C
  find "$d" -type d -exec chmod 0755 {} +
  dpkg-deb --root-owner-group -Zxz --build "$d" "$work/out/nodejs_${ver}_${arch}.deb"
done
ls -l "$work/out"
