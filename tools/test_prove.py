"""Tests for prove.sh with a stand-in gnatprove (the real tool is optional)."""

import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FAKE = """#!/bin/sh
echo "$@" > "$FAKE_ARGS"
echo "math_prime_util-int.adb:10:11: info: overflow check proved"
echo "math_prime_util-int.adb:11:11: info: range check proved"
[ -n "$FAKE_UNPROVED" ] && echo "math_prime_util-int.adb:12:11: medium: overflow check might fail"
exit "${FAKE_RC:-0}"
"""


class ProveTests(unittest.TestCase):
    def setUp(self):
        build = ROOT / "obj"
        build.mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=build)
        self.home = Path(self.temp.name)
        self.bin = self.home / "bin"
        self.bin.mkdir()

    def tearDown(self):
        self.temp.cleanup()

    def install_fake(self):
        tool = self.bin / "gnatprove"
        tool.write_text(FAKE, encoding="utf-8")
        tool.chmod(tool.stat().st_mode | stat.S_IXUSR)

    def run_prove(self, **extra):
        env = {"HOME": str(self.home), "PATH": f"{self.bin}:/usr/bin:/bin",
               "FAKE_ARGS": str(self.home / "args"), "TMPDIR": str(self.home)}
        env.update(extra)
        return subprocess.run(["sh", str(ROOT / "tools/prove.sh")], env=env,
                              capture_output=True, text=True, check=False)

    def test_missing_tool_exits_2(self):
        result = self.run_prove()
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout.strip(), "tool missing: gnatprove")

    def test_proved_run_reports_counts_and_uses_level_2(self):
        self.install_fake()
        result = self.run_prove()
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("prove: proved checks: 2", result.stdout)
        self.assertIn("prove: unproved checks: 0", result.stdout)
        self.assertRegex(result.stdout, r"prove: packages: [1-9]\d*")
        args = (self.home / "args").read_text(encoding="utf-8")
        self.assertIn("--level=2", args)
        self.assertIn("math_prime_util-int.ads", args)

    def test_unproved_check_exits_1(self):
        self.install_fake()
        result = self.run_prove(FAKE_UNPROVED="1")
        self.assertEqual(result.returncode, 1)
        self.assertIn("prove: unproved checks: 1", result.stdout)

    def test_tool_failure_exits_1(self):
        self.install_fake()
        self.assertEqual(self.run_prove(FAKE_RC="1").returncode, 1)


if __name__ == "__main__":
    unittest.main()
