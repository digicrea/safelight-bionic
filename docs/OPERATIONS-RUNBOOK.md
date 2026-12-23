# SafeLight Bionic — Development Operations Runbook

**Audience:** project developer
**Purpose:** operate the original isolated SafeLight Bionic development setup on the ThinkPad P16s Gen 4.

> This is the development runbook for the original ThinkPad test environment. It is not the packaged installation guide for testers. For a fresh installation, follow [INSTALLATION.md](INSTALLATION.md).

## 1. Development environment

The development setup keeps the test AppImage's configuration and cache separate from the normal SafeLight installation.

**Development AppImage:**

```text
/data/Applications/SafeLight Bionic/SafeLight-Bionic.appimage
```

**Isolated profile:**

```text
/data/Applications/SafeLight Bionic/Profile/
```

Start the isolated SafeLight test application with:

```bash
XDG_CONFIG_HOME="/data/Applications/SafeLight Bionic/Profile/config" \
XDG_CACHE_HOME="/data/Applications/SafeLight Bionic/Profile/cache" \
"/data/Applications/SafeLight Bionic/SafeLight-Bionic.appimage"
```

Do not substitute an undocumented `--profile` or `--user-data-dir` option. The two XDG variables are the recorded way to isolate this test instance.

## 2. Development Bridge

The original development Bridge uses:

- Host: `127.0.0.1`
- Port: `8766`
- Script: `Development/bridge/bridge-v0.1.py`
- Python: `Development/bridge/.venv/bin/python`

Open the development Bridge directory:

```bash
cd "/data/Applications/SafeLight Bionic/Development/bridge"
```

Check whether the Bridge is already running:

```bash
curl -fsS http://127.0.0.1:8766/status
```

If it responds, do not start a second instance. If it is not running, start the development process:

```bash
nohup .venv/bin/python bridge-v0.1.py > bridge-v0.1.log 2>&1 &
echo $! > bridge-v0.1.pid
```

The packaged installation uses a separate path and a systemd user service. Do not mix the packaged service and this manually started development process on the same port.

## 3. Load the development extension

In the isolated SafeLight test application:

1. Open **Developer Tools → Extensions → Dev**.
2. Load the development directory:
   `/data/Applications/SafeLight Bionic/Development/extension/safelight-bionic/`
3. Reload the extension after changing its code.
4. Open the **Develop** module.
5. Confirm the **Bionic** panel is visible.
6. Click **Check Bridge** and confirm the Bridge reports online.
7. Click **Start Bridge Listener** and confirm the listener reports **Listening**.

The extension polls the HTTP Bridge on port 8766.

## 4. LM Studio Bionic MCP configuration

The original development MCP entry uses:

**Command**

```text
/data/Applications/SafeLight Bionic/Development/bridge/.venv/bin/python
```

**Arguments**

```text
/data/Applications/SafeLight Bionic/Development/bridge/mcp-bridge-v0.1.py
```

**Working directory**

```text
/data/Applications/SafeLight Bionic/Development/bridge
```

MCP uses stdio. Do not redirect its standard output to a log file.

## 5. Recommended test sequence

1. Check the HTTP endpoint on port 8766.
2. Start the isolated SafeLight development AppImage.
3. Load the development extension if it is not already loaded.
4. In the Develop module, click **Check Bridge**.
5. Click **Start Bridge Listener**.
6. Start Bionic or reconnect the MCP server.
7. Run `bridge_status`.
8. Run `safelight_ping`.
9. Select one photograph, request an Auto Tone preview, review the proposed values, then apply using the returned plan ID.

## 6. Ports

| Port | Function | Notes |
|---|---|---|
| 8765 | Earlier HTTP test server / legacy Connect-Test path | Not used by the current MCP command flow. |
| 8766 | Active HTTP Bridge and SafeLight command listener | Current end-to-end development port. |
| 8767 | Isolated Bridge package test | Not a complete SafeLight end-to-end test because the current extension uses port 8766. |

Check listening sockets with:

```bash
ss -ltnp | grep -E ':8765|:8766|:8767'
```

## 7. Stop and troubleshoot

Stop further commands in Bionic, stop the MCP server or close Bionic, stop the SafeLight Bridge Listener and close the isolated SafeLight test application.

The manually started development HTTP Bridge can remain running. To identify its process before stopping it:

```bash
cd "/data/Applications/SafeLight Bionic/Development/bridge"
cat bridge-v0.1.pid
ps -p "$(cat bridge-v0.1.pid)" -o pid=,args=
```

Only stop the process if the displayed command is the development `bridge-v0.1.py`. Do not use a stale PID without checking it.

If Bionic cannot reach the Bridge, check the `/status` endpoint first, then confirm that the isolated SafeLight application is open and that **Start Bridge Listener** is active. If Bionic cannot see the MCP tools, check the configured Python interpreter, MCP script and working directory. Keep the existing development virtual environment intact while troubleshooting.
