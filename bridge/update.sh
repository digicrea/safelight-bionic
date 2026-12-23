#!/usr/bin/env bash
set -euo pipefail

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
RELEASES_DIR="$INSTALL_DIR/releases"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SERVICE_NAME="safelight-bionic-bridge.service"
VERSION="$(cat "$SCRIPT_DIR/VERSION")"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]]; then
  echo "Invalid Bridge version: $VERSION" >&2
  exit 1
fi

for file in bridge-v0.1.py mcp-bridge-v0.1.py requirements.txt README.md; do
  [[ -f "$SCRIPT_DIR/$file" ]] || {
    echo "Update package is incomplete: missing $file" >&2
    exit 1
  }
done

command -v systemctl >/dev/null 2>&1 || {
  echo "systemctl is required." >&2
  exit 1
}

if [[ ! -L "$INSTALL_DIR/current" ]]; then
  echo "No packaged Bridge installation found. Run install.sh first." >&2
  exit 1
fi

CURRENT_TARGET="$(readlink "$INSTALL_DIR/current")"

if [[ "$CURRENT_TARGET" != releases/* ]] ||
   [[ ! -f "$INSTALL_DIR/current/VERSION" ]]; then
  echo "The current Bridge release has an unexpected layout." >&2
  exit 1
fi

CURRENT_VERSION="$(cat "$INSTALL_DIR/current/VERSION")"

if [[ ! -L "$INSTALL_DIR/.venv" ]] ||
   [[ "$(readlink "$INSTALL_DIR/.venv")" != "current/.venv" ]] ||
   [[ ! -x "$INSTALL_DIR/.venv/bin/python" ]]; then
  echo "This installation does not use versioned Python environments." >&2
  echo "Install the versioned Bridge package before using this updater." >&2
  exit 1
fi

if [[ ! -r "$INSTALL_DIR/bridge-port" ]]; then
  echo "Bridge port configuration is missing." >&2
  exit 1
fi

BRIDGE_PORT="$(cat "$INSTALL_DIR/bridge-port")"

if [[ ! "$BRIDGE_PORT" =~ ^[0-9]+$ ]] ||
   (( BRIDGE_PORT < 1 || BRIDGE_PORT > 65535 )); then
  echo "Invalid configured Bridge port: $BRIDGE_PORT" >&2
  exit 1
fi

if [[ "$CURRENT_VERSION" == "$VERSION" ]]; then
  echo "Bridge is already at version $VERSION."
  exit 0
fi

TARGET_DIR="$RELEASES_DIR/$VERSION"

if [[ -e "$TARGET_DIR" ]]; then
  echo "Target version directory already exists: $TARGET_DIR" >&2
  exit 1
fi

echo "SafeLight Bionic Bridge update: $CURRENT_VERSION -> $VERSION"
read -r -p "Prepare this version and restart the Bridge? [y/N] " answer

case "$answer" in
  y|Y|yes|YES) ;;
  *) echo "Update cancelled."; exit 0 ;;
esac

bridge_health_check() {
  local python_bin="$1"
  local expected_version="$2"

  "$python_bin" - "$BRIDGE_PORT" "$expected_version" <<'HEALTHCHECK'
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

TARGET_CREATED=0
SERVICE_TOUCHED=0
CURRENT_SWITCHED=0
CURRENT_RESTORED=0
UPDATE_COMMITTED=0

rollback() {
  local exit_code=$?
  trap - EXIT

  if [[ "$UPDATE_COMMITTED" -eq 1 ]]; then
    return 0
  fi

  set +e

  echo "Update did not complete successfully. Starting rollback." >&2

  if [[ "$CURRENT_SWITCHED" -eq 1 ]]; then
    echo "Restoring Bridge $CURRENT_VERSION." >&2

    systemctl --user stop "$SERVICE_NAME" >/dev/null 2>&1

    rm -f "$INSTALL_DIR/current.rollback"

    if ln -s "$CURRENT_TARGET" "$INSTALL_DIR/current.rollback" &&
       mv -Tf "$INSTALL_DIR/current.rollback" "$INSTALL_DIR/current"; then
      CURRENT_RESTORED=1
    else
      echo "ERROR: Could not restore the previous release symlink." >&2
    fi
  fi

  if [[ "$SERVICE_TOUCHED" -eq 1 ]]; then
    if [[ "$CURRENT_SWITCHED" -eq 0 || "$CURRENT_RESTORED" -eq 1 ]]; then
      echo "Restarting the previous Bridge service." >&2
      systemctl --user start "$SERVICE_NAME"

      ROLLBACK_HEALTHY=0
      for attempt in {1..20}; do
        if systemctl --user is-active --quiet "$SERVICE_NAME" &&
           bridge_health_check "$INSTALL_DIR/.venv/bin/python" "$CURRENT_VERSION"; then
          ROLLBACK_HEALTHY=1
          break
        fi
        sleep 1
      done

      if [[ "$ROLLBACK_HEALTHY" -eq 1 ]]; then
        echo "Rollback successful. Bridge $CURRENT_VERSION is online." >&2
      else
        echo "WARNING: Previous Bridge version did not pass its health check." >&2
      fi
    else
      echo "WARNING: Previous release could not be restored; service left stopped." >&2
    fi
  fi

  if [[ "$TARGET_CREATED" -eq 1 ]]; then
    ACTIVE_TARGET="$(readlink "$INSTALL_DIR/current" 2>/dev/null || true)"

    if [[ "$ACTIVE_TARGET" != "releases/$VERSION" ]]; then
      rm -rf "$TARGET_DIR"
    else
      echo "The new release directory was retained because it is still active." >&2
    fi
  fi

  exit "$exit_code"
}

trap rollback EXIT

mkdir -p "$RELEASES_DIR"
TARGET_CREATED=1
mkdir -p "$TARGET_DIR"

install -m 0644 "$SCRIPT_DIR/bridge-v0.1.py" "$TARGET_DIR/bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/mcp-bridge-v0.1.py" "$TARGET_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/requirements.txt" "$TARGET_DIR/requirements.txt"
install -m 0644 "$SCRIPT_DIR/VERSION" "$TARGET_DIR/VERSION"
install -m 0644 "$SCRIPT_DIR/README.md" "$TARGET_DIR/README.md"

# Create the environment at its final location: Python venvs are not relocatable.
python3 -m venv "$TARGET_DIR/.venv"

"$TARGET_DIR/.venv/bin/python" -m pip install --disable-pip-version-check \
  -r "$TARGET_DIR/requirements.txt"

"$TARGET_DIR/.venv/bin/python" -m py_compile \
  "$TARGET_DIR/bridge-v0.1.py" \
  "$TARGET_DIR/mcp-bridge-v0.1.py"

"$TARGET_DIR/.venv/bin/python" -c 'import mcp'

echo "New release prepared. The existing Bridge environment is still untouched."

# From this point, any failure triggers restoration of the previous service.
SERVICE_TOUCHED=1
systemctl --user stop "$SERVICE_NAME"

CURRENT_SWITCHED=1
rm -f "$INSTALL_DIR/current.new"
ln -s "releases/$VERSION" "$INSTALL_DIR/current.new"
mv -Tf "$INSTALL_DIR/current.new" "$INSTALL_DIR/current"

systemctl --user start "$SERVICE_NAME"

HEALTHY=0
for attempt in {1..20}; do
  if systemctl --user is-active --quiet "$SERVICE_NAME" &&
     bridge_health_check "$INSTALL_DIR/.venv/bin/python" "$VERSION"; then
    HEALTHY=1
    break
  fi
  sleep 1
done

if [[ "$HEALTHY" -ne 1 ]]; then
  echo "New Bridge version failed its HTTP health check." >&2
  exit 1
fi

UPDATE_COMMITTED=1
trap - EXIT

echo "Bridge successfully updated to $VERSION."
echo "Previous release retained at: $INSTALL_DIR/$CURRENT_TARGET"
echo "MCP Python: $INSTALL_DIR/.venv/bin/python"
echo "MCP server: $INSTALL_DIR/current/mcp-bridge-v0.1.py"

systemctl --user --no-pager --full status "$SERVICE_NAME" || true
