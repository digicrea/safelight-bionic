# SafeLight Bionic

**A local AI integration for the SafeLight photo editor.**

> **Latest published release: 0.1.0-alpha.1**
> This repository branch is `feature/basic-adjustments-0.2.0` and contains work toward the next alpha. The BASIC-panel command described below is development code, not part of the published 0.1.0-alpha.1 release, and has not yet passed end-to-end testing in SafeLight.
>
> SafeLight Bionic is experimental software under active development. The published 0.1.0 alpha demonstrates a working communication path between LM Studio Bionic and SafeLight, including a non-destructive Auto Tone workflow. It has been tested on two specific Intel-based Linux computers (listed below). Those tests do not establish compatibility with other hardware or software combinations. No compatibility or performance guarantee is made for systems, Linux distributions, SafeLight versions or AI-model configurations that have not been tested. Use this alpha for evaluation and testing, not as a production tool.

## What it does

SafeLight Bionic lets a local AI assistant in LM Studio Bionic send a small set of approved editing commands to SafeLight. SafeLight performs the actual operations through its own extension and API.

The integration has three parts:

- **LM Studio Bionic** provides the local AI assistant and MCP client.
- **The Python Bridge** connects Bionic's MCP tools to a local HTTP command queue.
- **The SafeLight extension** receives commands, calls the SafeLight API and returns results.

The Bridge listens on `127.0.0.1` and does not transfer photo files. The integration sends editing instructions and receives structured results.

## LM Studio Bionic and model selection

LM Studio Bionic is the desktop application that runs the selected local AI model and provides the MCP client used by this integration. SafeLight Bionic connects to it through a custom MCP server entry. This project does not include LM Studio Bionic or an AI model; both are installed and configured separately.

The tested model choices reflect the available memory and the observed behaviour of each computer:

- **ThinkPad P16s Gen 4 — 62 GB RAM:** Gemma 4 E4B. This configuration completed the end-to-end integration test successfully.
- **Dell Inspiron 15 3520 — 16 GB RAM:** Gemma 4 E2B Instruct, GGUF Q4_K_M (approximately 4.41 GB). The larger E4B model made the Dell unresponsive during testing, so the smaller E2B model was selected. It completed the end-to-end test successfully.

These are tested configurations, not universal hardware requirements or a guaranteed memory threshold. Model format, quantization and runtime settings can affect resource use.

## Available operations in the published 0.1.0 alpha

The MCP server exposes six tools:

- `bridge_status` — check the local HTTP Bridge.
- `bridge_submit_ping` — submit a SafeLight ping command.
- `bridge_get_result` — retrieve the result of a submitted command.
- `safelight_ping` — check the SafeLight extension listener end to end.
- `safelight_preview_auto_tone` — calculate Auto Tone suggestions for the current selection.
- `safelight_apply_auto_tone` — apply a previously previewed plan.

Auto Tone supports a selection of one to ten photographs. A preview returns the proposed exposure, contrast, highlights, shadows, whites and blacks settings. It does not change the photographs. Applying requires the preview's plan ID. The plan is valid for 60 minutes and is rejected if the selection or relevant edit state changes after preview.

Changes are stored as SafeLight development settings. They are non-destructive and can be undone through SafeLight's editing history. Original RAW files are not modified by this workflow.


## Development branch: BASIC panel adjustments (0.2.0)

The `feature/basic-adjustments-0.2.0` branch adds a new MCP tool named `safelight_basic_set_adjustments`, explicitly scoped to SafeLight's **BASIC** panel. It is intended to let the user issue direct requests such as:

```text
Exposure +1, Contrast +1.5, Saturation +2
```

The tool supports the eleven BASIC controls only: Exposure, Contrast, Highlights, Shadows, Whites, Blacks, Texture, Clarity, Dehaze, Vibrance and Saturation. It targets the one photograph currently open in Develop; other selected photographs and other panels are not changed. Only supplied controls are changed, and all values in one request are committed as one undoable history step.

Signed values are target values (`Contrast +1.5` means set Contrast to 1.5). Relative changes require an explicit instruction such as `increase Contrast by 1.5`.

**Development status:** code is present on this branch, but the new command still requires end-to-end testing in SafeLight. It is not included in the published 0.1.0-alpha.1 download.
## Tested setup

The first integration was developed and tested on two Intel-based Linux computers:

| System | SafeLight | LM Studio Bionic model | Result |
|---|---|---|---|
| Lenovo ThinkPad P16s Gen 4, 62 GB RAM | 3.2.12 | Gemma 4 E4B | End-to-end Bridge, MCP and Auto Tone test passed |
| Dell Inspiron 15 3520, 16 GB RAM | 3.2.12 | Gemma 4 E2B Instruct (GGUF Q4_K_M) | Packaged Bridge installation, MCP connection and Auto Tone test passed |

The tested environment used Kubuntu 26.04 / KDE Plasma, SafeLight 3.2.12 and LM Studio Bionic 1.2.6+2. Gemma 4 models are not bundled with this project; they must be obtained and configured separately in LM Studio Bionic.

Only the two hardware and software combinations listed above have been tested. Compatibility with other computers, Linux distributions, operating systems, SafeLight versions or AI models is not established, and no guarantee can be given for untested combinations. SafeLight 3.2.12 is the minimum version declared by the extension manifest.

## Installation

See [Installation Guide](docs/INSTALLATION.md). The guide describes the packaged Linux installation. Development instructions for the original isolated ThinkPad test setup are kept separately in the [Operations Runbook](docs/OPERATIONS-RUNBOOK.md).

The Bridge installer creates a dedicated Python environment and a systemd user service. It does not require `sudo`. The SafeLight extension is installed separately into the user's SafeLight plugin directory. Bionic then needs a custom MCP server entry pointing to the installed Bridge paths.

## Known limitations

- The published 0.1.0 alpha supports ping and Auto Tone preview/apply. Manual BASIC-panel control is being developed on `feature/basic-adjustments-0.2.0` and is not yet validated end to end.
- The extension must be open in SafeLight and its **Start Bridge Listener** control must be active before commands can be executed.
- The Bridge queue is held in memory. Pending commands are lost if the Bridge is restarted.
- Preview plans are held in the extension's memory and are lost if the extension or SafeLight is restarted.
- The default Bridge port is `8766`; the SafeLight extension currently uses this port.
- LM Studio Bionic's built-in voice input was not validated on the tested Intel Linux systems and is not a supported feature of this alpha.
- The packaged updater has passed isolated update and rollback tests. Updating an existing regular installation has not yet been validated as part of this alpha's user workflow.
- Installation and operation have been tested on Kubuntu 26.04; other Linux distributions may require additional setup, in particular the Python `venv` module and a working systemd user session.

## Project status

This alpha is a working technical foundation, not a feature-complete application. The immediate development priorities are improving the editing command set, simplifying configuration, expanding compatibility testing and refining installation and update handling.

See the [Bridge Protocol](bridge/bridge-protocol-v0.1.md) for the current command and message specification, and the [documentation index](docs/README.md) for the other project documents.
