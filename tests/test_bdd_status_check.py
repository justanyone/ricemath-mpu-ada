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


def test_status_workspace(request):
    case = status_tests.StatusTests(
        "test_check_modes_preserve_input_and_report_diagnostics")
    case.setUp()
    request.addfinalizer(case.tearDown)
    return case


def test_run_status_checks(status_case):
    status_case.test_check_modes_preserve_input_and_report_diagnostics()
    return status_case


# New step: reuse the status suite's isolated inputs and build-directory cleanup.
bdd.given("an isolated status checker workspace", target_fixture="status_case")(
    test_status_workspace)
# New step: reuse the offline unit checks rather than duplicating their inputs.
bdd.when("the status check regression cases run", target_fixture="checked_case")(
    test_run_status_checks)
# New step: rerun the same assertions to verify repeatable, non-mutating checks.
bdd.then("consistent, stale and damaged inputs have the expected outcomes")(
    test_run_status_checks)
