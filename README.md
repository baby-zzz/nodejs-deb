# nodejs-deb

Debian package `nodejs` (amd64, arm64) made from the **official Node.js binary releases**, published through the signed APT repository https://baby-zzz.github.io/apt/ (repo https://github.com/baby-zzz/apt). Nothing is compiled.

- Series: `NODE_MAJOR` in `config.env` (22; CI uses node22). Version `<upstream>-1babyzzz<N>`.
- Workflow `build` (daily 01:41 UTC, or by hand): reads https://nodejs.org/dist/index.json for the newest release of that major; if there is no GitHub release for it, downloads `node-v<ver>-linux-x64.tar.xz` and `-linux-arm64.tar.xz`, `SHASUMS256.txt` and `SHASUMS256.txt.sig`, verifies the signature against the **pinned** release keys (`keys/`), then each tarball's sha256, builds the packages, installs each in a clean `ubuntu:26.04` container on a native runner (amd64 and arm64) and checks `node -v`, `npm -v`, ABI 127, and that `npm` is next to the real `node`; then creates the GitHub release (both `.deb`, `SHA256SUMS`, upstream `SHASUMS256.txt` and `.sig`).
- Layout: everything in `/usr/lib/nodejs` (npm, npx, corepack as in the tarball), `/usr/bin/node`, `npm`, `npx`, `corepack` link into `/usr/lib/nodejs/bin`, headers at `/usr/include/node`. `Provides: npm`, `Conflicts`/`Replaces`: `npm`, `nodejs-legacy`, `nodejs-doc`, `libnode-dev`; same package name as Ubuntu's and NodeSource's `nodejs`, so it upgrades them in place (pin it, see the APT repository README).
- No secrets and no signing key here; the APT repository's `publish` workflow collects the releases and checks every asset against `SHA256SUMS`.

## Pinned keys

`keys/node-release-keys.gpg` holds the eight Node.js release team primary keys listed under "Release keys" in https://github.com/nodejs/node/blob/main/README.md, taken from commit `191b8584e245a1badb02842c258e7c86a099cfe0` of `main` (2026-12-21); fingerprints in `keys/FINGERPRINTS`. Each key was downloaded by fingerprint from https://keys.openpgp.org and the keyring is checked against the list by `scripts/verify-keyring.sh` on every run. The current 22.x `SHASUMS256.txt.sig` verifies with this keyring (signer `5BE8A3F6C8A5C01D106C0AD820B1A390B168D356`, Antoine du Hamel). If a release is signed by someone else the workflow fails; add the key from the README's list on purpose.

## Licence

Scripts: MIT. Node.js: MIT (with bundled components under their own licences), text in the package's `/usr/share/doc/nodejs/copyright`.
