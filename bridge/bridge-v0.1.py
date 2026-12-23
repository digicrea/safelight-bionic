from collections import deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit
import json
import logging
import math
import os
import re
import threading
import time
import uuid


HOST = "127.0.0.1"
PORT = int(os.environ.get("SAFELIGHT_BIONIC_BRIDGE_PORT", "8766"))
if not 1 <= PORT <= 65535:
    raise ValueError("SAFELIGHT_BIONIC_BRIDGE_PORT must be between 1 and 65535.")
VERSION = "0.2.0"
PROTOCOL = "0.1"
MAX_BODY = 64 * 1024
MAX_QUEUE = 10
RESULT_RETENTION = 300


logging.basicConfig(
    level=logging.INFO,
    format="[Bridge] %(asctime)s %(levelname)s %(message)s"
)


class RequestProblem(Exception):
    def __init__(self, status, code, message):
        super().__init__(message)
        self.status = status
        self.code = code
        self.message = message


class BridgeStore:
    def __init__(self):
        self.lock = threading.Lock()
        self.commands = {}
        self.waiting = deque()

    def cleanup(self):
        now = time.monotonic()

        for request_id, item in list(self.commands.items()):
            if item["status"] in ("queued", "delivered"):
                if now >= item["deadline"]:
                    item["status"] = "expired"
                    item["finished_at"] = now

            elif item["status"] in ("completed", "expired"):
                if now - item["finished_at"] > RESULT_RETENTION:
                    del self.commands[request_id]

    def submit(self, request):
        with self.lock:
            self.cleanup()
            request_id = request["request_id"]

            if request_id in self.commands:
                raise RequestProblem(
                    409, "DUPLICATE_ID",
                    "Request ID already exists."
                )

            queued = sum(
                item["status"] == "queued"
                for item in self.commands.values()
            )

            if queued >= MAX_QUEUE:
                raise RequestProblem(
                    429, "QUEUE_FULL",
                    "Command queue is full."
                )

            now = time.monotonic()

            self.commands[request_id] = {
                "request": request,
                "status": "queued",
                "deadline": now + request["timeout_ms"] / 1000,
                "finished_at": None,
                "response": None
            }

            self.waiting.append(request_id)

    def next_command(self):
        with self.lock:
            self.cleanup()

            while self.waiting:
                request_id = self.waiting.popleft()
                item = self.commands.get(request_id)

                if item and item["status"] == "queued":
                    item["status"] = "delivered"
                    return item["request"]

            return None

    def save_result(self, response):
        with self.lock:
            self.cleanup()
            request_id = response["request_id"]
            item = self.commands.get(request_id)

            if item is None:
                raise RequestProblem(
                    404, "UNKNOWN_ID", "Unknown request ID."
                )

            if item["status"] == "expired":
                raise RequestProblem(
                    410, "EXPIRED", "Command has expired."
                )

            if item["status"] != "delivered":
                raise RequestProblem(
                    409, "INVALID_STATE",
                    "Command has not been delivered."
                )

            item["status"] = "completed"
            item["response"] = response
            item["finished_at"] = time.monotonic()

    def get_result(self, request_id):
        with self.lock:
            self.cleanup()
            item = self.commands.get(request_id)

            if item is None:
                return "unknown", None

            if item["status"] == "expired":
                return "expired", None

            if item["status"] == "completed":
                return "completed", item["response"]

            return "pending", None

    def queue_size(self):
        with self.lock:
            self.cleanup()
            return sum(
                item["status"] == "queued"
                for item in self.commands.values()
            )


STORE = BridgeStore()


