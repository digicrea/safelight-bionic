import json
import logging
import os
import urllib.error
import urllib.request
import uuid
import time
from urllib.parse import urlunsplit

from mcp.server import MCPServer


BRIDGE_PORT = int(os.environ.get("SAFELIGHT_BIONIC_BRIDGE_PORT", "8766"))
if not 1 <= BRIDGE_PORT <= 65535:
    raise ValueError("SAFELIGHT_BIONIC_BRIDGE_PORT must be between 1 and 65535.")
HOST = f"127.0.0.1:{BRIDGE_PORT}"
PROTOCOL = "0.1"

mcp = MCPServer(
    "SafeLight Bionic Bridge",
    version="0.1.0",
    instructions=(
        "Interface to SafeLight through the local Bionic Bridge. "
        "Preview Auto Tone before applying it. Applying requires "
        "the plan ID returned by the preview."
    )
)


def bridge_request(method, path, payload=None):
    url = urlunsplit(("http", HOST, path, "", ""))
    body = None
    headers = {}

    if payload is not None:
        body = json.dumps(payload).encode("utf-8")
        headers["Content-Type"] = "application/json"

    request = urllib.request.Request(
        url,
        data=body,
        headers=headers,
        method=method
    )

    try:
        with urllib.request.urlopen(request, timeout=5) as response:
            status = response.status
            raw = response.read()

    except urllib.error.HTTPError as error:
        status = error.code
        raw = error.read()

    except urllib.error.URLError as error:
        raise RuntimeError(
            f"Bridge connection failed: {error.reason}"
        ) from error

    data = json.loads(raw) if raw else None
    return status, data


def validate_timeout(timeout_ms):
    if (
        isinstance(timeout_ms, bool)
        or not isinstance(timeout_ms, int)
        or not 1000 <= timeout_ms <= 180000
    ):
        raise ValueError(
            "Timeout must be between 1000 and 180000 ms."
        )


def run_command(command_name, payload, timeout_ms):
    validate_timeout(timeout_ms)

    request_id = str(uuid.uuid4())

    command = {
        "protocol_version": PROTOCOL,
        "request_id": request_id,
        "command": command_name,
        "payload": payload,
        "timeout_ms": timeout_ms
    }

    status, data = bridge_request(
        "POST",
        "/v1/commands",
        command
    )

    if status != 202:
        return json.dumps({
            "http_status": status,
            "request_id": request_id,
            "response": data
        })

    deadline = time.monotonic() + timeout_ms / 1000 + 1.0

    while time.monotonic() < deadline:
        status, data = bridge_request(
            "GET",
            f"/v1/commands/{request_id}/result"
        )

        if status == 200:
            if (
                not isinstance(data, dict)
                or data.get("request_id") != request_id
            ):
                raise RuntimeError(
                    "Invalid Bridge result received."
                )

            return json.dumps({
                "http_status": status,
                "request_id": request_id,
                "response": data
            })

        if status == 202:
            time.sleep(0.2)
            continue

        return json.dumps({
            "http_status": status,
            "request_id": request_id,
            "response": data
        })

    return json.dumps({
        "http_status": 408,
        "request_id": request_id,
        "error": {
            "code": "CLIENT_TIMEOUT",
            "message": "SafeLight did not respond in time.",
            "retryable": True
        }
    })


@mcp.tool()
def bridge_status() -> str:
    """Check the status of the local Bionic HTTP Bridge."""
    status, data = bridge_request("GET", "/status")

    return json.dumps({
        "http_status": status,
        "response": data
    })


@mcp.tool()
def bridge_submit_ping(timeout_ms: int = 10000) -> str:
    """Submit a safelight.ping command without waiting for its result."""
    validate_timeout(timeout_ms)

    request_id = str(uuid.uuid4())

    command = {
        "protocol_version": PROTOCOL,
        "request_id": request_id,
        "command": "safelight.ping",
        "payload": {},
        "timeout_ms": timeout_ms
    }

    status, data = bridge_request(
        "POST",
        "/v1/commands",
        command
    )

    return json.dumps({
        "http_status": status,
        "request_id": request_id,
        "response": data
    })


@mcp.tool()
def bridge_get_result(request_id: str) -> str:
    """Retrieve the result of a previously submitted Bridge command."""
    try:
        request_id = str(uuid.UUID(request_id))
    except (ValueError, TypeError, AttributeError) as error:
        raise ValueError("A valid UUID is required.") from error

    status, data = bridge_request(
        "GET",
        f"/v1/commands/{request_id}/result"
    )

    return json.dumps({
        "http_status": status,
        "response": data
    })


@mcp.tool()
def safelight_ping(timeout_ms: int = 10000) -> str:
    """Send a ping to SafeLight and wait for its response."""
    return run_command("safelight.ping", {}, timeout_ms)


@mcp.tool()
def safelight_preview_auto_tone(timeout_ms: int = 180000) -> str:
    """
    Ask SafeLight to analyse the currently selected photos with Auto Tone.
    Returns a preview plan. This does not apply or save any adjustments.
    """
    return run_command(
        "safelight.preview_auto_tone",
        {},
        timeout_ms
    )


@mcp.tool()
def safelight_apply_auto_tone(
    plan_id: str,
    timeout_ms: int = 30000
) -> str:
    """
    Apply a previously previewed Auto Tone plan.
    The plan ID must come from safelight_preview_auto_tone.
    """
    try:
        plan_id = str(uuid.UUID(plan_id))
    except (ValueError, TypeError, AttributeError) as error:
        raise ValueError("A valid preview plan UUID is required.") from error

    return run_command(
        "safelight.apply_auto_tone",
        {"plan_id": plan_id},
        timeout_ms
    )


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    mcp.run()
