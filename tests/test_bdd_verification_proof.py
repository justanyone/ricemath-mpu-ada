"""BDD bridge to the proof script tests and the verification record."""
import importlib.util
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
ROOT = Path(__file__).resolve().parent.parent
SPEC = importlib.util.spec_from_file_location(
    "test_prove", ROOT / "tools/test_prove.py")
assert SPEC is not None and SPEC.loader is not None
prove_tests = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(prove_tests)
bdd.scenarios("features/verification_proof.feature")
def record():
    return (ROOT / "docs/verification.md").read_text(encoding="utf-8")
def record_has_discovery(text):
    for command in ("command -v gnatprove gnatcov", "alr -n search gnatprove",
                    "alr -n search gnatcov", "alire/releases", "alire/toolchains"):
        assert command in text
def record_has_exclusions(text):
    assert "## Proof exclusions" in text
def suite():
    return prove_tests
def run_named(names):
    def run(suite_module):
        result = []
        for name in names:
            case = suite_module.ProveTests(name)
            outcome = case.run()
            result.append(outcome)
        return result
    return run
def all_ok(results):
    for outcome in results:
        assert outcome.wasSuccessful(), outcome.errors + outcome.failures
def exit_two(results):
    all_ok(results)
# New steps: the record and the suite are read through the same files the gate uses.
bdd.given("the verification record docs/verification.md", target_fixture="text")(record)
bdd.given("the proof script test suite", target_fixture="suite_module")(suite)
bdd.then("it lists each tool discovery command with its output")(record_has_discovery)
bdd.then("it has a proof exclusions section")(record_has_exclusions)
bdd.when("the proof script runs with a stand-in GNATprove", target_fixture="results")(
    run_named(["test_proved_run_reports_counts_and_uses_level_2",
               "test_unproved_check_exits_1", "test_tool_failure_exits_1"]))
bdd.when("the proof script runs without GNATprove", target_fixture="results")(
    run_named(["test_missing_tool_exits_2"]))
bdd.then("it uses level 2, prints proved and package counts and exits nonzero on an unproved check")(all_ok)
bdd.then("it exits 2 and prints tool missing: gnatprove")(exit_two)