class BridgeHandler(BaseHTTPRequestHandler):
    server_version = "SafeLightBionicBridge/0.2.0"
    sys_version = ""

    def send_json(self, status, payload):
        data = json.dumps(payload).encode("utf-8")

        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def send_empty(self, status):
        self.send_response(status)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def read_json(self):
        length = self.headers.get("Content-Length")

        if length is None:
            raise RequestProblem(
                411, "LENGTH_REQUIRED",
                "Content-Length is required."
            )

        try:
            length = int(length)
        except ValueError:
            raise RequestProblem(
                400, "INVALID_LENGTH",
                "Invalid Content-Length."
            )

        if length < 0:
            raise RequestProblem(
                400, "INVALID_LENGTH",
                "Invalid Content-Length."
            )

        if length > MAX_BODY:
            raise RequestProblem(
                413, "BODY_TOO_LARGE",
                "Maximum body size is 64 KiB."
            )

        if self.headers.get_content_type() != "application/json":
            raise RequestProblem(
                415, "INVALID_CONTENT_TYPE",
                "Expected application/json."
            )

        try:
            data = json.loads(self.rfile.read(length))
        except (json.JSONDecodeError, UnicodeDecodeError):
            raise RequestProblem(
                400, "INVALID_JSON",
                "Request body is not valid JSON."
            )

        if not isinstance(data, dict):
            raise RequestProblem(
                400, "INVALID_OBJECT",
                "Expected a JSON object."
            )

        return data

    def validate_request(self, data):
        if data.get("protocol_version") != PROTOCOL:
            raise RequestProblem(
                400, "INVALID_PROTOCOL",
                "Unsupported protocol version."
            )

        try:
            request_id = str(uuid.UUID(data.get("request_id", "")))
        except (ValueError, TypeError, AttributeError):
            raise RequestProblem(
                400, "INVALID_ID",
                "A valid UUID is required."
            )

        command = data.get("command")
        allowed_commands = {
            "safelight.ping",
            "safelight.preview_auto_tone",
            "safelight.apply_auto_tone",
            "safelight.basic.set_adjustments"
        }

        if command not in allowed_commands:
            raise RequestProblem(
                422, "UNKNOWN_COMMAND",
                "Unsupported SafeLight command."
            )

        payload = data.get("payload")

        if not isinstance(payload, dict):
            raise RequestProblem(
                400, "INVALID_PAYLOAD",
                "Payload must be a JSON object."
            )

        if command in {
            "safelight.ping",
            "safelight.preview_auto_tone"
        }:
            if payload != {}:
                raise RequestProblem(
                    400, "INVALID_PAYLOAD",
                    f"{command} requires an empty payload."
                )

        elif command == "safelight.basic.set_adjustments":
            if set(payload) != {"operation", "adjustments"}:
                raise RequestProblem(
                    400, "INVALID_PAYLOAD",
                    "BASIC adjustments require operation and adjustments."
                )

            operation = payload.get("operation")
            if not isinstance(operation, str) or operation not in {"set", "adjust"}:
                raise RequestProblem(
                    400, "INVALID_OPERATION",
                    "Operation must be 'set' or 'adjust'."
                )

            adjustments = payload.get("adjustments")
            allowed_parameters = {
                "exposure", "contrast", "highlights", "shadows", "whites",
                "blacks", "texture", "clarity", "dehaze", "vibrance",
                "saturation"
            }
            if (
                not isinstance(adjustments, dict)
                or not 1 <= len(adjustments) <= 11
                or not set(adjustments).issubset(allowed_parameters)
            ):
                raise RequestProblem(
                    400, "INVALID_ADJUSTMENTS",
                    "Provide one or more supported BASIC parameter values."
                )

            for key, value in adjustments.items():
                if (
                    isinstance(value, bool)
                    or not isinstance(value, (int, float))
                    or not math.isfinite(value)
                ):
                    raise RequestProblem(
                        400, "INVALID_VALUE",
                        f"{key} must be a finite number."
                    )

            payload = {
                "operation": operation,
                "adjustments": adjustments
            }

        elif command == "safelight.apply_auto_tone":
            if set(payload) != {"plan_id"}:
                raise RequestProblem(
                    400, "INVALID_PAYLOAD",
                    "apply_auto_tone requires exactly one plan_id."
                )

            try:
                payload = {
                    "plan_id": str(uuid.UUID(payload["plan_id"]))
                }
            except (ValueError, TypeError, AttributeError):
                raise RequestProblem(
                    400, "INVALID_PLAN_ID",
                    "A valid plan UUID is required."
                )

        timeout = data.get("timeout_ms")

        if (
            isinstance(timeout, bool)
            or not isinstance(timeout, int)
            or not 1000 <= timeout <= 180000
        ):
            raise RequestProblem(
                400, "INVALID_TIMEOUT",
                "Timeout must be between 1000 and 180000 ms."
            )

        return {
            "protocol_version": PROTOCOL,
            "request_id": request_id,
            "command": command,
            "payload": payload,
            "timeout_ms": timeout
        }

    def validate_result(self, data, path_id):
        if data.get("protocol_version") != PROTOCOL:
            raise RequestProblem(
                400, "INVALID_PROTOCOL",
                "Unsupported protocol version."
            )

        try:
            request_id = str(uuid.UUID(data.get("request_id", "")))
        except (ValueError, TypeError, AttributeError):
            raise RequestProblem(
                400, "INVALID_ID",
                "A valid UUID is required."
            )

        if request_id != path_id:
            raise RequestProblem(
                400, "ID_MISMATCH",
                "Request ID does not match URL."
            )

        if not isinstance(data.get("ok"), bool):
            raise RequestProblem(
                400, "INVALID_RESULT",
                "Field 'ok' must be boolean."
            )

        if data["ok"]:
            if not isinstance(data.get("result"), dict):
                raise RequestProblem(
                    400, "INVALID_RESULT",
                    "Successful result must be an object."
                )

            if data.get("error") is not None:
                raise RequestProblem(
                    400, "INVALID_RESULT",
                    "Successful result cannot contain an error."
                )
        else:
            error = data.get("error")

            if (
                data.get("result") is not None
                or not isinstance(error, dict)
                or not isinstance(error.get("code"), str)
                or not isinstance(error.get("message"), str)
                or not isinstance(error.get("retryable"), bool)
            ):
                raise RequestProblem(
                    400, "INVALID_ERROR",
                    "Invalid structured error."
                )

        return {
            "protocol_version": PROTOCOL,
            "request_id": request_id,
            "ok": data["ok"],
            "result": data.get("result"),
            "error": data.get("error")
        }

    def handle_problem(self, problem):
        self.send_json(problem.status, {
            "error": {
                "code": problem.code,
                "message": problem.message
            }
        })

    def do_GET(self):
        path = urlsplit(self.path).path

        try:
            if path == "/status":
                self.send_json(200, {
                    "service": "Bionic Bridge",
                    "status": "online",
                    "version": VERSION,
                    "queue_size": STORE.queue_size()
                })
                return

            if path == "/v1/commands/next":
                command = STORE.next_command()

                if command is None:
                    self.send_empty(204)
                else:
                    self.send_json(200, command)
                return

            match = re.fullmatch(
                r"/v1/commands/([^/]+)/result", path
            )

            if match:
                try:
                    request_id = str(uuid.UUID(match.group(1)))
                except ValueError:
                    raise RequestProblem(
                        400, "INVALID_ID",
                        "Invalid request ID."
                    )

                status, response = STORE.get_result(request_id)

                if status == "completed":
                    self.send_json(200, response)

                elif status == "pending":
                    self.send_json(202, {
                        "protocol_version": PROTOCOL,
                        "request_id": request_id,
                        "status": "pending"
                    })

                elif status == "expired":
                    self.send_json(410, {
                        "error": {
                            "code": "EXPIRED",
                            "message": "Command has expired."
                        }
                    })

                else:
                    self.send_json(404, {
                        "error": {
                            "code": "UNKNOWN_ID",
                            "message": "Unknown request ID."
                        }
                    })
                return

            self.send_json(404, {
                "error": {"code": "NOT_FOUND"}
            })

        except RequestProblem as problem:
            self.handle_problem(problem)

        except Exception:
            logging.exception("GET request failed")
            self.send_json(500, {
                "error": {"code": "INTERNAL_ERROR"}
            })

    def do_POST(self):
        path = urlsplit(self.path).path

        try:
            data = self.read_json()

            if path == "/v1/commands":
                request = self.validate_request(data)
                STORE.submit(request)

                self.send_json(202, {
                    "protocol_version": PROTOCOL,
                    "request_id": request["request_id"],
                    "status": "queued"
                })
                return

            match = re.fullmatch(
                r"/v1/commands/([^/]+)/result", path
            )

            if match:
                try:
                    path_id = str(uuid.UUID(match.group(1)))
                except ValueError:
                    raise RequestProblem(
                        400, "INVALID_ID",
                        "Invalid request ID."
                    )

                response = self.validate_result(data, path_id)
                STORE.save_result(response)

                self.send_json(200, {
                    "protocol_version": PROTOCOL,
                    "request_id": path_id,
                    "status": "completed"
                })
                return

            self.send_json(404, {
                "error": {"code": "NOT_FOUND"}
            })

        except RequestProblem as problem:
            self.handle_problem(problem)

        except Exception:
            logging.exception("POST request failed")
            self.send_json(500, {
                "error": {"code": "INTERNAL_ERROR"}
            })

    def log_message(self, fmt, *args):
        logging.info(
            "%s - %s",
            self.client_address[0],
            fmt % args
        )


class BridgeHTTPServer(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = True


if __name__ == "__main__":
    server = BridgeHTTPServer((HOST, PORT), BridgeHandler)

    logging.info(
        "Bionic Bridge v%s listening on %s:%s",
        VERSION, HOST, PORT
    )
    logging.info("Allowed commands: ping, Auto Tone preview/apply, BASIC adjustments")

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        logging.info("Bridge server stopping.")
    finally:
        server.server_close()
