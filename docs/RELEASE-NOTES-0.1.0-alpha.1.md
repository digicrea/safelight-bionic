# SafeLight Bionic 0.1.0-alpha.1

**Release type:** early alpha / proof of concept  
**Extension version:** 0.1.0  
**Bridge version:** 0.1.0

## Included

- SafeLight extension with a Bionic panel in the Develop module.
- Local HTTP Bridge bound to `127.0.0.1:8766`.
- MCP stdio server for LM Studio Bionic.
- Six MCP tools for Bridge status, ping, command submission/result retrieval, Auto Tone preview and Auto Tone apply.
- Auto Tone preview for one to ten selected photographs.
- Explicit apply step using a preview plan ID.
- Non-destructive SafeLight development adjustments.
- Python Bridge installer and systemd user service.

## Validation

The complete Bridge / MCP / SafeLight Auto Tone workflow was tested on:

- Lenovo ThinkPad P16s Gen 4 with Gemma 4 E4B.
- Dell Inspiron 15 3520 with Gemma 4 E2B.

The packaged Bridge installer was run on the Dell using the normal user systemd manager. The Bridge service came online, LM Studio Bionic connected to the MCP server and an Auto Tone preview/apply test completed successfully.

The updater was tested separately in an isolated package test: update from 0.1.0 to 0.1.1 and rollback after a deliberately failed 0.1.2 update. The tests used real Bridge processes and HTTP health checks with a systemctl simulator. A routine update of the regular Dell installation was not part of the validation.

## Known limitations

- Experimental software; interfaces and protocol may change.
- Only ping and Auto Tone operations are implemented.
- The SafeLight extension must be running with its Bridge Listener started.
- Pending Bridge commands are held in memory and are lost on Bridge restart.
- Preview plans are held in extension memory and are lost on extension or SafeLight restart. They expire after 60 minutes.
- The default port is 8766 and is currently fixed in the SafeLight extension.
- Only Kubuntu 26.04 / KDE Plasma with SafeLight 3.2.12 and LM Studio Bionic 1.2.6+2 was tested.
- Voice input is not a supported feature of this alpha on the tested Intel Linux systems.
- The updater is not yet documented as a routine end-user update process.
