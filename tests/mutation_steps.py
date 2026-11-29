"""Shared pytest-bdd steps of the three mutation features.

The test modules load this module with pytest_plugins: pytest-bdd 8 does not carry a
step to a module that only imports the step function.
"""

import importlib.util
from pathlib import Path
import sys
import time
import unittest

from pytest_bdd import given, then


# Justification: share the dependency-free checks with all mutation features.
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


# Justification: apply the same observable success and duration bound to all checks.
@then("the mutation checks pass within one minute")
def checks_pass(mutation_result):
    success, duration, details = mutation_result
    assert success, details
    assert duration < 60, duration
