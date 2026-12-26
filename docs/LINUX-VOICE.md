# Linux Voice Input for SafeLight Bionic

**Status: Fono's local speech-recognition pipeline is operational on the ThinkPad. KDE Wayland hotkey and text-injection behaviour required troubleshooting; the final Ctrl+Alt+B shortcut arrangement has not yet been independently re-verified in a fresh test. Automatic prompt submission remains unsupported.**

This guide records the optional local voice-input route for the regular SafeLight Bionic installation. It is intended for Linux users whose microphone works but whose LM Studio Bionic voice-input runtime is unavailable or unsupported on their hardware.

## How the voice path works

Fono is a system-level dictation helper. It does not replace LM Studio Bionic, the SafeLight Bionic MCP server, the Python Bridge or the SafeLight extension.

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

The audio-to-text stage is independent of the GPU-specific voice-input runtime in LM Studio Bionic. Fono runs as a normal Linux desktop application and types the transcript into whichever text field has focus.

**Important distinction:** the Bionic panel is registered in SafeLight's normal `develop` module. This is the ordinary photo-editing workspace, not the separate Developer Tools extension or a development build of SafeLight. The extension is installed in the regular user plugin directory:

```text
~/.config/safelight/plugins/com.marcrphoto.safelight-bionic/
```

No SafeLight source build or dev-folder installation is required for this arrangement.

## ThinkPad installation record

The initial installation was performed on a Lenovo ThinkPad P16s Gen 4 running Kubuntu 26.04 / KDE Plasma.

| Item | Installed configuration |
|---|---|
| Fono | v0.24.0, desktop mode, x86_64, CPU variant |
| Installer | Official Fono installer |
| Dictation hotkey | Originally F7; KDE custom shortcut is being moved to Ctrl+Alt+B to avoid a KDE navigation conflict |
| Optional voice assistant hotkey | F8 |
| Speech recognition | Local Whisper, `large-v3-turbo`, q8_0 |
| Model file | `~/.cache/fono/models/whisper/ggml-large-v3-turbo-q8_0.bin` |
| Transcript cleanup | Disabled (`polish=none`) |
| Languages | Multilingual; OS locale detected English, French and Dutch |
| Desktop session / injection | KDE Plasma Wayland; Fono doctor selected `xdotool` (XTEST/XWayland path) |
| Fono configuration | `~/.config/fono/config.toml` |
| Fono history | `~/.local/share/fono/` |
| Fono logs | `/var/log/fono.log` |

Fono was installed at `/usr/local/bin/fono` and added to desktop autostart. The later `fono doctor` output for this ThinkPad reported a Wayland session (`wayland-0`), PipeWire audio and `xdotool` as the injector. Do not describe this current session as X11. Fono also reported the local Whisper, assistant and Supertonic TTS backends ready.

### Installation command

Run as the normal desktop user:

```bash
curl -fsSL https://fono.page/install | sh
```

The installer downloads the matching Fono release, installs the desktop application, starts it and launches the first-run setup.

### First-run choices

Use these settings for local dictation:

| Setup question | Selection | Reason |
|---|---|---|
| How should Fono understand your voice? | **This computer** | Local, offline speech recognition |
| Will you dictate only in English? | **No** | Preserve Dutch and other selected languages |
| Speech-to-text model | **Turbo** | The ThinkPad has sufficient memory for the larger multilingual model |
| Transcript polish | **Skip polish** | Send Whisper's transcript directly to Bionic; avoid a second model rewriting technical commands |
| Add a cloud API key? | **No** | No cloud provider or API key is required |

The setup also offered an optional F8 voice assistant. It was left enabled. This downloaded a local Gemma 4 E2B assistant model and a Supertonic 3 voice pack. These are separate from F7 dictation and are not required for the SafeLight Bionic voice-input path. They may remain installed without changing the F7 workflow.

### Installation result

The setup completed successfully and reported:

```text
Daemon: active: stt=whisper-local polish=none
Hotkeys: F7 (dictation), F8 (assistant), Escape (cancel)
Fono installed (desktop mode) and started in the background
```

The installer measured a 1,129 ms latency on its initial synthetic three-second clip. It noted that the first dictation may feel slower than its high-end target. This is an initial setup measurement, not a long-term benchmark.

A `notify-send` warning occurred during installation, but the installer continued and completed setup. No cloud API key was configured.

## Using dictation with LM Studio Bionic

1. Open LM Studio Bionic and bring its chat window to the foreground.
2. Click inside the Bionic chat input so the text cursor is active.
3. Tap **F7**, speak the instruction, then tap **F7** again to stop recording. A longer press can be used as push-to-talk.
4. Fono inserts the recognised text at the active cursor.
5. Submit the prompt in LM Studio Bionic.

Fono works at desktop level, so it can also dictate into other applications. It does not need to know about SafeLight or the Bionic extension.

**Current limitation:** Fono inserts the transcript; it does not automatically submit the LM Studio Bionic prompt with Enter. Automatic submission is a separate integration item and must not be described as completed until implemented and verified.

If text injection is unavailable in a desktop session, Fono falls back to the clipboard. Use `fono doctor` to see which hotkey and injection backends Fono selected for that computer. The exact backend can differ between X11 and Wayland.

