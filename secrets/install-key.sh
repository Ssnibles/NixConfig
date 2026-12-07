#!/usr/bin/env bash
# Install the shared sops age key on this host.
# Usage: sudo secrets/install-key.sh [key-file]
# With no argument, paste the key and press Ctrl-D.
set -euo pipefail

target=/var/lib/sops-nix/key.txt

if [ "$(id -u)" -ne 0 ]; then
  exec sudo -- "$0" "$@"
fi

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

if [ $# -gt 0 ] && [ "$1" != "-" ]; then
  if [ ! -r "$1" ]; then
    echo "install-key: cannot read $1" >&2
    exit 1
  fi
  cat -- "$1" >"$tmp"
else
  echo "Paste the age private key from the password manager, then press Ctrl-D." >&2
  cat >"$tmp"
fi

if ! grep -q '^AGE-SECRET-KEY-1' "$tmp"; then
  echo "install-key: no AGE-SECRET-KEY-1 line found" >&2
  exit 1
fi

install -d -m 0755 "$(dirname "$target")"
install -m 0400 "$tmp" "$target"

echo "Installed $target" >&2
if command -v age-keygen >/dev/null 2>&1; then
  echo "Public key: $(age-keygen -y "$target")" >&2
fi
