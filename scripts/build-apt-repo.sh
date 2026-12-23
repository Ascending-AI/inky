#!/usr/bin/env bash
# Produce a fresh flat repository for one Ubuntu release.
set -euo pipefail
if (( $# < 3 )); then
  echo "Usage: $0 NEW_DIRECTORY SIGNING_FINGERPRINT INKY.deb [...]" >&2
  exit 2
fi
out=$1
key=$2
shift 2
mkdir -p -- "$(dirname "$out")"
mkdir -- "$out"
for deb; do
  [[ $(dpkg-deb -f "$deb" Package) == inky ]] || exit 1
  version=$(dpkg-deb -f "$deb" Version)
  arch=$(dpkg-deb -f "$deb" Architecture)
  install -m 0644 "$deb" "$out/inky_${version}_${arch}.deb"
done
cd "$out"
apt-ftparchive packages . > Packages
gzip -n -9 -c Packages > Packages.gz
apt-ftparchive -o APT::FTPArchive::Release::Origin=Inky release . > Release.tmp
mv Release.tmp Release
gpg --local-user "$key" --clearsign --output InRelease Release
gpg --export-options export-minimal --export "$key" > inky.gpg
test -s inky.gpg
