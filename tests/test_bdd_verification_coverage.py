"""BDD bridge to the coverage script tests and the verification record."""
import importlib.util
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
SPEC = importlib.util.spec_from_file_location(
    "test_cover", ROOT / "tools/test_cover.py")
assert SPEC is not None and SPEC.loader is not None
cover_tests = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(cover_tests)
bdd.scenarios("features/verification_coverage.feature")
def suite():
    return cover_tests
def run_named(names):
    def run(suite_module):
        result = []
        for name in names:
            case = suite_module.CoverTests(name)
            result.append(case.run())
        return result
    return run
def all_ok(results):
    for outcome in results:
        assert outcome.wasSuccessful(), outcome.errors + outcome.failures
def record_has_disposition_rules():
    text = (ROOT / "docs/verification.md").read_text(encoding="utf-8")
    assert "## Coverage measurements" in text
    assert "separate test task" in text
    assert "Exempt_On" in text
bdd.given("the coverage script test suite", target_fixture="suite_module")(suite)
bdd.when("the coverage script runs with a stand-in GNATcoverage", target_fixture="results")(
    run_named(["test_report_instruments_runs_and_prints_per_package"]))
bdd.when("the coverage script sees a package below a threshold", target_fixture="results")(
    run_named(["test_statement_below_95_exits_1", "test_decision_below_90_exits_1"]))
bdd.when("the coverage script sees packages at or above both thresholds", target_fixture="results")(
    run_named(["test_exact_thresholds_pass", "test_exempted_lines_are_not_counted"]))
bdd.when("the coverage script runs without GNATcoverage", target_fixture="results")(
    run_named(["test_missing_tool_exits_2"]))
bdd.then("it instruments, runs the instrumented tests and prints statement and decision coverage per package")(all_ok)
bdd.then("it exits nonzero for statement below 95 percent or decision below 90 percent")(all_ok)
bdd.then("it exits zero")(all_ok)
bdd.then("it exits 2 and prints tool missing: gnatcov")(all_ok)
bdd.then("the verification record docs/verification.md lists the coverage disposition rules")(
    record_has_disposition_rules)
