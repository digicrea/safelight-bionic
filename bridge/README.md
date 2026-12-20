# SafeLight Bionic — Python Bridge

The Python Bridge connects LM Studio Bionic (through an MCP stdio server)
to the SafeLight extension's local HTTP listener.

## Runtime

- Python 3.14.4 (development test environment)
- MCP Python SDK 2.4.0 (pinned in `requirements.txt`)
- SafeLight extension installed and its Bridge Listener running

## Components

- `bridge-v0.1.py`: local HTTP command queue on `127.0.0.1:8766`
- `mcp-bridge-v0.1.py`: MCP stdio server launched by Bionic
- `requirements.txt`: pinned Python dependencies

Keep extension and Bridge releases in sync. The Bridge accepts only the
commands implemented by the matching SafeLight extension version.

## First installation

1. Download `safelight-bionic-bridge.zip` from the matching GitHub Release.
2. Extract the archive.
3. Open a terminal in the extracted `bridge-package` folder.
4. Run:

   ```bash
   bash install.sh
   ```

The installer creates a separate installation at:

```
${XDG_DATA_HOME:-~/.local/share}/safelight-bionic/bridge/
```

The installer checks that its selected port is free. The default is
`127.0.0.1:8766`. For an isolated test installation, select another local port:

```bash
SAFELIGHT_BIONIC_BRIDGE_PORT=8767 bash install.sh
```

If Bionic is tested against that installation, add the same environment
variable to its MCP server configuration. The Bridge always binds to loopback.

It creates a virtual environment, installs the pinned dependencies and
registers a systemd user service. The HTTP Bridge starts automatically
when you sign in. Its output is available through:

```bash
systemctl --user status safelight-bionic-bridge.service
journalctl --user -u safelight-bionic-bridge.service
```

The installer does not change the development checkout or Bionic's MCP
configuration. It prints the Python interpreter and MCP server paths.
Change Bionic's MCP configuration to those paths once:

- Python: `.../bridge/.venv/bin/python`
- MCP server: `.../bridge/current/mcp-bridge-v0.1.py`

The SafeLight extension still needs its **Start Bridge Listener** control
enabled in SafeLight after the application starts.

## Updating

1. Stop the Bionic MCP server in LM Studio Bionic.
2. Download and extract the newer Bridge ZIP from the matching GitHub Release.
3. Open a terminal in its `bridge-package` folder.
4. Run:

   ```bash
   bash update.sh
   ```

The updater validates the package and Python syntax before switching the
active version. It stops and restarts the HTTP service and keeps the stable
MCP paths unchanged. Previous version directories are retained for rollback.

## Development

Create a virtual environment and install the pinned dependencies:

```bash
python3 -m venv .venv
.venv/bin/python -m pip install --upgrade pip
.venv/bin/python -m pip install -r requirements.txt
```

Run the HTTP Bridge:

```bash
.venv/bin/python bridge-v0.1.py
```

Configure Bionic to launch `mcp-bridge-v0.1.py` using the Python interpreter
from the same virtual environment. The MCP server uses stdio; do not redirect
its standard output to a log file.

## Status

The installer and updater must be tested on a separate packaged installation
before they replace the current working development setup.
