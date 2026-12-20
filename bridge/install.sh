#!/usr/bin/env bash
set -euo pipefail

# Initial installer for the SafeLight Bionic Python Bridge.
# Installs into a stable per-user directory. It does not alter the
# development checkout or the SafeLight extension.

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ ! -f "$SCRIPT_DIR/bridge-v0.1.py" || ! -f "$SCRIPT_DIR/mcp-bridge-v0.1.py" ]]; then
  echo "Bridge source files are missing from this package." >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
install -m 0644 "$SCRIPT_DIR/bridge-v0.1.py" "$INSTALL_DIR/bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/mcp-bridge-v0.1.py" "$INSTALL_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/requirements.txt" "$INSTALL_DIR/requirements.txt"
install -m 0644 "$SCRIPT_DIR/VERSION" "$INSTALL_DIR/VERSION"

if [[ ! -x "$INSTALL_DIR/.venv/bin/python" ]]; then
  python3 -m venv "$INSTALL_DIR/.venv"
fi

"$INSTALL_DIR/.venv/bin/python" -m pip install --disable-pip-version-check -r "$INSTALL_DIR/requirements.txt"

echo "SafeLight Bionic Bridge installed."
echo "Install directory: $INSTALL_DIR"
echo "MCP Python: $INSTALL_DIR/.venv/bin/python"
echo "MCP server: $INSTALL_DIR/mcp-bridge-v0.1.py"
echo
echo "Update your Bionic MCP server command to use these two paths."
echo "The existing development installation has not been changed."
