import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from test_bdd_powers import powers_runner, run_selected, selected_test_passes

bdd.scenarios("features/wide_primality.feature")

# Justification: reuse the existing checked runner locator for wide arithmetic.
bdd.given("the checked Ada wide primality runner is built",
      target_fixture="runner")(powers_runner)
# Justification: reuse bounded AUnit selection for each observable criterion.
bdd.when(bdd.parsers.parse('the wide test "{selection}" runs'),
     target_fixture="result")(run_selected)
# Justification: reuse the shared count and failure checks for each scenario.
bdd.then("the selected AUnit test passes within one minute")(selected_test_passes)
