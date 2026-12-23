# SafeLight Bionic — Bridge Protocol v0.1

**Protocol version:** 0.1  
**Bridge / extension / MCP component version:** 0.2.0  
**Status:** Implemented and tested; the protocol envelope remains at 0.1.

## 1. Purpose

The protocol defines communication between LM Studio Bionic and the SafeLight extension through a local Python HTTP Bridge.

Supported SafeLight commands:

- `safelight.ping`
- `safelight.preview_auto_tone`
- `safelight.apply_auto_tone`
- `safelight.basic.set_adjustments` — manual controls for the BASIC panel only

The Bridge carries commands and structured results only. Photo files are not transmitted through the Bridge.

## 2. Architecture

```text
LM Studio Bionic MCP Client
        ↕ MCP stdio
Python MCP Server
        ↕ HTTP loopback
Python Bionic Bridge
        ↕ HTTP loopback
SafeLight Extension
        ↕ SafeLight API
SafeLight
```

## 3. Command envelope

Each command contains:

- `protocol_version`
- `request_id` (UUID)
- `command`
- `payload`
- `timeout_ms`

Example:

```json
{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "command": "safelight.ping",
  "payload": {},
  "timeout_ms": 10000
}
```

## 4. HTTP endpoints

### `GET /status`

Returns Bridge service status, version and current queue size.

### `POST /v1/commands`

The MCP server submits a command to the Bridge. A valid command is queued and returns HTTP `202 Accepted`.

### `GET /v1/commands/next`

The SafeLight extension polls for the next command.

- `200`: a command is available.
- `204`: no command is waiting.

A retrieved command is marked as delivered.

### `POST /v1/commands/{request_id}/result`

The SafeLight extension posts the command result to the Bridge.

### `GET /v1/commands/{request_id}/result`

The MCP server retrieves the result.

- `200`: result available.
- `202`: command still pending.
- `404`: unknown request ID.
- `410`: command expired.

## 5. Error envelope

```json
{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "ok": false,
  "result": null,
  "error": {
    "code": "COMMAND_FAILED",
    "message": "Description of the error",
    "retryable": false
  }
}
```

## 6. Supported commands

### `safelight.ping`

Payload: `{}`  
Purpose: verify that the SafeLight extension listener is reachable.

### `safelight.preview_auto_tone`

Payload: `{}`  
Purpose: calculate SafeLight Auto Tone values for the current photo selection. The extension creates a temporary preview plan. No adjustments are applied by the preview operation.

Constraints:

- The selection must contain one to ten photographs.
- The selection and relevant edit state must remain unchanged while the preview is calculated.
- The preview includes `exposure`, `contrast`, `highlights`, `shadows`, `whites` and `blacks` values.
- The preview plan has a lifetime of 60 minutes.
- Preview plans are held in the extension's memory and are lost when the extension or SafeLight is restarted.

### `safelight.apply_auto_tone`

Payload: `{"plan_id":"UUID"}`  
Purpose: apply a previously generated and still-valid preview plan.

Before applying, the extension validates the plan ID, its expiry, the current selection and the relevant edit state. If the selection or edit state changed, the operation is rejected and no changes are applied.

The adjustments are saved as non-destructive SafeLight development settings and can be undone through SafeLight's editing history. The original RAW file is not modified by this operation.

### `safelight.basic.set_adjustments`

Payload:

```json
{
  "operation": "set",
  "adjustments": {
    "exposure": 1.0,
    "contrast": 1.5,
    "saturation": 2
  }
}
```

Purpose: set or relatively adjust controls in SafeLight's **BASIC** panel, on the one photograph currently open in the Develop module.

Supported controls: `exposure`, `contrast`, `highlights`, `shadows`, `whites`, `blacks`, `texture`, `clarity`, `dehaze`, `vibrance` and `saturation`.

- `operation: "set"` treats each supplied number as the target value. For example, Exposure +1 sets exposure to +1 EV; Contrast +1.5 sets contrast to 1.5.
- `operation: "adjust"` adds the supplied values to the current values. Use it only when the user explicitly asks to increase or decrease a value by an amount.
- A plus or minus sign by itself means a signed target value, not a relative adjustment.
- Only supplied BASIC controls are changed. White Balance, Detail, Effects, HSL and all other panels are outside this tool's scope.
- Exposure must remain between -5 and +5 EV. The other BASIC parameters must remain between -100 and +100.
- Decimal values are preserved; the command does not round to the slider's UI step.
- The complete request is validated before any values are written and is committed as one undoable SafeLight history step.
- The command acts immediately on the single active Develop photo. It does not change other selected photos.
- An empty adjustment set, unsupported control, non-finite value or out-of-range value is rejected before any parameter is written.

The MCP tool is named `safelight_basic_set_adjustments`.

## 7. Limits and local security

- The HTTP Bridge binds to `127.0.0.1` only.
- The extension uses SafeLight's network API.
- Only explicitly allowed commands are accepted.
- Maximum request body: 64 KiB.
- Maximum pending queue: 10 commands.
- Command timeout: 1,000 to 180,000 ms.
- The Bridge does not access photo files or photo libraries directly.
- Logs must not contain passwords, keys or photo data.
- MCP protocol traffic uses stdout; diagnostic logging uses stderr.
- The command queue is held in memory. Pending commands are lost if the Bridge process restarts.

## 8. Implementation and validation status

Implemented and tested end to end on the ThinkPad P16s Gen 4 with Kubuntu 26.04, SafeLight 3.2.12 and LM Studio Bionic 1.2.6+2:

- Bionic starts the MCP server using stdio and exposes seven tools.
- The MCP server reaches the local Python HTTP Bridge.
- The SafeLight extension polls the Bridge and executes allowed commands.
- Results are returned to Bionic through the Bridge.
- `safelight.ping` works end to end.
- `safelight.preview_auto_tone` returns a temporary preview plan.
- `safelight.apply_auto_tone` applies a valid plan through SafeLight's non-destructive development API.
- `safelight.basic.set_adjustments` sets the BASIC controls on one active Develop photo, preserves decimal values, and supports successive manual value changes.

The BASIC test included a combined Exposure +1, Contrast +1.5 and Saturation +2 request, followed by successive Exposure settings of +4.5, +1.5 and +2.0. Auto Tone apply was also confirmed after the 0.2.0 update.

The 0.1.0 Auto Tone workflow was previously tested on both the ThinkPad and the Dell Inspiron. The new BASIC command has not yet been tested on the Dell.

Not implemented:

- Editing commands outside Auto Tone and the BASIC panel.
- Batch application of manual BASIC adjustments.
- A complete natural-language editing workflow that is independent of model tool-selection behaviour.
- A user-friendly configuration interface.
- General cross-distribution compatibility validation.

The packaged Bridge installer was run successfully on the Dell test system. The updater and rollback logic passed separate isolated tests; a routine update on an existing regular installation has not yet been validated.
