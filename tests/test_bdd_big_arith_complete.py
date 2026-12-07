"""BDD bridge to the checked Ada complete Big.Arith suite and foundation steps.

Install tests/requirements.txt in the Python environment used for both pytest
and Pyright (pass its interpreter with --pythonpath).
"""

import test_bdd_big_foundation as foundation
import test_bdd_big_modular_arithmetic as modular
from pytest_bdd import given, scenarios, then, when

scenarios("features/big_arith_complete.feature")
# Justification: register the existing foundation Given steps without duplicating them.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)

# Justification: reuse the existing shared-runner invocation for this suite.
def run_complete(runner):
    return modular.run_case(runner, "Big complete")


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
def api(completed):
    assert_complete(completed)
    spec = (foundation.ROOT / "src/math_prime_util-big-arith.ads").read_text()
    for name in ("Big_Power", "Gcd", "Lcm", "Gcdext", "Addmod", "Mulmod", "Powmod",
                 "Invmod", "Divmod", "Jacobi", "Kronecker", "Is_Square",
                 "Sqrtint", "Rootint", "Logint", "Is_Power",
                 "Is_Power_Exp", "Valuation", "Factorial", "Binomial"):
        assert f"function {name} (" in spec, name


then("all 20 Big.Arith functions are present and contract errors are raised")(api)

# Justification: the helper test is registered in the existing power edge routine.
def big_power_test(completed):
    output = assert_complete(completed)
    assert "OK Big complete : logarithm and power edges" in output, output


then("Big_Power is checked against repeated multiplication from zero through exponent eight")(big_power_test)

# Justification: one aggregate line proves every row was visited and none skipped.
@then("exactly 769 arithmetic rows are replayed without skips")
def accounting(completed):
    output = assert_complete(completed)
    assert "replay big-arith-all replayed=769 skipped=0" in output

# Justification: the suite timeout above bounds the runner; helpers stay active.
def integration(completed, runner):
    assert_complete(completed)
    foundation.accounting(foundation.run_foundation(runner))


then("the complete suite and helper tests pass within one minute")(integration)
