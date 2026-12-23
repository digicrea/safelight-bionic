# SafeLight Bionic — Python Bridge

The Python Bridge connects LM Studio Bionic, through an MCP stdio server, to the SafeLight extension's local HTTP command listener.

## Components

- `bridge-v0.1.py` — local HTTP command queue on `127.0.0.1:8766`.
- `mcp-bridge-v0.1.py` — MCP stdio server launched by LM Studio Bionic.
- `requirements.txt` — pinned Python dependencies (`mcp==2.4.0`).
- `install.sh` — first-time packaged installation.
- `update.sh` — versioned update with health check and rollback.

Keep the Bridge and SafeLight extension from the same release. The Bridge accepts only the commands implemented by the matching extension.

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

The updater is intended to prepare a new version-specific Python environment, validate the code and dependencies, stop the current service, switch the active release, restart the service and verify its HTTP status and version. If the new release fails its health check, the updater attempts to restore and verify the previous release.

The updater was tested in an isolated package environment for:

- a successful update from 0.1.0 to 0.1.1;
- rollback after a deliberately failed 0.1.2 update.

These tests used real Bridge processes and HTTP health checks with a systemctl simulator. The updater has not yet been validated as a routine update procedure on the regular Dell installation. Treat it as experimental in this alpha.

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

Run the HTTP Bridge:

```bash
.venv/bin/python bridge-v0.1.py
```

Configure Bionic to launch `mcp-bridge-v0.1.py` using the Python interpreter from the same virtual environment. The MCP server uses stdio; do not redirect its standard output to a log file.
