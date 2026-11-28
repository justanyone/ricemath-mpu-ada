"""BDD bridge to checked Ada certificate status tests; build tests/ first."""

import subprocess
from pathlib import Path

import pytest

# The optional Python bridge needs pytest-bdd; the Ada suite runs independently.
bdd = pytest.importorskip("pytest_bdd", reason="BDD bridge requires pytest-bdd")
bdd.scenarios("features/proving_status.feature")
ROOT = Path(__file__).resolve().parents[1]


def proving_runner():
    runner = ROOT / "tests/bin/proving_runner"
    assert runner.is_file(), "Build proving_runner.adb through Alire first"
    return runner


def run_proving(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner)],
        cwd=ROOT / "tests", capture_output=True, text=True, timeout=59,
        check=False,
    )


def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   5" in output, output
    assert "Successful Tests:  5" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output


# Justification: existing runner helpers refer to removed modules; locate this suite.
bdd.given("the checked proving status runner", target_fixture="runner")(
    proving_runner
)
# Justification: execute the checked certificate suite with a one-minute bound.
bdd.when("the certificate status suite runs", target_fixture="completed")(
    run_proving
)
# Justification: each scenario is enforced by assertions in the same Ada suite.
for step in (
    "both public verification APIs compile and pass",
    "Small and BLS5 proofs and invalid certificates are classified",
    "all 669 generated prime certificates are proven",
):
    bdd.then(step)(assert_passed)
