"""BDD bridge to the checked Ada wide factor, family and iterator tests."""
import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from bdd_steps import powers_runner, run_selected, selected_test_passes

bdd.scenarios("features/big_wide_factor_iter.feature")


# Justification: run the exhaustive scalar comparison in its checked Ada routine.
@bdd.when("the scalar signature comparison runs", target_fixture="result")
def signatures(powers_runner):
    return run_selected(powers_runner, "Big native wide : scalar signatures")


# Justification: the existing replay now checks all 93 polygonal root cases.
@bdd.when("the Big counts fixture replay runs", target_fixture="result")
def counts(powers_runner):
    return run_selected(powers_runner, "Big counts : complete fixtures")


# Justification: the existing wide replay now checks 24 signed and wide roots.
@bdd.when("the original Big wide fixture replay runs", target_fixture="result")
def original(powers_runner):
    return run_selected(powers_runner, "Big native wide : 560 wide rows")


# Justification: the second replay checks all five family counts and rewind values.
@bdd.when("the second Big wide fixture replay runs", target_fixture="result")
def second(powers_runner):
    return run_selected(powers_runner, "Big native wide : 117 factor")


# Justification: the public replay report proves the required complete accounting.
@bdd.then("the additional replay accounts for 117 rows without skips")
def accounting(result):
    assert "replay compat_big_native_wide_2 replayed=117 skipped=0" in result.stdout
