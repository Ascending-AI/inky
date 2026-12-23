#!/usr/bin/env bash
# Exercise signature verification and package selection without editing system APT.
set -euo pipefail
cd "$(dirname "$0")/.."
deb=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GNUPGHOME="$tmp/gnupg"
mkdir -m 700 "$GNUPGHOME"
gpg --batch --passphrase '' --quick-generate-key "Inky packaging test" ed25519 sign 1d
fingerprint=$(gpg --with-colons --list-secret-keys | awk -F: '$1=="fpr" {print $10; exit}')
scripts/build-apt-repo.sh "$tmp/repo" "$fingerprint" "$deb"
cd "$tmp"
mkdir -p lists/partial
echo "deb [signed-by=$tmp/repo/inky.gpg] file:$tmp/repo ./" > test.list
opts=(-o Dir::Etc::sourcelist="$tmp/test.list" -o Dir::Etc::sourceparts=-
      -o Dir::State::lists="$tmp/lists" -o Dir::Cache="$tmp" -o Dir::State::status=/dev/null)
apt-get "${opts[@]}" --error-on=any update
version=$(dpkg-deb -f "$deb" Version)
apt-get "${opts[@]}" download "inky=$version"
cmp "$deb" ./inky_*.deb
sed -i 's/^Origin: Inky/Origin: Invalid/' repo/InRelease
if apt-get "${opts[@]}" --error-on=any update >log 2>&1; then
  echo "Accepted a modified signature" >&2
  exit 1
fi
grep -Ei 'sig(nature)?|OpenPGP' log
