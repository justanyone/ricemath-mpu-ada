"""BDD bridge to dependency-free mutation checks; never builds the library."""

import importlib.util
from pathlib import Path
import subprocess
import sys
import time
import unittest

from pytest_bdd import given, scenarios, then, when

scenarios("features/mutation_finder.feature")


# Justification: share the dependency-free checks with both mutation features.
@given("the isolated mutation checks", target_fixture="mutation_checks")
def mutation_checks():
    sys.dont_write_bytecode = True
    path = Path(__file__).resolve().parents[1] / "tools" / "test_mutate.py"
    spec = importlib.util.spec_from_file_location("test_mutate", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def run_checks(module, names):
    start = time.monotonic()
    suite = unittest.TestSuite(unittest.defaultTestLoader.loadTestsFromName(
        name, module) for name in names)
    result = unittest.TestResult()
    suite.run(result)
    return result.wasSuccessful(), time.monotonic() - start, result.errors + result.failures


# Justification: expose every lexical edge case through the planned scenario.
@when("the finder edge-case checks run", target_fixture="mutation_result")
def finder_checks(mutation_checks):
    return run_checks(mutation_checks, ["FinderTests"])


# Justification: verify isolated-mode invocation without a compiler or dependencies.
@when("the isolated mutation script runs", target_fixture="mutation_result")
def isolated_script(mutation_checks):
    start = time.monotonic()
    result = subprocess.run([sys.executable, "-I", mutation_checks.__file__],
                            capture_output=True, text=True, timeout=59)
    return result.returncode == 0, time.monotonic() - start, result.stdout + result.stderr


# Justification: apply the same observable success and duration bound to all checks.
@then("the mutation checks pass within one minute")
def checks_pass(mutation_result):
    success, duration, details = mutation_result
    assert success, details
    assert duration < 60, duration
