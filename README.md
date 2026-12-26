# SafeLight Bionic

**A local AI integration for the SafeLight photo editor.**

> **Latest release: 0.2.0-alpha.1**
> SafeLight Bionic is an early alpha, but the 0.2.0 workflow is now functionally validated on the primary ThinkPad test system. Follow-up hands-on testing on 26 December 2026 confirmed that LM Studio Bionic could issue multiple editing instructions against a photo open in SafeLight and complete the tested workflow. The new BASIC command has been tested end to end on the ThinkPad only; the earlier Bridge/MCP/Auto Tone workflow was also tested on the Dell. These tests do not establish compatibility with other hardware or software combinations.

## What it does

SafeLight Bionic lets a local AI assistant in LM Studio Bionic send a small set of approved editing commands to SafeLight. SafeLight performs the actual operations through its own extension and API.

The integration has three parts:

- **LM Studio Bionic** provides the local AI assistant and MCP client.
- **The Python Bridge** connects Bionic's MCP tools to a local HTTP command queue.
- **The SafeLight extension** receives commands, calls the SafeLight API and returns results.

The Bridge listens on `127.0.0.1` and does not transfer photo files. The integration sends editing instructions and receives structured results.

## Available operations

The MCP server exposes seven tools:

- `bridge_status` — check the local HTTP Bridge.
- `bridge_submit_ping` — submit a SafeLight ping command.
- `bridge_get_result` — retrieve the result of a submitted command.
- `safelight_ping` — check the SafeLight extension listener end to end.
- `safelight_preview_auto_tone` — calculate Auto Tone suggestions for the current selection.
- `safelight_apply_auto_tone` — apply a previously previewed Auto Tone plan.
- `safelight_basic_set_adjustments` — set or relatively adjust controls in the BASIC panel for the one photo currently open in Develop.

### Auto Tone

Auto Tone supports a selection of one to ten photographs. A preview returns proposed exposure, contrast, highlights, shadows, whites and blacks settings without changing the photographs. Applying requires the preview's plan ID. The plan is valid for 60 minutes and is rejected if the selection or relevant edit state changes after preview.

Bionic can run the preview and apply steps in response to one natural-language request when the selected model chooses to invoke both tools. A preview on its own never applies the proposed changes.

### Manual BASIC panel control

The `safelight_basic_set_adjustments` tool controls these eleven BASIC settings only:

- Exposure
- Contrast
- Highlights
- Shadows
- Whites
- Blacks
- Texture
- Clarity
- Dehaze
- Vibrance
- Saturation

Example:

```text
Set Exposure +1 EV, Contrast +1.5 and Saturation +2.
```

The command affects the one photo currently open in SafeLight's Develop module. It changes only the controls supplied in the request; other BASIC settings and other panels remain untouched. All supplied values are validated before any write and committed together as one undoable SafeLight history step.

Signed values are target values: `Exposure +1` sets exposure to +1 EV. To change a value relative to its current setting, say so explicitly, for example `increase Exposure by 1 EV`. Decimal values such as `Contrast +1.5` are preserved.

Some models may not select a tool from a broad request. When that happens, include the tool name `safelight_basic_set_adjustments` in the instruction. This is a model/tool-selection issue; the MCP tool itself is available in this release.

## LM Studio Bionic and model selection

LM Studio Bionic is the desktop application that runs the selected local AI model and provides the MCP client used by this integration. SafeLight Bionic connects to it through a custom MCP server entry. This project does not include LM Studio Bionic or an AI model; both are installed and configured separately.

The tested model choices reflect the available memory and the observed behaviour of each computer:

- **ThinkPad P16s Gen 4 — 62 GB RAM:** Gemma 4 E4B. This configuration completed the 0.2.0 end-to-end tests, including Auto Tone and manual BASIC adjustments.
- **Dell Inspiron 15 3520 — 16 GB RAM:** Gemma 4 E2B Instruct, GGUF Q4_K_M (approximately 4.41 GB). The larger E4B model made the Dell unresponsive during testing, so the smaller E2B model was selected. The 0.1.0 Bridge, MCP and Auto Tone workflow completed successfully on this system; the new 0.2.0 BASIC command has not yet been tested on the Dell.

These are tested configurations, not universal hardware requirements or a guaranteed memory threshold. Model format, quantization and runtime settings can affect resource use.

## Tested setup

