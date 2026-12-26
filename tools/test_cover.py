"""Tests for cover.sh with a stand-in gnatcov (the real tool is optional)."""
import os
import stat
import subprocess
import tempfile
import unittest
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
FAKE_GNATCOV = """#!/bin/sh
echo "$@" >> "$FAKE_CALLS"
if [ "$1" = coverage ]; then
  for a in "$@"; do
    case "$a" in --output-dir=*) dir=${a#--output-dir=};; esac
  done
  cp "$FAKE_XCOV_DIR"/*.xcov "$dir"/
fi
exit "${FAKE_RC:-0}"
"""
FAKE_GPRBUILD = """#!/bin/sh
echo "gprbuild $@" >> "$FAKE_CALLS"
exit 0
"""
FAKE_RUNNER = """#!/bin/sh
echo "runner trace=$GNATCOV_TRACE_FILE" >> "$FAKE_CALLS"
exit "${FAKE_RUNNER_RC:-0}"
"""
def xcov(covered, partial, missed):
    lines = ["       1 .: -- header"]
    number = 2
    for mark, count in (("+", covered), ("!", partial), ("-", missed)):
        for _ in range(count):
            lines.append(f"{number:8d} {mark}:  Statement;")
            number += 1
    return "\n".join(lines) + "\n"
class CoverTests(unittest.TestCase):
    def setUp(self):
        build = ROOT / "obj"
        build.mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=build)
        self.home = Path(self.temp.name)
        self.bin = self.home / "bin"
        self.bin.mkdir()
        self.reports = self.home / "reports"
        self.reports.mkdir()
        self.out = self.home / "out"
    def tearDown(self):
        self.temp.cleanup()
    def install(self, name, text):
        tool = self.bin / name
        tool.write_text(text, encoding="utf-8")
        tool.chmod(tool.stat().st_mode | stat.S_IXUSR)
        return tool
    def install_fakes(self):
        self.install("gnatcov", FAKE_GNATCOV)
        self.install("gprbuild", FAKE_GPRBUILD)
        self.runner = self.install("test_runner", FAKE_RUNNER)
    def report(self, name, covered, partial, missed):
        (self.reports / f"{name}.xcov").write_text(
            xcov(covered, partial, missed), encoding="utf-8")
    def run_cover(self, **extra):
        env = {"HOME": str(self.home), "PATH": f"{self.bin}:/usr/bin:/bin",
               "FAKE_CALLS": str(self.home / "calls"),
               "FAKE_XCOV_DIR": str(self.reports), "TMPDIR": str(self.home),
               "COVER_OUT": str(self.out),
               "COVER_RUNNER": str(self.bin / "test_runner")}
        env.update(extra)
        return subprocess.run(["sh", str(ROOT / "tools/cover.sh")], env=env,
                              capture_output=True, text=True, check=False)
    def calls(self):
        return (self.home / "calls").read_text(encoding="utf-8")
    def test_missing_tool_exits_2(self):
        result = self.run_cover()
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout.strip(), "tool missing: gnatcov")
    def test_report_instruments_runs_and_prints_per_package(self):
        self.install_fakes()
        self.report("math_prime_util-int.ads", 10, 0, 0)
        self.report("math_prime_util-int.adb", 95, 3, 2)
        self.report("math_prime_util-sieve.adb", 100, 0, 0)
        result = self.run_cover()
        self.assertEqual(result.returncode, 0, result.stdout)
        calls = self.calls()
        self.assertIn("instrument", calls)
        self.assertIn("--level=stmt+decision", calls)
        self.assertIn("--src-subdirs=gnatcov-instr", calls)
        self.assertIn("runner trace=", calls)
        self.assertLess(calls.index("instrument"), calls.index("runner trace="))
        self.assertLess(calls.index("runner trace="), calls.index("coverage"))
        # Int: 110 covered, 3 partial, 2 missed of 115 -> statement 98, decision 95.
        self.assertIn("cover: math_prime_util-int statement 98% decision 95%",
                      result.stdout)
        self.assertIn("cover: math_prime_util-sieve statement 100% decision 100%",
                      result.stdout)
        self.assertIn("cover: green", result.stdout)
    def test_statement_below_95_exits_1(self):
        self.install_fakes()
        self.report("math_prime_util-int.adb", 94, 0, 6)
        result = self.run_cover()
        self.assertEqual(result.returncode, 1)
        self.assertIn("statement 94% decision 94% BELOW THRESHOLD", result.stdout)
    def test_decision_below_90_exits_1(self):
        self.install_fakes()
        self.report("math_prime_util-int.adb", 85, 15, 0)
        result = self.run_cover()
        self.assertEqual(result.returncode, 1)
        self.assertIn("statement 100% decision 85% BELOW THRESHOLD", result.stdout)
    def test_exact_thresholds_pass(self):
        self.install_fakes()
        self.report("math_prime_util-int.adb", 90, 5, 5)
        result = self.run_cover()
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("statement 95% decision 90%", result.stdout)
    def test_exempted_lines_are_not_counted(self):
        self.install_fakes()
        text = xcov(100, 0, 0) + "     200 #:  Exempt;\n     201 *:  Exempt;\n"
        (self.reports / "math_prime_util-int.adb.xcov").write_text(text, encoding="utf-8")
        result = self.run_cover()
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertIn("statement 100% decision 100%", result.stdout)
    def test_failed_test_run_exits_1(self):
        self.install_fakes()
        self.report("math_prime_util-int.adb", 100, 0, 0)
        self.assertEqual(self.run_cover(FAKE_RUNNER_RC="1").returncode, 1)
    def test_tool_failure_exits_1(self):
        self.install_fakes()
        self.report("math_prime_util-int.adb", 100, 0, 0)
        self.assertEqual(self.run_cover(FAKE_RC="1").returncode, 1)
if __name__ == "__main__":
    unittest.main()
