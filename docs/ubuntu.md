# Inky on Ubuntu 26.04

## Install a downloaded package

From the checkout, pass the path to a trusted build for your CPU.

```sh
./scripts/install-ubuntu.sh ~/Downloads/Inky_0.1.0_amd64.deb
```

With only the package, use `sudo apt install ./Inky_0.1.0_amd64.deb`.
Open Inky from Applications or run `inky`. Local installs need a newer
package for upgrades unless you also configure an APT source.

## Build locally

Use Node 22, pnpm 10 (or Corepack) and a current stable Rust toolchain. The first command
installs Ubuntu build dependencies with sudo and builds as your regular user.
Omit `--deps` on subsequent builds. The optional version overrides the
checkout's default for this build only.

```sh
./scripts/build-deb.sh --deps 0.1.0
./scripts/install-ubuntu.sh src-tauri/target/release/bundle/deb/Inky_0.1.0_amd64.deb
```

## Publish signed updates

Build on Ubuntu 26.04. Install `apt-utils` and `gnupg`. Use a dedicated
OpenPGP signing key, keep the private key off the web server and use its
full fingerprint. Set `FINGERPRINT` to that value before running these commands.

```sh
deb=src-tauri/target/release/bundle/deb/Inky_0.1.0_amd64.deb
./scripts/test-apt.sh "$deb"
./scripts/build-apt-repo.sh dist/ubuntu-26.04 "$FINGERPRINT" "$deb"
```

Use a new output directory per release. Serve its contents at a stable HTTPS
URL. Upload packages and indexes first and InRelease last. Keep previous
package files available for clients with cached indexes. Increase the version
for every update. The test uses a disposable key and isolated APT lists.

## Subscribe a machine

Obtain the binary inky.gpg keyring from the maintainer. Check its fingerprint
against an independent trusted channel before installation. Replace the
example URL with the actual repository location.

```sh
gpg --show-keys --fingerprint ./inky.gpg
./scripts/install-ubuntu.sh https://packages.example.org/inky/ubuntu-26.04 ./inky.gpg
```

The installer scopes the key to this repository. For later releases run
`sudo apt update && sudo apt install --only-upgrade inky`.

## Remove

```sh
sudo apt remove inky
sudo rm -f /etc/apt/sources.list.d/inky.sources /etc/apt/keyrings/inky.gpg
sudo apt update
```
