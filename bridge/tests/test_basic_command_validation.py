import importlib.util
import pathlib
import sys
import unittest
import uuid


BRIDGE_PATH = pathlib.Path(__file__).resolve().parents[1] / "bridge-v0.1.py"
SPEC = importlib.util.spec_from_file_location("safelight_bionic_bridge", BRIDGE_PATH)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError("Could not load the SafeLight Bionic Bridge module.")
BRIDGE = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = BRIDGE
SPEC.loader.exec_module(BRIDGE)


class BasicCommandValidationTests(unittest.TestCase):
    def setUp(self):
        # validate_request only uses its argument; no HTTP server is started.
        self.handler = object.__new__(BRIDGE.BridgeHandler)

    def request(self, operation="set", adjustments=None):
        return {
            "protocol_version": "0.1",
            "request_id": str(uuid.uuid4()),
            "command": "safelight.basic.set_adjustments",
            "payload": {
                "operation": operation,
                "adjustments": {"exposure": 1.0} if adjustments is None else adjustments,
            },
            "timeout_ms": 60000,
        }

    def test_accepts_multiple_basic_values_and_preserves_decimals(self):
        data = self.handler.validate_request(self.request(
            adjustments={"exposure": 1.0, "contrast": 1.5, "saturation": 2.0}
        ))
        self.assertEqual(data["command"], "safelight.basic.set_adjustments")
        self.assertEqual(data["payload"]["adjustments"]["contrast"], 1.5)

    def test_accepts_explicit_relative_adjust_operation(self):
        data = self.handler.validate_request(self.request(
            operation="adjust", adjustments={"exposure": 0.5}
        ))
        self.assertEqual(data["payload"]["operation"], "adjust")

    def test_rejects_parameter_from_another_panel(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(
                adjustments={"temperature": 5200}
            ))
        self.assertEqual(caught.exception.code, "INVALID_ADJUSTMENTS")

    def test_rejects_string_values(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(
                adjustments={"exposure": "+1"}
            ))
        self.assertEqual(caught.exception.code, "INVALID_VALUE")

    def test_rejects_boolean_values(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(
                adjustments={"contrast": True}
            ))
        self.assertEqual(caught.exception.code, "INVALID_VALUE")

    def test_rejects_non_finite_values(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(
                adjustments={"contrast": float("nan")}
            ))
        self.assertEqual(caught.exception.code, "INVALID_VALUE")

    def test_rejects_empty_adjustment_set(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(adjustments={}))
        self.assertEqual(caught.exception.code, "INVALID_ADJUSTMENTS")

    def test_rejects_unknown_operation(self):
        with self.assertRaises(BRIDGE.RequestProblem) as caught:
            self.handler.validate_request(self.request(
                operation="multiply", adjustments={"contrast": 2}
            ))
        self.assertEqual(caught.exception.code, "INVALID_OPERATION")


if __name__ == "__main__":
    unittest.main()