The tested environment used Kubuntu 26.04 / KDE Plasma, SafeLight 3.2.12 and LM Studio Bionic 1.2.6+2.

| System | Model | Validation |
|---|---|---|
| Lenovo ThinkPad P16s Gen 4, 62 GB RAM | Gemma 4 E4B | 0.2.0: Bridge, MCP, Auto Tone apply and manual BASIC adjustments tested end to end |
| Dell Inspiron 15 3520, 16 GB RAM | Gemma 4 E2B Instruct (GGUF Q4_K_M) | 0.1.0: packaged Bridge installation, MCP connection and Auto Tone tested end to end; 0.2.0 BASIC not yet tested |

Gemma 4 models are not bundled with this project; they must be obtained and configured separately in LM Studio Bionic. Only the combinations listed above have been tested. Compatibility with other computers, Linux distributions, operating systems, SafeLight versions or AI models is not established. SafeLight 3.2.12 is the minimum version declared by the extension manifest.

## Installation

See the [Linux Installation Guide](docs/INSTALLATION.md). It covers the packaged Bridge, SafeLight extension and LM Studio Bionic MCP configuration. Development instructions for the original isolated ThinkPad test setup are kept separately in the [Operations Runbook](docs/OPERATIONS-RUNBOOK.md).

The Bridge installer creates a dedicated Python environment and a systemd user service. It does not require `sudo`. The SafeLight extension is installed separately into the user's SafeLight plugin directory. Bionic then needs a custom MCP server entry pointing to the installed Bridge paths.

**Optional Linux voice input:** Fono v0.24.0 provides local Whisper dictation into the focused LM Studio Bionic chat field. The Fono + Bionic + SafeLight workflow has been tested successfully on the primary ThinkPad running Kubuntu 26.04 / KDE Plasma Wayland, including multiple editing instructions against an open photograph. Fono remains an optional system-level desktop helper, not a SafeLight development dependency. See the [Linux Voice Input guide](docs/LINUX-VOICE.md) for the tested KDE shortcut and troubleshooting record. Automatic prompt submission is not confirmed; review and submit the recognised text in Bionic.

## Known limitations

- This is an early alpha, not a feature-complete application.
- Manual BASIC adjustments affect one photo currently open in Develop; batch application of manual settings is not implemented.
- Auto Tone preview plans and pending Bridge commands are held in memory and are lost if the extension or Bridge is restarted.
- The extension must be open in SafeLight and its **Start Bridge Listener** control must be active before commands can be executed.
- The default Bridge port is `8766`; the SafeLight extension currently uses this port.
- During a 23 December 2026 integration check, the Bridge stopped listening once. After a manual restart, a fresh `safelight_ping` completed successfully with HTTP 200. An earlier ping returned HTTP 410 because its command had expired. The cause of the Bridge stop was not identified and is not addressed in this release.
- LM Studio Bionic's built-in voice input was not validated on the tested Intel Linux systems and is not a supported feature of this alpha. The separate Fono dictation route has been tested successfully on the primary ThinkPad; see [Linux Voice Input](docs/LINUX-VOICE.md).
- The packaged updater passed isolated update and rollback tests. Updating an existing regular installation has not yet been validated as a routine end-user procedure.
- Installation and operation have been tested on Kubuntu 26.04; other Linux distributions may require additional setup, in particular the Python `venv` module and a working systemd user session.

See the [Bridge Protocol](bridge/bridge-protocol-v0.1.md) for the command and message specification, and the [documentation index](docs/README.md) for the other project documents.


## Follow-up practical validation — 26 December 2026

After the 0.2.0 integration and troubleshooting work, the project maintainer carried out a further hands-on test: LM Studio Bionic was given several editing instructions for a photograph open in SafeLight. The tested interaction completed successfully, confirming that the integrated Bionic → MCP → local Bridge → SafeLight extension → SafeLight editing path is usable for the tested commands on the primary ThinkPad setup.

This is a practical confirmation of the current working 0.2.0 integration, not a claim of universal compatibility. The individual prompts and parameter values from this follow-up session were not recorded as a reproducible test matrix. The specific BASIC controls and validation cases already recorded above and in the 0.2.0 release notes remain the documented repeatable tests.

For recovery and fault isolation, see the troubleshooting sections in the [Installation Guide](docs/INSTALLATION.md), [Operations Runbook](docs/OPERATIONS-RUNBOOK.md) and [Linux Voice Input guide](docs/LINUX-VOICE.md).
