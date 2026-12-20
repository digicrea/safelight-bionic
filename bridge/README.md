# SafeLight Bionic — Python Bridge

The Python Bridge connects LM Studio Bionic (through an MCP stdio server)
to the SafeLight extension's local HTTP listener.

## Runtime

- Python 3.11 or newer
- MCP Python SDK 2.4.0 (pinned in `requirements.txt`)
- SafeLight extension installed and its Bridge Listener running

## Components

- `bridge-v0.1.py`: local HTTP command queue on `127.0.0.1:8766`
- `mcp-bridge-v0.1.py`: MCP stdio server launched by Bionic
- `requirements.txt`: pinned Python dependencies

The bridge accepts only the commands implemented in the matching SafeLight
extension version. Keep extension and bridge releases in sync.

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

## Installation and updates

A user-facing installer/updater will be supplied as a separate Bridge package.
It must preserve the stable installation path used by Bionic's MCP configuration,
stop/restart the HTTP Bridge safely, and verify the installed version before
replacing the active files. Do not copy development files over a running Bridge.
