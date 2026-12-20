#!/usr/bin/env bash
set -euo pipefail

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
RELEASES_DIR="$INSTALL_DIR/releases"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[[ -f "$SCRIPT_DIR/VERSION" ]] || {
  echo "Bridge package is incomplete: missing VERSION" >&2
  exit 1
}
VERSION="$(cat "$SCRIPT_DIR/VERSION")"
SERVICE_NAME="safelight-bionic-bridge.service"
BRIDGE_PORT="${SAFELIGHT_BIONIC_BRIDGE_PORT:-8766}"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
UNIT_FILE="$UNIT_DIR/$SERVICE_NAME"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]]; then
  echo "Invalid Bridge version: $VERSION" >&2
  exit 1
fi

for file in bridge-v0.1.py mcp-bridge-v0.1.py requirements.txt; do
  [[ -f "$SCRIPT_DIR/$file" ]] || {
    echo "Bridge package is incomplete: missing $file" >&2
    exit 1
  }
done

command -v systemctl >/dev/null 2>&1 || {
  echo "systemctl is required for the automatic Bridge service." >&2
  exit 1
}

mkdir -p "$RELEASES_DIR" "$UNIT_DIR"

# Keep the server on loopback; a separate port may be used for testing.
if [[ ! "$BRIDGE_PORT" =~ ^[0-9]+$ ]] || (( BRIDGE_PORT < 1 || BRIDGE_PORT > 65535 )); then
  echo "Invalid Bridge port: $BRIDGE_PORT" >&2
  exit 1
fi

python3 -c 'import socket,sys; p=int(sys.argv[1]); s=socket.socket(); s.settimeout(0.25); rc=s.connect_ex(("127.0.0.1",p)); s.close(); sys.exit(1 if rc == 0 else 0)' "$BRIDGE_PORT" || {
  echo "Port 127.0.0.1:$BRIDGE_PORT is already in use." >&2
  echo "Stop the Bridge using this port before running this installer." >&2
  exit 1
}

if [[ ! -x "$INSTALL_DIR/.venv/bin/python" ]]; then
  python3 -m venv "$INSTALL_DIR/.venv"
fi

"$INSTALL_DIR/.venv/bin/python" -m pip install --disable-pip-version-check \
  -r "$SCRIPT_DIR/requirements.txt"

STAGE_DIR="$(mktemp -d "$RELEASES_DIR/.stage.XXXXXX")"
cleanup() { rm -rf "$STAGE_DIR"; }
trap cleanup EXIT

install -m 0644 "$SCRIPT_DIR/bridge-v0.1.py" "$STAGE_DIR/bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/mcp-bridge-v0.1.py" "$STAGE_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/requirements.txt" "$STAGE_DIR/requirements.txt"
install -m 0644 "$SCRIPT_DIR/VERSION" "$STAGE_DIR/VERSION"
install -m 0644 "$SCRIPT_DIR/README.md" "$STAGE_DIR/README.md"

"$INSTALL_DIR/.venv/bin/python" -m py_compile \
  "$STAGE_DIR/bridge-v0.1.py" "$STAGE_DIR/mcp-bridge-v0.1.py"

TARGET_DIR="$RELEASES_DIR/$VERSION"
if [[ -e "$TARGET_DIR" ]]; then
  echo "Bridge version $VERSION is already installed. Use update.sh for updates." >&2
  exit 1
fi
mv "$STAGE_DIR" "$TARGET_DIR"
trap - EXIT

ln -s "releases/$VERSION" "$INSTALL_DIR/current.new"
mv -Tf "$INSTALL_DIR/current.new" "$INSTALL_DIR/current"

cat > "$UNIT_FILE" <<EOF
[Unit]
Description=SafeLight Bionic local HTTP Bridge
After=network.target

[Service]
Type=simple
ExecStart=$INSTALL_DIR/.venv/bin/python $INSTALL_DIR/current/bridge-v0.1.py
Restart=on-failure
RestartSec=3
Environment=PYTHONUNBUFFERED=1
Environment=SAFELIGHT_BIONIC_BRIDGE_PORT=$BRIDGE_PORT
NoNewPrivileges=true

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable --now "$SERVICE_NAME"

echo "SafeLight Bionic Bridge $VERSION installed."
echo "HTTP service: $SERVICE_NAME"
echo "MCP Python: $INSTALL_DIR/.venv/bin/python"
echo "MCP server: $INSTALL_DIR/current/mcp-bridge-v0.1.py"
echo
echo "Update Bionic's MCP server paths once to the two paths above."
echo "The HTTP Bridge now starts automatically when you sign in."
