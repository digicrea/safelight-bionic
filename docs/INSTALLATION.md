# SafeLight Bionic — Linux Installation Guide

**Alpha release:** 0.1.0-alpha.1  
**Bridge / extension component version:** 0.1.0

This guide describes a packaged installation of SafeLight Bionic on a Linux desktop. It is based on the successful installation on the Dell Inspiron 15 3520 running Kubuntu 26.04. A separate development setup was used on the ThinkPad P16s Gen 4.

## 1. Requirements

- Linux desktop with a working systemd user session.
- SafeLight 3.2.12 or newer.
- LM Studio Bionic installed and working.
- Python 3 with the `venv` module available.
- Internet access during Bridge installation so pip can install the pinned MCP dependency.
- A local AI model that fits the computer's available memory. Models are not included in the SafeLight Bionic download.

The extension manifest declares SafeLight 3.2.12 as its minimum application version. Only Kubuntu 26.04 / KDE Plasma has been tested for this alpha.

## 2. Download the matching release packages

Download both assets from the **same SafeLight Bionic release**:

- `safelight-bionic-bridge.zip`
- `safelight-bionic-extension.zip`

The Bridge and extension must use matching release versions. Do not combine files from different releases.

The commands below assume both ZIP files are in `~/Downloads`. Adjust the paths if your browser saves them elsewhere.

## 3. Install the Python Bridge

Open a terminal and extract the Bridge package:

```bash
mkdir -p "$HOME/Downloads/safelight-bionic-install"
cd "$HOME/Downloads/safelight-bionic-install"
unzip -o "$HOME/Downloads/safelight-bionic-bridge.zip"
cd bridge-package
```

Run the installer as your normal user:

```bash
bash install.sh
```

**Do not use `sudo`.** The installer creates the Bridge environment and a systemd user service under your home directory. The default HTTP endpoint is `127.0.0.1:8766`.

The standard installation paths are:

```text
~/.local/share/safelight-bionic/bridge/
~/.config/systemd/user/safelight-bionic-bridge.service
```

The installer creates a version-specific Python environment under `releases/<version>/.venv`. Stable paths are provided for Bionic's MCP configuration:

```text
~/.local/share/safelight-bionic/bridge/.venv/bin/python
~/.local/share/safelight-bionic/bridge/current/mcp-bridge-v0.1.py
```

The HTTP Bridge service starts automatically during installation and is enabled for subsequent user logins.

## 4. Install the SafeLight extension

Close SafeLight before installing or replacing the extension. Then run:

```bash
mkdir -p "$HOME/.config/safelight/plugins/com.marcrphoto.safelight-bionic"
unzip -o "$HOME/Downloads/safelight-bionic-extension.zip" \
  -d "$HOME/.config/safelight/plugins/com.marcrphoto.safelight-bionic"
```

The plugin directory must contain these two files directly:

```text
~/.config/safelight/plugins/com.marcrphoto.safelight-bionic/safelight.json
~/.config/safelight/plugins/com.marcrphoto.safelight-bionic/index.js
```

Start SafeLight again. Open the **Develop** module and locate the **Bionic** panel. The panel is registered for the Develop module.

## 5. Start the SafeLight Bridge Listener

In the Bionic panel:

1. Click **Check Bridge**. The status should report that the Bridge is online and show its version and queue size.
2. Click **Start Bridge Listener**.
3. Confirm that the command listener reports **Listening**.

The HTTP Bridge can be online while the SafeLight listener is stopped. Both are required for an end-to-end command.

## 6. Configure LM Studio Bionic

Add a custom MCP server in LM Studio Bionic.

Use the following values. Replace `/home/your-user` with the actual absolute home directory of your Linux account. Do not enter the angle brackets literally.

**Name**

```text
SafeLight Bionic Bridge v0.1
```

**Command**

```text
/home/your-user/.local/share/safelight-bionic/bridge/.venv/bin/python
```

**Arguments**

```text
/home/your-user/.local/share/safelight-bionic/bridge/current/mcp-bridge-v0.1.py
```

**Working directory**

```text
/home/your-user/.local/share/safelight-bionic/bridge
```

The MCP server uses stdio. Do not add shell wrappers or redirect its standard output to a log file.

After saving the configuration, connect the MCP server. LM Studio Bionic should report six tools available.

## 7. Verify the installation

First check the HTTP service from a terminal:

```bash
systemctl --user status safelight-bionic-bridge.service
curl -fsS http://127.0.0.1:8766/status
```

The HTTP response should report `status` as `online` and version `0.1.0`.

Then use the tools in Bionic in this order:

1. `bridge_status` — confirms the HTTP Bridge responds.
2. `safelight_ping` — confirms the Bridge can reach the SafeLight extension listener.
3. Select one photograph in SafeLight and call `safelight_preview_auto_tone`.
4. Review the returned values and the `plan_id`.
5. Call `safelight_apply_auto_tone` using that exact `plan_id` when you are ready to apply the preview.

The first test should use one selected photograph. The extension supports up to ten photographs per Auto Tone batch.

## 8. Model guidance from the tested systems

The AI model is selected and managed separately in LM Studio Bionic. LM Studio Bionic runs the local model and connects to the SafeLight Bridge through the custom MCP server configured in section 6. SafeLight Bionic does not bundle or install the model.

The tested configurations were:

- **ThinkPad P16s Gen 4 with 62 GB RAM:** Gemma 4 E4B. This configuration completed the end-to-end workflow successfully.
- **Dell Inspiron 15 3520 with 16 GB RAM:** Gemma 4 E2B Instruct, GGUF Q4_K_M (approximately 4.41 GB). The larger E4B model made the Dell unresponsive during testing, so E2B was selected and completed the workflow successfully.

These are tested examples, not universal hardware requirements or a guaranteed memory threshold. Model format, quantization and runtime settings can affect resource use. Only the two configurations listed in the project README have been tested; no compatibility or performance guarantee is made for untested computers or software combinations.

## 9. Service diagnostics

Check service status:

```bash
systemctl --user status safelight-bionic-bridge.service
```

View recent service logs:

```bash
journalctl --user -u safelight-bionic-bridge.service -n 50 --no-pager
```

Check the local status endpoint:

```bash
curl -fsS http://127.0.0.1:8766/status
```

If the Bridge is online but Bionic commands time out, check that SafeLight is open, that the Bionic panel is visible in the **Develop** module, and that **Start Bridge Listener** is active.

## 10. Scope of this alpha

Version 0.1.0 provides status checks, ping, Auto Tone preview and Auto Tone apply. It does not yet provide general natural-language control of all SafeLight editing parameters.

The Bridge updater has passed isolated tests for a successful update and a deliberately failed update with rollback. Updating an already installed regular user setup has not yet been validated as part of this alpha's documented workflow. For this reason, do not treat the updater as a routine end-user update mechanism yet.
