# SafeLight Bionic — Linux Installation Guide

**Alpha release:** 0.2.0-alpha.1  
**Bridge / extension component version:** 0.2.0  
**MCP tools:** 7

This guide describes a packaged installation of SafeLight Bionic on a Linux desktop. The 0.2.0 BASIC-panel workflow was tested on the ThinkPad P16s Gen 4 running Kubuntu 26.04. The first release's packaged Bridge installation and Auto Tone workflow were also tested on the Dell Inspiron 15 3520.

## 1. Requirements

- Linux desktop with a working systemd user session.
- SafeLight 3.2.12 or newer.
- LM Studio Bionic installed and working.
- Python 3 with the `venv` module available.
- Internet access during Bridge installation so pip can install the pinned MCP dependency.
- A local AI model that fits the computer's available memory. Models are not included in the SafeLight Bionic download.

The extension manifest declares SafeLight 3.2.12 as its minimum application version. Kubuntu 26.04 / KDE Plasma is the only Linux environment tested for this alpha.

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

**Alternative: install from the regular SafeLight Extensions window.** Open **View → Extensions** (or press `Ctrl+Shift+X`) in the normal SafeLight application and enter `digicrea/safelight-bionic` as the repository source. This installs the repository's default branch. Use the matching release ZIP method above when you need to pin the extension to exactly the same release as the Bridge.

Start SafeLight again. Open the **Develop** module and locate the **Bionic** panel.

This is the regular SafeLight application and its normal extension directory. **A SafeLight development build, Developer Tools extension or dev-folder installation is not required.** The word *Develop* here refers to SafeLight's ordinary photo-editing module; it is not the developer environment.

### Optional: local Linux voice input with Fono

Fono is an independent Linux desktop dictation helper. It uses local Whisper to turn speech into text and types that text into the currently focused application. It does not replace the LM Studio Bionic model, MCP server, Bridge or SafeLight extension.

For the ThinkPad setup and first-run selections, see the [Linux Voice Input guide](LINUX-VOICE.md). The basic installation is:

```bash
curl -fsSL https://fono.page/install | sh
```

Choose **This computer**, **No** for English-only dictation, **Turbo** for the multilingual speech model, **Skip polish**, and **No** for adding a cloud API key. Fono's optional F8 voice assistant can remain enabled; F7 dictation is the part used for Bionic input.

To dictate, focus the chat input in **LM Studio Bionic**, activate Fono with its configured hotkey, speak, then activate it again to stop. Fono inserts the transcript at the active cursor. Submit the prompt in LM Studio Bionic. Automatic submission is not yet implemented. The ThinkPad's original F7 binding was replaced during KDE Wayland troubleshooting; consult the [Linux Voice Input guide](LINUX-VOICE.md) for the current KDE custom-shortcut procedure and its limitations.

This voice component is optional and system-level. It works alongside the ordinary SafeLight installation; it is not installed into SafeLight's dev folder. Other Linux desktops may use a different Fono injection backend. Run `fono doctor` for the backend selected on that computer.

## 5. Start the SafeLight Bridge Listener

In the Bionic panel:

1. Click **Check Bridge**. The status should report that the Bridge is online and show its version and queue size.
2. Click **Start Bridge Listener**.
3. Confirm that the command listener reports **Listening**.

The HTTP Bridge can be online while the SafeLight listener is stopped. Both are required for an end-to-end command.

## 6. Configure LM Studio Bionic

Add a custom MCP server in LM Studio Bionic. You may give the entry a display name such as **SafeLight Bionic Bridge v0.2**.

Replace `/home/your-user` with the actual absolute home directory of your Linux account. Do not enter the angle brackets literally.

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

After saving the configuration, connect the MCP server. LM Studio Bionic should report **seven tools**. In particular, check that `safelight_basic_set_adjustments` is listed.

## 7. Verify the installation and Auto Tone

First check the HTTP service from a terminal:

```bash
systemctl --user status safelight-bionic-bridge.service
curl -fsS http://127.0.0.1:8766/status
```

The HTTP response should report `status` as `online` and version `0.2.0`.

Then use the tools in Bionic:

1. `bridge_status` — confirms the HTTP Bridge responds.
2. `safelight_ping` — confirms the Bridge can reach the SafeLight extension listener.
3. Select one to ten photographs in SafeLight.
4. Ask Bionic: **Apply Auto Tone to the current selection.**
5. Bionic should request an Auto Tone preview and then apply the returned plan. Review the result in SafeLight.

Auto Tone preview and apply are separate MCP operations. A model may perform both in response to one natural-language request. If it only returns a preview, ask it to apply that preview using its plan ID. Preview alone does not change the photographs.

## 8. Use manual BASIC-panel adjustments

Open one photograph in SafeLight's **Develop** module. The BASIC command operates on that one active photo; it does not apply manual adjustments to the other selected photographs.

