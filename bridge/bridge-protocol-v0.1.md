# SafeLight Bionic — Bridge Protocol v0.1

**Protocol version:** 0.1
**Bridge / extension version:** 0.1.0
**Status:** Implemented for the first experimental alpha

## 1. Purpose

The protocol defines communication between LM Studio Bionic and the SafeLight extension through a local Python HTTP Bridge.

Supported SafeLight commands:

- `safelight.ping`
- `safelight.preview_auto_tone`
- `safelight.apply_auto_tone`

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

Successful result example:

```json
{
  "protocol_version": "0.1",
  "request_id": "UUID",
  "ok": true,
  "result": {
    "component": "safelight-extension",
    "status": "online"
  },
  "error": null
}
```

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

## 8. Current implementation status

Implemented and tested end to end:

- Bionic starts the MCP server using stdio.
- The MCP server reaches the local Python HTTP Bridge.
- The SafeLight extension polls the Bridge and executes allowed commands.
- Results are returned to Bionic through the Bridge.
- `safelight.ping` works end to end.
- `safelight.preview_auto_tone` returns a temporary preview plan.
- `safelight.apply_auto_tone` applies a valid plan through SafeLight's non-destructive development API.

The packaged Bridge installer was run successfully on the Dell test system. The updater and rollback logic passed separate isolated tests; a routine update on the regular Dell installation has not yet been validated.

Not yet implemented:

- Editing commands beyond Auto Tone.
- A complete natural-language editing workflow.
- A user-friendly configuration interface.
- General cross-distribution compatibility validation.

**Milestone:** local MCP-to-SafeLight communication and the Auto Tone preview/apply workflow have been demonstrated on both the ThinkPad and the Dell test systems.
