# SafeLight Bionic — Development Operations Runbook

**Audience:** project developer  
**Purpose:** operate the original isolated SafeLight Bionic development setup on the ThinkPad P16s Gen 4.

> This is the development runbook for the original ThinkPad test environment. It is not the packaged end-user installation guide. For a fresh packaged installation, follow [INSTALLATION.md](INSTALLATION.md).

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
- HTTP script: `Development/bridge/bridge-v0.1.py`
- MCP script: `Development/bridge/mcp-bridge-v0.1.py`
- Python: `Development/bridge/.venv/bin/python`
- Component version for this branch: `0.2.0`

Open the development directory:

```bash
cd "/data/Applications/SafeLight Bionic/Development"
```

Check whether the Bridge is already running:

```bash
curl -fsS http://127.0.0.1:8766/status
```

If it responds, do not start a second instance. If the port is free and the Bridge is stopped, start the development process:

```bash
nohup bridge/.venv/bin/python bridge/bridge-v0.1.py > bridge/bridge-v0.1.log 2>&1 & echo $! > bridge/bridge-v0.1.pid
```

The status response should report version `0.2.0`.

The packaged installation uses a separate path and a systemd user service. Do not mix the packaged service and this manually started development process on the same port.

## 3. Load the development extension

In the isolated SafeLight test application:

1. Click the **Extensions** icon in the SafeLight interface.
2. Select **Dev** in the Extensions panel.
3. Confirm that the development extension is loaded from:
   `/data/Applications/SafeLight Bionic/Development/extension/safelight-bionic/`
4. Confirm the extension reports version **0.2.0** and status **LOADED**.
5. Close the Extensions panel and open the **Develop** module.
6. Confirm the **Bionic** panel is visible.
7. Click **Check Bridge** and confirm the Bridge is online.
8. Click **Start Bridge Listener** and confirm the listener reports **Listening**.

The extension polls the HTTP Bridge on port 8766. The Bridge process and the SafeLight extension listener are separate; both must be active.

## 4. LM Studio Bionic MCP configuration

The development MCP server must use the development virtual environment and script, not the packaged installation under `~/.local/share`.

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

The MCP server reports version 0.2.0 and exposes seven tools. Confirm that `safelight_basic_set_adjustments` is present after connecting. The MCP server uses stdio; do not redirect its standard output to a log file.

## 5. Recommended test sequence

1. Check the HTTP endpoint on port 8766 and confirm version 0.2.0.
2. Start the isolated SafeLight development AppImage.
3. In the Extensions panel, select **Dev** and confirm SafeLight Bionic 0.2.0 is loaded.
4. In Develop, click **Check Bridge**, then **Start Bridge Listener**.
5. Connect the development MCP server in LM Studio Bionic and confirm seven tools are available.
6. Run `bridge_status` and `safelight_ping`.
7. Apply Auto Tone to a test photo and confirm the existing preview/apply workflow still works.
8. With one photo open in Develop, test a combined BASIC request such as `Exposure +1, Contrast +1.5, Saturation +2`.
9. Confirm the requested values in SafeLight. Test successive changes to a value to confirm that repeated commands are applied.

## 6. Ports

| Port | Function | Notes |
|---|---|---|
| 8765 | Earlier HTTP test server / legacy Connect-Test path | Not used by the current MCP command flow. |
| 8766 | Active HTTP Bridge and SafeLight command listener | Current end-to-end port. |
| 8767 | Isolated Bridge package test | Not a complete SafeLight end-to-end test because the current extension uses port 8766. |

## 7. Stop and troubleshoot

Stop further commands in Bionic, stop the MCP server or close Bionic, stop the SafeLight Bridge Listener and close the isolated SafeLight test application.

The manually started development HTTP Bridge can remain running. To identify its process before stopping it:

```bash
cd "/data/Applications/SafeLight Bionic/Development"
cat bridge/bridge-v0.1.pid
ps -p "$(cat bridge/bridge-v0.1.pid)" -o pid=,args=
```

Only stop the process if the displayed command is the development `bridge-v0.1.py`. Do not use a stale PID without checking it.

If Bionic cannot reach the Bridge, check the `/status` endpoint first, then confirm that the isolated SafeLight application is open and **Start Bridge Listener** is active. If Bionic cannot see all seven MCP tools, check the configured Python interpreter, MCP script and working directory. Reconnect the MCP server after changing its configuration.

During the 0.2.0 test session, the Bridge stopped listening once; restarting it restored communication. The cause is not yet known and is left for a later investigation.


## 8. Follow-up hands-on validation — 2026-12-26

The project maintainer subsequently tested the working 0.2.0 integration by giving LM Studio Bionic several editing instructions for a photograph open in SafeLight. The user reported that the tests were thorough and that the commands worked. This confirms practical operation of the current workflow on the primary test setup. The exact natural-language prompts from this additional session were not retained, so use the reproducible BASIC and Auto Tone cases in section 5 for repeatable regression checks.

## 9. Troubleshooting decision path

### Bionic cannot complete a command

Check the components in order:

1. HTTP Bridge: `curl -fsS http://127.0.0.1:8766/status`.
2. SafeLight extension: confirm the Bionic panel is loaded in **Develop**.
3. Listener: confirm **Start Bridge Listener** is active and reports **Listening**.
4. MCP: reconnect the configured MCP server and confirm all seven tools are exposed.
5. Model: if a broad request does not trigger the expected operation, name the MCP tool explicitly.

### HTTP 410 / EXPIRED

A 410 response means the request expired in the in-memory queue before a result was retrieved. It is not evidence that the requested SafeLight operation succeeded. Check that both Bridge and extension listener are responsive, then submit a fresh command.

### Bridge process has stopped

A Bridge interruption was observed during integration. Restarting it restored communication; a fresh ping then returned HTTP 200 with `ok: true`. The cause remains unknown.

For the packaged service, use:

```bash
systemctl --user restart safelight-bionic-bridge.service
systemctl --user status safelight-bionic-bridge.service
curl -fsS http://127.0.0.1:8766/status
```

For the isolated development setup, first inspect the process and port. Do not launch another copy if port 8766 is already occupied, and do not mix the packaged systemd service with the manually started development Bridge.

### BASIC target values versus relative changes

A signed number is a target value (`Exposure +1` means set Exposure to +1 EV). Use explicit relative wording such as `increase Exposure by 1 EV` when the intention is to add to the current value. BASIC manual adjustments operate on the one photo currently open in Develop.

### Fono is not part of the Bridge

Fono's local transcription, hotkey and desktop text-injection behaviour are separate from the SafeLight Bionic MCP/Bridge chain. See [Linux Voice Input](LINUX-VOICE.md); do not troubleshoot a Fono hotkey by restarting or reinstalling the SafeLight extension.
