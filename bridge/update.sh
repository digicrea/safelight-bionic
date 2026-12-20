#!/usr/bin/env bash
set -euo pipefail

APP_NAME="safelight-bionic"
INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/${APP_NAME}/bridge"
RELEASES_DIR="$INSTALL_DIR/releases"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
VERSION="$(cat "$SCRIPT_DIR/VERSION")"
SERVICE_NAME="safelight-bionic-bridge.service"

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][A-Za-z0-9.-]+)?$ ]]; then
  echo "Invalid Bridge version: $VERSION" >&2
  exit 1
fi

for file in bridge-v0.1.py mcp-bridge-v0.1.py requirements.txt; do
  [[ -f "$SCRIPT_DIR/$file" ]] || {
    echo "Update package is incomplete: missing $file" >&2
    exit 1
  }
done

[[ -x "$INSTALL_DIR/.venv/bin/python" && -L "$INSTALL_DIR/current" ]] || {
  echo "No packaged Bridge installation found. Run install.sh first." >&2
  exit 1
}

CURRENT_TARGET="$(readlink "$INSTALL_DIR/current")"
CURRENT_VERSION="$(cat "$INSTALL_DIR/current/VERSION")"
if [[ "$CURRENT_VERSION" == "$VERSION" ]]; then
  echo "Bridge is already at version $VERSION."
  exit 0
fi

echo "SafeLight Bionic Bridge update: $CURRENT_VERSION -> $VERSION"
read -r -p "Stop the Bridge, install this version and restart it? [y/N] " answer
case "$answer" in
  y|Y|yes|YES) ;;
  *) echo "Update cancelled."; exit 0 ;;
esac

mkdir -p "$RELEASES_DIR"
STAGE_DIR="$(mktemp -d "$RELEASES_DIR/.stage.XXXXXX")"
STOPPED=0
SWITCHED=0

rollback() {
  local exit_code=$?
  rm -rf "$STAGE_DIR"

  if [[ "$SWITCHED" -eq 1 ]]; then
    echo "Update failed. Restoring Bridge $CURRENT_VERSION." >&2
    ln -s "$CURRENT_TARGET" "$INSTALL_DIR/rollback.new"
    mv -Tf "$INSTALL_DIR/rollback.new" "$INSTALL_DIR/current"
  fi

  if [[ "$STOPPED" -eq 1 ]]; then
    systemctl --user start "$SERVICE_NAME" || true
  fi

  return "$exit_code"
}
trap rollback EXIT

install -m 0644 "$SCRIPT_DIR/bridge-v0.1.py" "$STAGE_DIR/bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/mcp-bridge-v0.1.py" "$STAGE_DIR/mcp-bridge-v0.1.py"
install -m 0644 "$SCRIPT_DIR/requirements.txt" "$STAGE_DIR/requirements.txt"
install -m 0644 "$SCRIPT_DIR/VERSION" "$STAGE_DIR/VERSION"
install -m 0644 "$SCRIPT_DIR/README.md" "$STAGE_DIR/README.md"

"$INSTALL_DIR/.venv/bin/python" -m pip install --disable-pip-version-check \
  -r "$STAGE_DIR/requirements.txt"
"$INSTALL_DIR/.venv/bin/python" -m py_compile \
  "$STAGE_DIR/bridge-v0.1.py" "$STAGE_DIR/mcp-bridge-v0.1.py"

TARGET_DIR="$RELEASES_DIR/$VERSION"
if [[ -e "$TARGET_DIR" ]]; then
  echo "Target version directory already exists: $TARGET_DIR" >&2
  exit 1
fi

systemctl --user stop "$SERVICE_NAME"
STOPPED=1

mv "$STAGE_DIR" "$TARGET_DIR"
ln -s "releases/$VERSION" "$INSTALL_DIR/current.new"
mv -Tf "$INSTALL_DIR/current.new" "$INSTALL_DIR/current"
SWITCHED=1

systemctl --user start "$SERVICE_NAME"
if ! systemctl --user is-active --quiet "$SERVICE_NAME"; then
  echo "New Bridge service did not become active." >&2
  exit 1
fi

STOPPED=0
SWITCHED=0
echo "Bridge updated to $VERSION."
systemctl --user --no-pager --full status "$SERVICE_NAME" || true
