# SafeLight Bionic — Python Bridge

The Python Bridge connects LM Studio Bionic, through an MCP stdio server, to the SafeLight extension's local HTTP command listener. Version 0.2.0 adds direct editing of SafeLight's **BASIC** panel while retaining the existing Auto Tone workflow.

## Components

- `bridge-v0.1.py` — local HTTP command queue on `127.0.0.1:8766`.
- `mcp-bridge-v0.1.py` — MCP stdio server launched by LM Studio Bionic.
- `requirements.txt` — pinned Python dependencies (`mcp==2.4.0`).
- `install.sh` — first-time packaged installation.
- `update.sh` — versioned update with health check and rollback.

The script filenames retain their original v0.1 names for path compatibility. The packaged Bridge and MCP server report component version 0.2.0. Keep the Bridge and SafeLight extension from the same release; they accept the commands implemented by the matching release.

## MCP tools

The MCP server exposes seven tools:

- `bridge_status`
- `bridge_submit_ping`
- `bridge_get_result`
- `safelight_ping`
- `safelight_preview_auto_tone`
- `safelight_apply_auto_tone`
- `safelight_basic_set_adjustments`

## Manual BASIC-panel command

The MCP tool `safelight_basic_set_adjustments` sends `safelight.basic.set_adjustments` to the SafeLight extension. It controls only the eleven BASIC-panel settings: Exposure, Contrast, Highlights, Shadows, Whites, Blacks, Texture, Clarity, Dehaze, Vibrance and Saturation.

It applies to the single photo currently open in Develop. Only explicitly supplied values are changed; other panels and unspecified settings are left alone. Signed values are target values (`Contrast +1.5` sets Contrast to 1.5). Relative changes require an explicit instruction, mapped to `operation="adjust"`. Decimal values are preserved. All values are checked before writing, and one request creates one undoable SafeLight history step.

## Packaged installation

1. Download `safelight-bionic-bridge.zip` from the matching GitHub Release.
2. Extract the archive and open a terminal in `bridge-package`.
3. Run:

   ```bash
   bash install.sh
   ```

Run the installer as the normal desktop user. Do not use `sudo`.

The installer uses:

```text
${XDG_DATA_HOME:-~/.local/share}/safelight-bionic/bridge/
```

Each Bridge release has its own Python environment under `releases/<version>/.venv`. The stable `.venv` path points to `current/.venv`, keeping the Bionic MCP interpreter path unchanged between releases.

The installer creates and enables the systemd user service `safelight-bionic-bridge.service`, starts the HTTP Bridge and verifies both the service state and the `/status` response, including the expected version. The default listening address is `127.0.0.1:8766`.

After installation, configure Bionic with:

- Python: `.../bridge/.venv/bin/python`
- MCP server: `.../bridge/current/mcp-bridge-v0.1.py`
- Working directory: `.../bridge`

The SafeLight extension is installed separately. Start SafeLight, open the Develop module and enable **Start Bridge Listener** in the Bionic panel.

## Updating

The updater prepares a new version-specific Python environment, validates the code and dependencies, stops the current service, switches the active release, restarts the service and verifies its HTTP status and version. If the new release fails its health check, the updater attempts to restore and verify the previous release.

The updater passed isolated tests for a successful update and a failed update with rollback. A routine update on an existing regular user installation has not yet been validated. Treat the updater as experimental and retain a backup before using it.

## Service diagnostics

```bash
systemctl --user status safelight-bionic-bridge.service
journalctl --user -u safelight-bionic-bridge.service -n 50 --no-pager
curl -fsS http://127.0.0.1:8766/status
```

The service starts when the user session starts. The SafeLight extension listener must still be started from the Bionic panel after SafeLight is opened.

## Development

Create a virtual environment and install the pinned dependency:

```bash
python3 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt
```

Run the HTTP Bridge from the development directory:

```bash
.venv/bin/python bridge-v0.1.py
```

Configure Bionic to launch `mcp-bridge-v0.1.py` using the Python interpreter from the same virtual environment. The MCP server uses stdio; do not redirect its standard output to a log file.
