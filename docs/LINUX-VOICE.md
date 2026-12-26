# Linux Voice Input for SafeLight Bionic

**Status — tested working on the primary ThinkPad:** Fono v0.24.0 provides local speech recognition, and the user has confirmed successful use of Bionic to issue multiple editing instructions against a photograph open in SafeLight. The KDE Plasma Wayland shortcut required manual configuration and recovery troubleshooting. This is a tested configuration on one system, not a universal compatibility claim. Automatic prompt submission is not confirmed; submit the prompt in Bionic after dictation.

This guide documents the optional local voice-input route for the regular SafeLight Bionic installation. Fono is a desktop-level dictation helper; it is not part of the SafeLight extension or Python Bridge package.

## How the voice path works

```text
Microphone
   ↓
Fono + local Whisper (speech to text)
   ↓  types the transcript into the focused application
LM Studio Bionic chat input
   ↓
Local language model + SafeLight Bionic MCP tools
   ↓
Python Bridge (127.0.0.1:8766)
   ↓
SafeLight Bionic extension in the regular SafeLight application
   ↓
SafeLight editing operation
```

Fono does not replace LM Studio Bionic, the SafeLight Bionic MCP server, the Python Bridge or the SafeLight extension. Bionic remains responsible for interpreting the instruction and selecting the relevant MCP tool.

The Bionic panel is registered in SafeLight's normal **Develop** module. This is the ordinary photo-editing workspace, not the separate Developer Tools extension or a development build. The extension is installed in the regular user plugin directory:

```text
~/.config/safelight/plugins/com.marcrphoto.safelight-bionic/
```

## Tested ThinkPad configuration

The installation and follow-up tests were performed on a Lenovo ThinkPad P16s Gen 4 running Kubuntu 26.04 / KDE Plasma.

| Item | Tested configuration |
|---|---|
| Fono | v0.24.0, desktop mode, x86_64, CPU build |
| Installation | Official Fono installer; executable at `/usr/local/bin/fono` |
| Speech recognition | Local Whisper, `large-v3-turbo` |
| Transcript cleanup | Disabled (`polish=none`) |
| Assistant | Local, Gemma 4 E2B configured |
| TTS | Local Supertonic |
| Desktop session | KDE Plasma Wayland |
| Audio | PipeWire |
| Text injector reported by doctor | `xdotool` |
| Fono configuration | `~/.config/fono/config.toml` |
| Fono data | `~/.local/share/fono` |
| Fono logs | `/var/log/fono.log` |

The machine has an Intel Core Ultra 9 285H and 62 GB RAM. Fono's diagnostic output reported 16 physical/logical cores and detected Vulkan-capable Intel graphics, but the installed Fono build was the CPU variant. Fono offered a separate GPU build; switching builds was not part of the validation described here.

### Installation

Run as the normal desktop user:

```bash
curl -fsSL https://fono.page/install | sh
```

The installer downloads the matching Fono release, installs the desktop application, starts it and launches first-run setup.

The tested setup used local speech recognition, the multilingual Turbo model, no transcript polish and no cloud API key. The optional local assistant and Supertonic TTS were also installed; they are separate from dictation.

## KDE Plasma Wayland shortcut

On the ThinkPad's Wayland session, configuring a hotkey only in Fono did not provide a reliable global shortcut. A KDE custom shortcut was used to invoke Fono's dictation toggle.

Create a command shortcut in **System Settings → Keyboard → Shortcuts → Commands**:

| Field | Value |
|---|---|
| Name | `Fono Dictation` |
| Command | `fono toggle` |
| Shortcut | `Ctrl+Alt+B` |

The shorter `Ctrl+B` combination was already assigned to KDE's **Add Bookmark** action. Do not choose **Reassign** if you want to preserve that existing shortcut. Cancel the conflict and use the non-conflicting `Ctrl+Alt+B` combination instead.

Fono's own hotkey settings are stored in:

```bash
nano ~/.config/fono/config.toml
```

The dictation entry is in the `[hotkeys]` section. The intended dictation combination should be kept consistent with the KDE shortcut where Fono's own hotkey handling is used. The diagnostic output captured during the recovery test did not print the final hotkey value, so this document does not claim that the final Fono-side value was independently verified.

**Important distinction:** `fono toggle` toggles dictation recording on or off. It is the action assigned to the KDE shortcut; it is not a daemon-start command. Each invocation changes the recording state, so do not repeatedly run it in a terminal as a way to start Fono.

## Dictation workflow

1. Start Fono and make sure its daemon is running.
2. Open LM Studio Bionic and click inside its chat input field so it has focus.
3. Press `Ctrl+Alt+B` once to start dictation.
4. Speak the instruction.
5. Press `Ctrl+Alt+B` again to stop dictation and allow Whisper to finish.
6. Check that the recognised text appears in Bionic, then submit the prompt manually.

