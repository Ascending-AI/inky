#!/usr/bin/env bash
set -euo pipefail
usage() {
  echo "Usage: $0 ./inky.deb | https://host/apt/ubuntu-26.04 TRUSTED-KEY.gpg" >&2
  exit 2
}
arch=$(dpkg --print-architecture)
if [[ $# == 1 && $1 == *.deb && -f $1 ]]; then
  deb=$(realpath -- "$1")
  [[ $(dpkg-deb -f "$deb" Package) == inky && $(dpkg-deb -f "$deb" Architecture) == "$arch" ]] || usage
  exec sudo apt-get install "$deb"
fi
[[ $# == 2 && $1 =~ ^https://[a-zA-Z0-9.-]+(:[0-9]+)?(/[a-zA-Z0-9._/-]*)?$ && -s $2 ]] || usage
key=/etc/apt/keyrings/inky.gpg
source_file=/etc/apt/sources.list.d/inky.sources
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/inky.sources" <<SOURCES
Types: deb
URIs: ${1%/}/
Suites: ./
Architectures: $arch
Signed-By: $key
SOURCES
# Verify the URL, signature and architecture before changing system sources.
mkdir -p "$tmp/lists/partial"
cp -- "$2" "$tmp/inky.gpg"
sed "s|^Signed-By: .*|Signed-By: $tmp/inky.gpg|" "$tmp/inky.sources" > "$tmp/test.sources"
opts=(-o Dir::Etc::sourcelist="$tmp/test.sources" -o Dir::Etc::sourceparts=-
      -o Dir::State::lists="$tmp/lists" -o Dir::Cache="$tmp" -o Dir::State::status=/dev/null)
apt-get "${opts[@]}" --error-on=any update
apt-cache "${opts[@]}" show inky >/dev/null
sudo install -d -m 0755 /etc/apt/keyrings
sudo install -m 0644 -- "$tmp/inky.gpg" "$key"
sudo install -m 0644 "$tmp/inky.sources" "$source_file"
sudo apt-get -o Dir::Etc::sourcelist="$source_file" -o Dir::Etc::sourceparts=- \
  -o APT::Get::List-Cleanup=0 --error-on=any update
sudo apt-get install inky