## SafeLight Bionic requirements remain unchanged

Voice input only replaces typing the natural-language instruction. The existing command path must still be available:

- LM Studio Bionic must have the SafeLight Bionic MCP server connected.
- The packaged Python Bridge must be running as the user's systemd service.
- The regular SafeLight application must have the SafeLight Bionic extension installed and enabled.
- The Bionic panel in SafeLight's **Develop** module must have **Start Bridge Listener** active.

Fono does not call the MCP tools itself. LM Studio Bionic remains responsible for understanding the instruction and selecting the relevant SafeLight Bionic tool.

## Cross-Linux rollout

Fono supports Linux desktop sessions and chooses its hotkey and text-injection backend according to the desktop environment. The ThinkPad record above is specifically an X11 installation using `xdotool`; other systems should use Fono's automatic detection and `fono doctor` rather than copying the X11 backend setting blindly.

For a standard SafeLight Bionic release, Fono should remain an **optional Linux desktop dependency**, separate from the Bridge and extension packages. Do not require Fono for users who prefer typing, and do not install it into SafeLight's Developer Tools/dev folder. The SafeLight extension remains in the normal user plugin directory.

## Remaining integration work

- [ ] Complete direct F7 text injection into the LM Studio Bionic chat field.
- [ ] Confirm that Dutch spoken instructions arrive intact in Bionic.
- [ ] Complete one real SafeLight Bionic command using the existing MCP/Bridge/extension chain.
- [ ] Decide whether prompt submission can be safely automated without fragile application-specific scripting.
- [ ] Update the end-user Linux installation guide with the final verified workflow.
- [ ] Add the optional Fono setup to the regular SafeLight Bionic release documentation and installer flow, without coupling it to a SafeLight development build.

Do not mark the remaining items complete solely because Fono installed successfully. The installation is complete; the application-level voice integration is still being finished.

## Upstream references

- [Fono project](https://github.com/bogdanr/fono)
- [Fono Linux voice dictation](https://fono.page/linux-voice-dictation/)
- [Fono quickstart](https://github.com/bogdanr/fono/blob/main/docs/quickstart.md)
- [Fono configuration](https://github.com/bogdanr/fono/blob/main/docs/configuration.md)
- [Fono troubleshooting](https://github.com/bogdanr/fono/blob/main/docs/troubleshooting.md)


## KDE Plasma Wayland troubleshooting record — 26 December 2026

The ThinkPad's current desktop session is KDE Plasma on Wayland, not X11. The `fono doctor` report showed:

- Fono v0.24.0, CPU build; local Whisper `large-v3-turbo` ready.
- PipeWire audio input detected and the local assistant and Supertonic TTS backends ready.
- Wayland session with the portal screen-capture backend active.
- `xdotool` selected as the text injector.
- No foreground window detected at the time of the diagnostic report.

A Fono log entry recorded a completed Dutch transcription (`nl`, 71 characters), with roughly 9.9 seconds spent in STT and a 13 ms `xdotool` injection step. This confirms that the microphone/Whisper recognition pipeline ran and that Fono attempted text injection. It does not by itself prove that the transcript appeared in the intended Bionic input field. The log also contained a layer-shell configure/protocol warning and an `xdg-open` warning because `kfmclient` was not found; these were diagnostic warnings, not proof that Whisper failed.

### Use a KDE custom shortcut for the toggle

On this Wayland setup, a shortcut entered only in Fono's configuration was not sufficient to establish reliable global activation. A KDE custom shortcut was therefore created under **System Settings → Keyboard → Shortcuts → Commands**:

- Name: `Fono Dictation`
- Command: `fono toggle`
- Shortcut: `Ctrl+Alt+B` (chosen to avoid the existing KDE **Add Bookmark** assignment on `Ctrl+B`).

The exact shortcut assignment should be checked in KDE before relying on it. The screenshots from the setup showed that `Ctrl+B` was already assigned to **Add Bookmark**; choosing **Reassign** would remove that existing binding. Cancel the conflict and use a free combination instead.

In Fono's own configuration, the dictation entry is under `[hotkeys]`. Keep the configured value consistent with the shortcut arrangement where applicable. The final Fono configuration value for Ctrl+Alt+B was not captured in the troubleshooting transcript, so do not assume it was saved merely because the KDE command was created.

**Important:** `fono toggle` switches dictation recording on or off. It is the command for the KDE shortcut; it is not a daemon-start command. Do not repeatedly run it in a terminal as a way to start Fono. If Fono reports that its daemon is not running, start Fono normally (the CLI error itself recommends `fono`), then verify with:

```bash
fono use show
```

A healthy status reports the daemon running and the state `Idle` when no recording is active. During this session, the daemon was restored and `fono use show` confirmed it running and idle.

### What is and is not confirmed

The local speech-recognition pipeline completed a real transcription. The Fono injector attempted to type the result, but focus detection was reported as `none`; successful delivery into a native Wayland Bionic input field was not conclusively demonstrated by the diagnostic output alone. Keep the target chat field focused during a dictation test and verify that the text actually appears before submitting it.

Fono is an optional desktop dictation helper. It does not form part of the SafeLight Bionic MCP/Bridge installation, and its hotkey troubleshooting does not change the status of the photo-editing integration.
