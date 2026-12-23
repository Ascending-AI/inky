#!/usr/bin/env bash
# Build from the checkout without changing the project's release version.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ${1:-} == --deps ]]; then
  sudo apt-get update
  sudo apt-get install --no-install-recommends build-essential pkg-config libssl-dev \
    libwebkit2gtk-4.1-dev libxdo-dev librsvg2-dev file
  shift
fi
args=()
if (( $# )); then
  [[ $# == 1 && $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
    echo "Usage: $0 [--deps] [X.Y.Z]" >&2
    exit 2
  }
  args=(--config "{\"version\":\"$1\"}")
fi
# Keep the release toolchain local, including Tauri's nested pnpm build.
if [[ $(pnpm --version 2>/dev/null || true) != 10.* ]]; then
  command -v corepack >/dev/null || { echo "Install pnpm 10 or Corepack" >&2; exit 1; }
  shim=$(mktemp -d)
  trap 'unlink "$shim/pnpm"; rmdir "$shim"' EXIT
  printf '%s\n' '#!/bin/sh' 'exec corepack pnpm@10.9.0 "$@"' > "$shim/pnpm"
  chmod +x "$shim/pnpm"
  export PATH="$shim:$PATH"
fi
pnpm install --frozen-lockfile --ignore-scripts
pnpm tauri build --bundles deb "${args[@]}" -- --locked
