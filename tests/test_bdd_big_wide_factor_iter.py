"""BDD bridge to the checked Ada wide factor, family and iterator tests."""
from functools import partial

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
import bdd_steps as shared

bdd.scenarios("features/big_wide_factor_iter.feature")

# Justification: reuse the runner and verdict steps shared by the BDD families.
bdd.given("the compiled powers test runner", target_fixture="powers_runner")(
    shared.powers_runner
)
bdd.then("the selected AUnit test passes within one minute")(shared.selected_test_passes)


def run_case(powers_runner, selection):
    return shared.run_selected(powers_runner, selection)


# Justification: each criterion selects its existing checked Ada routine.
for wording, selection in (
    ("scalar signature comparison", "scalar signatures"),
    ("Big counts fixture replay", "complete fixtures"),
    ("original Big wide fixture replay", "560 wide rows"),
    ("second Big wide fixture replay", "117 factor"),
):
    suite = "Big counts" if wording.startswith("Big counts") else "Big native wide"
    bdd.when(f"the {wording} runs", target_fixture="result")(
        partial(run_case, selection=f"{suite} : {selection}")
    )


def accounting(result):
    assert "replay compat_big_native_wide_2 replayed=117 skipped=0" in result.stdout


# Justification: the public replay report proves the required complete accounting.
bdd.then("the additional replay accounts for 117 rows without skips")(accounting)
