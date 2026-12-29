"""Unit tests for the Python-to-Bash engine interface."""

import subprocess
import unittest
from unittest.mock import patch

from app.core import engine


class EngineTests(unittest.TestCase):
    def setUp(self):
        self.client = engine.Engine()

    @patch("app.core.engine.subprocess.run")
    def test_run_passes_arguments_without_shell(self, run):
        run.return_value = subprocess.CompletedProcess(
            args=[], returncode=0, stdout="CPU report\n", stderr=""
        )
        result = self.client.run("cpu")
        self.assertEqual(result, "CPU report")
        args, kwargs = run.call_args
        self.assertEqual(args[0][0], "bash")
        self.assertEqual(args[0][-1], "cpu")
        self.assertFalse(kwargs.get("shell", False))
        self.assertEqual(kwargs["input"], None)

    @patch("app.core.engine.subprocess.run")
    def test_run_raises_on_nonzero_exit(self, run):
        run.return_value = subprocess.CompletedProcess(
            args=[], returncode=2, stdout="", stderr="permission denied"
        )
        with self.assertRaisesRegex(engine.EngineError, "permission denied"):
            self.client.run("cpu")

    @patch("app.core.engine.subprocess.run")
    @patch("app.core.engine.which", return_value="/usr/bin/sensors")
    def test_system_tool_uses_argument_list(self, which, run):
        run.return_value = subprocess.CompletedProcess(
            args=[], returncode=0, stdout="CPU temperature: 45 C", stderr=""
        )
        result = self.client.run_system_tool("sensors")
        self.assertIn("45 C", result)
        self.assertEqual(run.call_args.args[0], ["sensors"])

    @patch("app.core.engine.which", return_value=None)
    def test_missing_system_tool_is_reported(self, which):
        self.assertEqual(
            self.client.run_system_tool("sensors"),
            "sensors is not installed.",
        )


if __name__ == "__main__":
    unittest.main()
