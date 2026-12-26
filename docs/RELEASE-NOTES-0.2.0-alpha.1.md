# SafeLight Bionic 0.2.0-alpha.1

**Release type:** early alpha  
**Extension version:** 0.2.0  
**Bridge version:** 0.2.0  
**MCP server version:** 0.2.0  
**Protocol envelope:** 0.1 (unchanged)

## Included

- All six MCP tools and the Auto Tone preview/apply workflow from 0.1.0.
- New MCP tool `safelight_basic_set_adjustments`.
- New Bridge command `safelight.basic.set_adjustments`.
- Direct manual editing of the eleven SafeLight BASIC-panel controls: Exposure, Contrast, Highlights, Shadows, Whites, Blacks, Texture, Clarity, Dehaze, Vibrance and Saturation.
- Target-value (`set`) and explicitly relative (`adjust`) operations.
- Decimal-value preservation, range validation and validation of the complete request before writing.
- One undoable SafeLight history entry for the settings supplied in one command.
- No change to the original photo files; edits remain SafeLight's non-destructive develop settings.

## BASIC command behaviour

The tool operates on the one photo currently open in SafeLight's Develop module. It changes only the controls supplied in the request. White Balance, Detail, Effects, HSL, other panels and other selected photographs are outside its scope.

A signed value is a target value. For example, `Exposure +1` sets exposure to +1 EV; it does not add 1 EV to the current value. Relative changes require an explicit request such as `increase Exposure by 1 EV`.

Supported ranges:

- Exposure: -5 to +5 EV.
- Contrast, Highlights, Shadows, Whites, Blacks, Texture, Clarity, Dehaze, Vibrance and Saturation: -100 to +100.

Decimal values are preserved. For example, Contrast 1.5 is passed to SafeLight without rounding to the slider's displayed step.

## Validation performed

The 0.2.0 end-to-end runtime test was performed on the Lenovo ThinkPad P16s Gen 4 (62 GB RAM), running Kubuntu 26.04 / KDE Plasma, SafeLight 3.2.12 and LM Studio Bionic 1.2.6+2 with Gemma 4 E4B.

The following operations completed successfully:

1. The updated MCP server connected and exposed seven tools, including `safelight_basic_set_adjustments`.
2. Auto Tone was applied through the existing preview/apply workflow, confirming that the existing function remained available in 0.2.0.
3. A single BASIC request set Exposure to +1 EV, Contrast to 1.5 and Saturation to 2. Bionic reported one photo changed and one SafeLight history step created.
4. Exposure was then set manually on three successive requests: +4.5, +1.5 and +2.0. The changes were applied correctly in SafeLight.

The first broad natural-language attempt did not cause the model to select the new tool. Calling out `safelight_basic_set_adjustments` explicitly did invoke it successfully. Tool selection therefore still depends on the model and prompt; the MCP tool itself was connected and executed successfully.

The 0.1.0 Bridge, MCP and Auto Tone workflow had previously been tested on both the ThinkPad and the Dell Inspiron 15 3520. The new BASIC-panel command has not yet been tested on the Dell.

GitHub Actions validation also passed for Python syntax, BASIC Bridge command validation tests, extension JavaScript syntax and release manifest versions.

## Additional integration check — 2026-12-23

A further status check was performed using the installed SafeLight Bionic 0.2.0 extension and Bridge on the Lenovo ThinkPad P16s Gen 4.

- The Bionic panel was visible in SafeLight's Develop module.
- The Bridge status endpoint reported version `0.2.0`, `online`, with an empty command queue.
- The SafeLight command listener reported that it was listening, with no pending commands.
- An initial `safelight_ping` returned HTTP 410 with error code `EXPIRED` and message `Command has expired.` (request ID: `8d8fd2f9-988f-4d21-a331-98f8cd4932bf`).
- The Bridge was then found stopped and manually restarted.
- A newly submitted `safelight_ping` returned HTTP 200. The response contained `ok: true`, component `safelight-extension`, status `online`, and `error: null` (request ID: `5d0a8e44-940e-4416-beb7-3673fdbf45c0`).

**Result:** the fresh ping completed a successful request/response check through the Bridge and SafeLight extension after the Bridge restart. The earlier HTTP 410 records an expired command; it is not a successful ping. This check confirms the status path at that moment. It does not establish continuous Bridge uptime or validate every editing command. The cause of the Bridge stopping remains unknown and requires separate lifecycle investigation.

## Known limitations

- Experimental alpha software; compatibility beyond the tested configurations is not established.
- The 0.2.0 BASIC command has been tested end to end on the ThinkPad only.
- Manual BASIC adjustments affect one active Develop photo; batch manual editing is not implemented.
- Controls outside the BASIC panel are not supported by the manual adjustment tool.
- Auto Tone preview plans and pending Bridge commands are held in memory and are lost if the extension or Bridge is restarted.
- During the 0.2.0 test session, the Bridge stopped listening once. Restarting it restored communication. The cause was not identified and is not addressed in this release.
- The regular update procedure for an already installed packaged Bridge has not yet been validated as a routine end-user workflow.
- LM Studio Bionic voice input was not validated on the tested Intel Linux systems.

## Previous release

See [0.1.0-alpha.1](RELEASE-NOTES-0.1.0-alpha.1.md) for the original Auto Tone, Bridge and MCP validation.


## Follow-up practical validation — 2026-12-26

After the earlier component and end-to-end checks, the project maintainer performed a further hands-on test of the integrated application. Several editing instructions were given to LM Studio Bionic for a photograph open in SafeLight. The user reported that the testing was thorough and that the commands worked, confirming the current 0.2.0 integration as a usable working version for the tested ThinkPad setup.

This follow-up confirms practical use of the Bionic-to-SafeLight workflow beyond the earlier individual BASIC and Auto Tone test cases. The exact prompts and per-command parameter values from this additional session were not recorded, so they are not presented here as a reproducible test matrix.

### Troubleshooting consolidated from the integration

- **Bridge online, listener unavailable:** the Bridge HTTP service and the SafeLight extension listener are separate. Both must be running; check the Bridge status and the Bionic panel's listener state independently.
- **HTTP 410 / EXPIRED:** the queued request expired before a result was returned. Submit a new request after checking the Bridge and listener; an expired request is not a successful operation.
- **Bridge stopped:** a manual restart restored service during the earlier integration check. A subsequent fresh ping returned HTTP 200 with `ok: true`. The original cause remains unknown.
- **Tool not selected by the model:** a broad prompt may not cause the model to call the intended MCP tool. Naming `safelight_basic_set_adjustments` explicitly was the established workaround.
- **Fono / KDE Wayland:** local Whisper transcription was confirmed, but the Fono text-injection path and global shortcut needed separate troubleshooting. Fono's `fono toggle` is a recording toggle, not a daemon-start command. The optional details are in [Linux Voice Input](LINUX-VOICE.md).

The project is therefore considered functionally working for the tested 0.2.0 setup. This does not remove the documented alpha limitations, the uninvestigated Bridge lifecycle interruption, or the lack of 0.2.0 BASIC validation on the Dell.
