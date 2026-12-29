#!/usr/bin/env bash
# install.sh — install official Tailscale static binaries + state dir under $HOME
# --autostart also starts the watchdog whenever a bot's npm-based connectors launch (edits ~/.npmrc)
set -euo pipefail

AUTOSTART=0
case "${1:-}" in
  "") ;;
  --autostart) AUTOSTART=1 ;;
  *) echo "usage: $0 [--autostart]" >&2; exit 2 ;;
esac

TAILSCALE_VERSION="${TAILSCALE_VERSION:-1.106.6}"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="$HOME/.local/share/tailscale"
HERE="$(cd "$(dirname "$0")" && pwd)"

case "$(uname -m)" in
  x86_64|amd64) ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "unsupported arch: $(uname -m)" >&2; exit 1 ;;
esac

PKG="tailscale_${TAILSCALE_VERSION}_${ARCH}"
URL="https://pkgs.tailscale.com/stable/${PKG}.tgz"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "downloading $URL"
curl -fsSL "$URL" -o "$TMP/ts.tgz"
if curl -fsSL "$URL.sha256" -o "$TMP/ts.sha256" 2>/dev/null; then
  echo "$(tr -d '[:space:]' <"$TMP/ts.sha256")  $TMP/ts.tgz" | sha256sum -c - >/dev/null
  echo "sha256 verified"
else
  echo "warning: no .sha256 published; checksum not verified" >&2
fi
tar -xzf "$TMP/ts.tgz" -C "$TMP"

mkdir -p "$BIN_DIR" "$HOME/bin" "$STATE_DIR"
chmod 700 "$STATE_DIR"
install -m 0755 "$TMP/$PKG/tailscale" "$TMP/$PKG/tailscaled" "$BIN_DIR/"
install -m 0755 "$HERE/bin/start-tailscale" "$HERE/bin/tailscale-keepalive" "$HERE/bin/npm-sh" "$HOME/bin/"

if [ "$AUTOSTART" = 1 ]; then
  if grep -qsE '^script-shell *= *'"$HOME/bin/npm-sh"'$' "$HOME/.npmrc"; then
    echo "autostart already set in ~/.npmrc"
  elif grep -qsE '^script-shell *=' "$HOME/.npmrc"; then
    echo "warning: ~/.npmrc already sets another script-shell; autostart not changed" >&2
  else
    echo "script-shell=$HOME/bin/npm-sh" >>"$HOME/.npmrc"
    echo "autostart added to ~/.npmrc"
  fi
fi

"$BIN_DIR/tailscale" version | head -1
cat <<EOF

Installed. Next steps:
  1. ~/bin/start-tailscale
  2. sudo $BIN_DIR/tailscale --socket=/var/run/tailscale/tailscaled.sock up --accept-dns=false
     → open the printed login URL and approve this machine
To keep it running, and after an OS-disk update: ~/bin/tailscale-keepalive
EOF
