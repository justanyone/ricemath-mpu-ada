"""Offline regression tests for the optional BDD bridge checker."""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHECKER = ROOT / "tools" / "check_bdd.py"


class CheckBddTests(unittest.TestCase):
    def setUp(self):
        build = ROOT / "obj"
        build.mkdir(exist_ok=True)
        self.temp = tempfile.TemporaryDirectory(dir=build)
        self.tests = Path(self.temp.name) / "tests"
        self.tests.mkdir()
        self.write("bdd_steps.py", "")

    def tearDown(self):
        self.temp.cleanup()

    def write(self, name, source):
        path = self.tests / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(source, encoding="utf-8")

    def check(self):
        return subprocess.run(
            [sys.executable, "-I", str(CHECKER), str(self.tests)],
            capture_output=True, text=True, timeout=5, check=False,
        )

    def test_missing_module_reports_file_and_module(self):
        self.write("test_bdd_example.py", "import absent_bridge\n")
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("test_bdd_example.py", result.stdout)
        self.assertIn("absent_bridge", result.stdout)

    def test_missing_export_reports_file_module_and_name(self):
        self.write("test_bdd_example.py", "from bridge import absent\n")
        self.write("bridge.py", "def present(): pass\n")
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        for name in ("test_bdd_example.py", "bridge", "absent"):
            self.assertIn(name, result.stdout)

    def test_missing_features_report_each_call_form(self):
        self.write("test_bdd_example.py", (
            "from pytest_bdd import scenarios as bind, scenario\n"
            "import pytest_bdd as bdd\n"
            "bind('features/one.feature', 'features/two.feature')\n"
            "@scenario('features/three.feature', 'A scenario')\n"
            "def test_example(): pass\n"
            "bdd.scenarios('features/four.feature')\n"
        ))
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("test_bdd_example.py", result.stdout)
        for name in ("one", "two", "three", "four"):
            self.assertIn(f"features/{name}.feature", result.stdout)
        self.assertNotIn("A scenario", result.stdout)

    def test_valid_bridges_and_reexports_need_no_pytest_import(self):
        self.write("test_bdd_example.py", (
            "import os.path\nfrom pathlib import Path\nimport pytest\n"
            "from pytest_bdd import scenarios\n"
            "from legacy import runner, ROOT, Path\n"
            "scenarios('features/example.feature')\n"
        ))
        self.write("legacy.py", "from bdd_steps import runner, ROOT, Path\n")
        self.write("bdd_steps.py", (
            "from pathlib import Path\nROOT = Path('.')\n"
            "def runner(): pass\n"
        ))
        self.write("features/example.feature", "Feature: example\n")
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("2 files", result.stdout)

    def test_broken_transitive_import_is_reported(self):
        self.write("test_bdd_example.py", "from bridge import runner\n")
        self.write("bridge.py", "from absent import runner\n")
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("bridge.py", result.stdout)
        self.assertIn("absent", result.stdout)

    def test_syntax_error_is_a_fault_without_traceback(self):
        self.write("test_bdd_example.py", "def broken(\n")
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("test_bdd_example.py", result.stdout)
        self.assertIn("syntax", result.stdout.lower())
        self.assertEqual(result.stderr, "")

    def test_function_local_name_is_not_a_module_export(self):
        self.write("test_bdd_example.py", "from bridge import hidden\n")
        self.write("bridge.py", "def outer():\n    hidden = 1\n")
        result = self.check()
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn("has no name 'hidden'", result.stdout)

    def test_circular_local_imports_terminate(self):
        self.write("test_bdd_example.py", "import bridge\n")
        self.write("bridge.py", "import test_bdd_example\n")
        result = self.check()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
