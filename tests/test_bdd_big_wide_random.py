"""BDD checks for the wide random replay and named upstream exceptions."""

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
import bdd_steps as shared

bdd.scenarios("features/big_wide_random.feature")
# Justification: register shared runner and verdict steps for this feature.
bdd.given("the compiled powers test runner", target_fixture="powers_runner")(shared.powers_runner)
bdd.then("the selected AUnit test passes within one minute")(shared.selected_test_passes)


# Justification: exercise the third replay through the shared checked AUnit runner.
def replay(powers_runner):
    return shared.run_selected(powers_runner, "Big native wide : 464 wide random rows")

bdd.when("the wide random replay runs", target_fixture="result")(replay)


# Justification: the summary must account for all 506 rows, including typed skips.
def replay_counts(result):
    assert "replay compat_big_native_wide_3 replayed=447 skipped=59" in result.stdout

bdd.then("the wide random replay reports replayed=447 skipped=59")(replay_counts)


# Justification: require property checks for every named upstream rounding exception.
def rounding_properties(result):
    assert "wide random rounding properties checked=17" in result.stdout

bdd.then("the 17 named rounding rows satisfy their mathematical properties")(rounding_properties)
