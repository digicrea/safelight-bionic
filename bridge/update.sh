#!/usr/bin/env bash
set -euo pipefail

# Safe updater for an already installed Bridge package.
# The active development checkout is never modified by this script.

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

for file in bridge-v0.1.py mcp-bridge-v0.1.py requirements.txt VERSION; do
  if [[ ! -f "$SCRIPT_DIR/$file" ]]; then
    echo "Update package is incomplete: missing $file" >&2
    exit 1
  fi
done

if [[ ! -d "$INSTALL_DIR/.venv" ]]; then
  echo "No installed Bridge environment found. Run install.sh first." >&2
  exit 1
fi

CURRENT_VERSION="$(cat "$INSTALL_DIR/VERSION" 2>/dev/null || echo unknown)"
NEW_VERSION="$(cat "$SCRIPT_DIR/VERSION")"

if [[ "$CURRENT_VERSION" == "$NEW_VERSION" ]]; then
  echo "Bridge is already at version $NEW_VERSION."
  exit 0
fi

echo "Updating SafeLight Bionic Bridge: $CURRENT_VERSION -> $NEW_VERSION"
echo "Stop the Bionic MCP server and the HTTP Bridge before updating."
read -r -p "Continue? [y/N] " answer
case "$answer" in
  y|Y|yes|YES) ;;
  *) echo "Update cancelled."; exit 0 ;;
esac

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cp "$SCRIPT_DIR/bridge-v0.1.py" "$SCRIPT_DIR/mcp-bridge-v0.1.py" \
   "$SCRIPT_DIR/requirements.txt" "$SCRIPT_DIR/VERSION" "$TMP_DIR/"

"$INSTALL_DIR/.venv/bin/python" -m pip install --disable-pip-version-check \
  -r "$TMP_DIR/requirements.txt"

install -m 0644 "$TMP_DIR/bridge-v0.1.py" "$INSTALL_DIR/bridge-v0.1.py"
install -m 0644 "$TMP_DIR/mcp-bridge-v0.1.py" "$INSTALL_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$TMP_DIR/requirements.txt" "$INSTALL_DIR/requirements.txt"
install -m 0644 "$TMP_DIR/VERSION" "$INSTALL_DIR/VERSION"

"$INSTALL_DIR/.venv/bin/python" -m py_compile \
  "$INSTALL_DIR/bridge-v0.1.py" "$INSTALL_DIR/mcp-bridge-v0.1.py"

echo "Bridge updated to $NEW_VERSION."
