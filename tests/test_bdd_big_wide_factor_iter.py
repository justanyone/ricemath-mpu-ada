"""BDD bridge to the checked Ada wide factor, family and iterator tests."""
import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
import bdd_steps as shared
import test_bdd_big_counts as counts

bdd.scenarios("features/big_wide_factor_iter.feature")
# Justification: reuse the runner, selection and verdict steps for checked Ada tests.
bdd.given("the compiled powers test runner", target_fixture="runner")(shared.powers_runner)
bdd.when(bdd.parsers.parse('the AUnit selection "{selection}" runs'),
         target_fixture="result")(shared.run_selected)
bdd.then("the selected AUnit test passes within one minute")(shared.selected_test_passes)


def accounting(result):
    counts.accounting(result, unit="compat_big_native_wide_2", replayed=117, tests=1)


# Justification: the public replay report proves the required complete accounting.
bdd.then("the additional replay accounts for 117 rows without skips")(accounting)
