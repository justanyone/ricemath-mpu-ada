"""BDD bridge to the offline status checker regression suite."""

import importlib.util
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
SPEC = importlib.util.spec_from_file_location(
    "test_status", Path(__file__).resolve().parent.parent / "tools/test_status.py")
assert SPEC is not None and SPEC.loader is not None
status_tests = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(status_tests)
bdd.scenarios("features/status_check.feature")


def status_workspace():
    case = status_tests.StatusTests(
        "test_check_modes_preserve_input_and_report_diagnostics")
    return case


def run_status_checks(status_case):
    return status_case.run()


def generated_status_workspace():
    return status_tests.StatusTests(
        "test_generated_output_preserves_source_and_checks_freshness")


def status_checks_pass(checked_case):
    assert checked_case.testsRun == 1
    assert checked_case.wasSuccessful(), checked_case.errors + checked_case.failures


# New step: reuse the status suite's isolated inputs and build-directory cleanup.
bdd.given("an isolated status checker workspace", target_fixture="status_case")(
    status_workspace)
# New step: exercise build-copy generation while reusing the status suite runner.
bdd.given("an isolated generated status workspace", target_fixture="status_case")(
    generated_status_workspace)
# New step: reuse the offline unit checks rather than duplicating their inputs.
bdd.when("the status check regression cases run", target_fixture="checked_case")(
    run_status_checks)
# New step: report unittest failures through the BDD scenario result.
bdd.then("consistent, stale and damaged inputs have the expected outcomes")(
    status_checks_pass)