Example request:

```text
Set Exposure +1 EV, Contrast +1.5 and Saturation +2.
```

The MCP tool is `safelight_basic_set_adjustments`. It supports these BASIC controls only:

- Exposure (-5 to +5 EV)
- Contrast, Highlights, Shadows, Whites and Blacks (-100 to +100)
- Texture, Clarity, Dehaze, Vibrance and Saturation (-100 to +100)

A signed value is a target value. For example, `Exposure +1` means set exposure to +1 EV; it does not mean add 1 EV to the current value. For a relative change, say `increase Exposure by 1 EV` or `reduce Contrast by 5`.

Only the controls named in the request are changed. Decimal values are preserved, including values such as `Contrast +1.5`. The complete request is validated before any values are written and is committed as one undoable SafeLight history step. White Balance, Detail, Effects, HSL and all other panels are outside this tool's scope.

Some models may not select the tool from a broad natural-language request. If Bionic does not invoke it, include the exact tool name in your instruction: `Use safelight_basic_set_adjustments to set Exposure +1, Contrast +1.5 and Saturation +2.`

## 9. Model guidance from the tested systems

The AI model is selected and managed separately in LM Studio Bionic. SafeLight Bionic does not bundle or install the model.

The tested configurations were:

- **ThinkPad P16s Gen 4 with 62 GB RAM:** Gemma 4 E4B. The 0.2.0 Auto Tone and manual BASIC workflows were tested end to end.
- **Dell Inspiron 15 3520 with 16 GB RAM:** Gemma 4 E2B Instruct, GGUF Q4_K_M (approximately 4.41 GB). The 0.1.0 Bridge, MCP and Auto Tone workflow was tested successfully. The new 0.2.0 BASIC command has not yet been tested on the Dell.

These are tested examples, not universal hardware requirements or a guaranteed memory threshold. Model format, quantization and runtime settings can affect resource use.

## 10. Service diagnostics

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

If Bionic commands time out, check that the HTTP Bridge is online, SafeLight is open, the Bionic panel is available in the **Develop** module, and **Start Bridge Listener** is active. During 0.2.0 testing, restarting the Bridge restored listening after one interruption; the cause has not yet been investigated.

## 11. Updating an existing installation

The release includes an updater for the Python Bridge, but a routine update of an existing regular installation has not yet been validated. The updater passed isolated update and rollback tests only. Treat it as experimental and retain a backup of the current installation before using it. The SafeLight extension must be replaced with the matching extension package from the same release.

## 12. Scope of this alpha

Version 0.2.0 provides Bridge status and ping, Auto Tone preview/apply, and manual BASIC-panel adjustments. Manual BASIC editing is limited to one active photo. Batch manual adjustments and controls for other SafeLight panels are not implemented.


## 13. Troubleshooting notes from the 0.2.0 integration

### Bridge is online but Bionic commands do not complete

The HTTP Bridge and the SafeLight extension listener are separate components. Check both:

1. Run `systemctl --user status safelight-bionic-bridge.service` and confirm the HTTP service is active.
2. Run `curl -fsS http://127.0.0.1:8766/status` and confirm version `0.2.0`.
3. Open SafeLight, go to **Develop → Bionic**, click **Check Bridge**, then make sure **Start Bridge Listener** is active and reports **Listening**.
4. In LM Studio Bionic, reconnect the MCP server if its seven tools are not available.

A successful Bridge status response alone does not prove that the SafeLight listener is running.

### A command returns HTTP 410 / EXPIRED

HTTP 410 means the queued command expired before a result was returned. It is not a successful ping or editing operation. Check that the Bridge and SafeLight listener are both responsive, then submit a fresh command. Do not treat a stale request ID as reusable.

### The Bridge has stopped

One interruption was observed during integration testing. Restarting the Bridge restored communication, and a subsequent fresh `safelight_ping` returned HTTP 200 with `ok: true`. The cause of the interruption was not established.

For the packaged installation, restart the user service with:

```bash
systemctl --user restart safelight-bionic-bridge.service
systemctl --user status safelight-bionic-bridge.service
curl -fsS http://127.0.0.1:8766/status
```

Do not start a second manually launched Bridge on the same port while the packaged service is running.

### Bionic does not select the intended editing tool

The MCP server can expose the tool correctly while the language model fails to select it from a broad natural-language request. Include the exact tool name in the instruction when needed, for example `safelight_basic_set_adjustments`. This is a model/tool-selection issue, not evidence that the MCP tool is missing.

### BASIC values behave differently from the wording

A signed number is a target value: `Exposure +1` sets Exposure to +1 EV. To request a relative change, use explicit wording such as `increase Exposure by 1 EV`. Manual BASIC commands affect the one photo open in Develop, not every selected photo.
