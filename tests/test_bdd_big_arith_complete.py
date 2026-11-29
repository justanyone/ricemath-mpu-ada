"""BDD bridge to the checked Ada complete Big.Arith suite and foundation steps.

Install tests/requirements.txt in the Python environment used for both pytest
and Pyright (pass its interpreter with --pythonpath).
"""

import re
import subprocess

import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when

scenarios("features/big_arith_complete.feature")
# Justification: register the existing foundation Given steps without duplicating them.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)

# Justification: reuse the foundation runner with this family's name filter.
def run_complete(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big complete"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=60, check=False,
    )

when("the Big complete suite runs", target_fixture="completed")(run_complete)

# Justification: the complete suite has exactly five checked Ada routines.
def assert_complete(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   5" in output, output
    assert "Successful Tests:  5" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output

# Justification: the Ada routines check the API, contracts, fixtures and edges.
for step in (
    "all 163 root rows and exact-power edges pass",
    "all 231 logarithm and power rows and edges pass",
    "all 46 valuation and combinatorics rows and edges pass",
):
    then(step)(assert_complete)

# Justification: the source check names every function of the completed API.
@then("all 20 Big.Arith functions are present and contract errors are raised")
def api(completed):
    assert_complete(completed)
    spec = (foundation.ROOT / "src/math_prime_util-big-arith.ads").read_text()
    for name in ("Big_Power", "Gcd", "Lcm", "Gcdext", "Addmod", "Mulmod", "Powmod",
                 "Invmod", "Divmod", "Jacobi", "Kronecker", "Is_Square",
                 "Sqrtint", "Rootint", "Logint", "Is_Power",
                 "Is_Power_Exp", "Valuation", "Factorial", "Binomial"):
        assert re.search(rf"^   function {name} \(", spec, re.M), name

# Justification: the helper test is registered in the existing power edge routine.
@then("Big_Power is checked against repeated multiplication from zero through exponent eight")
def big_power_test(completed):
    output = assert_complete(completed)
    assert "OK Big complete : logarithm and power edges" in output, output

# Justification: one aggregate line proves every row was visited and none skipped.
@then("exactly 769 arithmetic rows are replayed without skips")
def accounting(completed):
    output = assert_complete(completed)
    assert "replay big-arith-all replayed=769 skipped=0" in output

# Justification: the suite timeout above bounds the runner; helpers stay active.
@then("the complete suite and helper tests pass within one minute")
def integration(completed, runner):
    assert_complete(completed)
    foundation.accounting(foundation.run_foundation(runner))

# Justification: added lines of the working diff must not hide any warning.
@then("no compiler warning suppression is added")
def no_suppression():
    diff = subprocess.run(
        ["git", "diff", "HEAD", "--", "src", "tests/src"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=10,
        check=True,
    ).stdout
    added = [line for line in diff.splitlines() if line.startswith("+")]
    assert not [line for line in added
                if re.search(r"pragma (Unreferenced|Warnings|Suppress)", line)]

# Justification: restrict the existing dependency inspection to the backend files.
def complete_backend():
    return subprocess.run(
        ["rg", "-n", "-i", "gmp", "src/math_prime_util-big-arith.ads",
         "src/math_prime_util-big-arith.adb", "alire.toml", "tests/alire.toml"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5, check=False,
    )

when("the complete backend scope is inspected", target_fixture="backend")(complete_backend)

# Justification: reuse manifest protection and standard-backend assertions.
then("the complete backend has no external dependency")(foundation.scope)

# Justification: the existing registration step protects shared sources.
then("complete changes obey the authorized scope")(foundation.registration)
given("foundation integration", target_fixture="integration")(foundation.integration)