Fono is application-independent: it types into the currently focused text field. Keep the Bionic input field focused during dictation. Do not click the Fono tray icon during the test, because that can change the active window.

## Troubleshooting record — 26 December 2026

This section records the actual KDE Plasma Wayland troubleshooting performed on the ThinkPad. It is separate from the product release notes.

### 1. Confirm that speech recognition is working

The original `fono doctor` report showed:

- Fono v0.24.0, CPU-only build.
- Local Whisper `large-v3-turbo` ready.
- PipeWire microphone input detected.
- KDE Plasma Wayland session (`WAYLAND_DISPLAY=wayland-0`).
- `xdotool` selected as the injector.
- No foreground window detected at the time of the report.

The Fono log contained a completed Dutch transcription (`nl`, 71 characters), with about 9.9 seconds spent in speech recognition and a 13 ms injection step reported by `xdotool`. This confirms that the recognition pipeline ran and that Fono attempted text injection. It does not, on its own, prove that the text appeared in the intended application field.

The log also contained a Wayland layer-shell configure/protocol warning and an `xdg-open` warning because `kfmclient` was not found. These warnings were not evidence of a Whisper or microphone failure.

### 2. Check the Fono daemon

During shortcut testing, repeated manual `fono toggle` commands were issued. The daemon subsequently stopped, and Fono reported that its socket could not be found.

The daemon was restored by starting Fono again:

```bash
fono &
```

Then its status was checked:

```bash
fono use show
```

The successful output reported:

```text
config: /home/marc/.config/fono/config.toml
stt      : local
polish   : none (disabled)
assistant: local
tts      : local
daemon: fono daemon running; fsm=Idle; stt=local polish=none
```

This confirms that the daemon was running and idle at the time of the check. The GPU-build update notice shown in the log was informational; it was not a daemon error.

If the daemon is not running, start Fono normally (or use the startup method provided by the installation) before invoking the toggle shortcut. Do not use repeated `fono toggle` commands as a substitute for starting the daemon.

### 3. Check shortcut conflicts

KDE showed that `Ctrl+B` was already assigned to **Add Bookmark**. Reassigning it would remove that existing binding. The selected alternative was `Ctrl+Alt+B`.

Use one clearly defined KDE custom shortcut for this action. Avoid creating duplicate shortcuts that both trigger dictation.

### 4. Verify the text reaches Bionic

A successful Whisper transcription and a fast injector log entry do not guarantee that text was delivered to the intended input field. Before testing:

- Make Bionic the foreground application.
- Click directly in its chat input field.
- Start and stop dictation with the configured shortcut.
- Wait for recognition to finish.
- Confirm that the transcript is visible in the Bionic input field before submitting it.

The user subsequently carried out extensive hands-on tests and confirmed that Bionic successfully handled multiple instructions on a photograph open in SafeLight. That confirms the tested voice-assisted editing workflow on this ThinkPad. It does not establish compatibility with every Wayland application, Linux distribution or hardware configuration.

## SafeLight Bionic requirements remain unchanged

Voice input only replaces typing the natural-language instruction. The existing command path must still be available:

- LM Studio Bionic must have the SafeLight Bionic MCP server connected.
- The packaged Python Bridge must be running as the user's systemd service.
- The regular SafeLight application must have the SafeLight Bionic extension installed and enabled.
- The Bionic panel in SafeLight's **Develop** module must have **Start Bridge Listener** active.

Fono does not call MCP tools itself. LM Studio Bionic remains responsible for interpreting the instruction and selecting the relevant SafeLight Bionic tool.

## Scope and limitations

- Fono is an optional Linux desktop dependency. Users who prefer typing do not need it.
- Fono is separate from the SafeLight Bridge and extension packages; it is not installed in SafeLight's Developer Tools/dev folder.
- The documented hotkey arrangement was tested on KDE Plasma Wayland on the ThinkPad. Other desktops and distributions may require a different shortcut or injector.
- The transcript must be checked and submitted in Bionic. Automatic prompt submission with Enter is not confirmed by these tests.
- The successful Bionic-to-SafeLight commands confirm the tested workflow on the primary ThinkPad only; they do not prove universal compatibility.

## Upstream references

- [Fono project](https://github.com/bogdanr/fono)
- [Fono Linux voice dictation](https://fono.page/linux-voice-dictation/)
- [Fono quickstart](https://github.com/bogdanr/fono/blob/main/docs/quickstart.md)
- [Fono configuration](https://github.com/bogdanr/fono/blob/main/docs/configuration.md)
- [Fono troubleshooting](https://github.com/bogdanr/fono/blob/main/docs/troubleshooting.md)
