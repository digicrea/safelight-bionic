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

The bridge accepts only the commands implemented in the matching SafeLight
extension version. Keep extension and bridge releases in sync.

## Install

1. Download `safelight-bionic-bridge.zip` from the matching GitHub Release.
2. Extract the archive.
3. Open a terminal in the extracted `bridge-package` directory.
4. Run:

   ```bash
   bash install.sh
   ```

The installer creates a separate installation at:

```
~/.local/share/safelight-bionic/bridge/
```

It creates a virtual environment and installs the pinned dependencies.
It does not modify the development checkout or the currently running Bridge.
The installer prints the Python interpreter and MCP server paths to use
when configuring Bionic. That MCP configuration needs to be changed only
once when moving from the development setup to the packaged installation.

## Update

1. Stop the Bionic MCP server and the HTTP Bridge.
2. Download and extract the newer `safelight-bionic-bridge.zip`.
3. Open a terminal in the extracted `bridge-package` directory.
4. Run:

   ```bash
   bash update.sh
   ```

The updater checks the package, asks for confirmation, updates dependencies,
validates Python syntax and preserves the stable installation paths.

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

The installer and updater are packaging scaffolding for the next tested
release. They must be tested on a separate installation before replacing
the current working development setup.
