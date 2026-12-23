#!/usr/bin/env bash
set -euo pipefail

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
RELEASES_DIR="$INSTALL_DIR/releases"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="safelight-bionic-bridge.service"
BRIDGE_PORT="${SAFELIGHT_BIONIC_BRIDGE_PORT:-8766}"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
UNIT_FILE="$UNIT_DIR/$SERVICE_NAME"

[[ -f "$SCRIPT_DIR/VERSION" ]] || {
  echo "Bridge package is incomplete: missing VERSION" >&2
  exit 1
}
VERSION="$(cat "$SCRIPT_DIR/VERSION")"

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
command -v python3 >/dev/null 2>&1 || {
  echo "python3 is required." >&2
  exit 1
}

if [[ ! "$BRIDGE_PORT" =~ ^[0-9]+$ ]] || (( BRIDGE_PORT < 1 || BRIDGE_PORT > 65535 )); then
  echo "Invalid Bridge port: $BRIDGE_PORT" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR" "$RELEASES_DIR" "$UNIT_DIR"

if [[ -e "$INSTALL_DIR/current" || -L "$INSTALL_DIR/current" ]]; then
  echo "A packaged Bridge installation already exists. Use update.sh." >&2
  exit 1
fi

if [[ -e "$INSTALL_DIR/.venv" || -L "$INSTALL_DIR/.venv" ]]; then
  echo "An unexpected .venv path already exists: $INSTALL_DIR/.venv" >&2
  exit 1
fi

if [[ -e "$UNIT_FILE" ]]; then
  echo "A Bridge service unit already exists: $UNIT_FILE" >&2
  exit 1
fi

python3 -c 'import socket,sys; p=int(sys.argv[1]); s=socket.socket(); s.settimeout(0.25); rc=s.connect_ex(("127.0.0.1",p)); s.close(); sys.exit(1 if rc == 0 else 0)' "$BRIDGE_PORT" || {
  echo "Port 127.0.0.1:$BRIDGE_PORT is already in use." >&2
  echo "Stop the service using this port before running this installer." >&2
  exit 1
}

TARGET_DIR="$RELEASES_DIR/$VERSION"
if [[ -e "$TARGET_DIR" ]]; then
  echo "Bridge version directory already exists: $TARGET_DIR" >&2
  exit 1
fi

INSTALL_COMPLETE=0
UNIT_CREATED=0
PORT_FILE_CREATED=0

cleanup() {
  local exit_code=$?

  if [[ "$INSTALL_COMPLETE" -ne 1 ]]; then
    if [[ "$UNIT_CREATED" -eq 1 ]]; then
      systemctl --user disable --now "$SERVICE_NAME" >/dev/null 2>&1 || true
      rm -f "$UNIT_FILE"
      systemctl --user daemon-reload >/dev/null 2>&1 || true
    fi

    if [[ -L "$INSTALL_DIR/current" ]] &&
       [[ "$(readlink "$INSTALL_DIR/current")" == "releases/$VERSION" ]]; then
      rm -f "$INSTALL_DIR/current"
    fi

    if [[ -L "$INSTALL_DIR/.venv" ]] &&
       [[ "$(readlink "$INSTALL_DIR/.venv")" == "current/.venv" ]]; then
      rm -f "$INSTALL_DIR/.venv"
    fi

    rm -f "$INSTALL_DIR/current.new" "$INSTALL_DIR/.venv.new"

    if [[ "$PORT_FILE_CREATED" -eq 1 ]]; then
      rm -f "$INSTALL_DIR/bridge-port"
    fi

    rm -rf "$TARGET_DIR"
  fi

  return "$exit_code"
}
trap cleanup EXIT

mkdir -p "$TARGET_DIR"

install -m 0644 "$SCRIPT_DIR/bridge-v0.1.py" "$TARGET_DIR/bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/mcp-bridge-v0.1.py" "$TARGET_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/requirements.txt" "$TARGET_DIR/requirements.txt"
install -m 0644 "$SCRIPT_DIR/VERSION" "$TARGET_DIR/VERSION"
install -m 0644 "$SCRIPT_DIR/README.md" "$TARGET_DIR/README.md"

python3 -m venv "$TARGET_DIR/.venv"

"$TARGET_DIR/.venv/bin/python" -m pip install --disable-pip-version-check \
  -r "$TARGET_DIR/requirements.txt"

"$TARGET_DIR/.venv/bin/python" -m py_compile \
  "$TARGET_DIR/bridge-v0.1.py" "$TARGET_DIR/mcp-bridge-v0.1.py"

"$TARGET_DIR/.venv/bin/python" -c 'import mcp'

printf '%s\n' "$BRIDGE_PORT" > "$INSTALL_DIR/bridge-port"
PORT_FILE_CREATED=1

ln -s "releases/$VERSION" "$INSTALL_DIR/current.new"
mv -Tf "$INSTALL_DIR/current.new" "$INSTALL_DIR/current"

ln -s "current/.venv" "$INSTALL_DIR/.venv.new"
mv -Tf "$INSTALL_DIR/.venv.new" "$INSTALL_DIR/.venv"

cat > "$UNIT_FILE" <<EOF
[Unit]
Description=SafeLight Bionic local HTTP Bridge
After=network.target

[Service]
Type=simple
ExecStart="$INSTALL_DIR/.venv/bin/python" "$INSTALL_DIR/current/bridge-v0.1.py"
Restart=on-failure
RestartSec=3
Environment=PYTHONUNBUFFERED=1
Environment=SAFELIGHT_BIONIC_BRIDGE_PORT=$BRIDGE_PORT
NoNewPrivileges=true

[Install]
WantedBy=default.target
EOF
UNIT_CREATED=1

systemctl --user daemon-reload
systemctl --user enable --now "$SERVICE_NAME"

bridge_health_check() {
  "$TARGET_DIR/.venv/bin/python" - "$BRIDGE_PORT" "$VERSION" <<'HEALTHCHECK'
import json
import sys
import urllib.request

port, expected_version = sys.argv[1:3]
url = f"http://127.0.0.1:{port}/status"

try:
    with urllib.request.urlopen(url, timeout=1) as response:
        if response.status != 200:
            raise SystemExit(1)
        data = json.load(response)

    if data.get("status") != "online":
        raise SystemExit(1)
    if data.get("version") != expected_version:
        raise SystemExit(1)
except Exception:
    raise SystemExit(1)
HEALTHCHECK
}

HEALTHY=0
for attempt in {1..20}; do
  if systemctl --user is-active --quiet "$SERVICE_NAME" &&
     bridge_health_check; then
    HEALTHY=1
    break
  fi
  sleep 1
done

if [[ "$HEALTHY" -ne 1 ]]; then
  echo "Bridge service did not pass its HTTP health check." >&2
  echo "The installer will remove this incomplete installation." >&2
  exit 1
fi

INSTALL_COMPLETE=1

echo "SafeLight Bionic Bridge $VERSION installed."
echo "HTTP service: $SERVICE_NAME"
echo "MCP Python: $INSTALL_DIR/.venv/bin/python"
echo "MCP server: $INSTALL_DIR/current/mcp-bridge-v0.1.py"
echo
echo "Update Bionic's MCP server paths once to the two paths above."
echo "The HTTP Bridge now starts automatically when you sign in."
