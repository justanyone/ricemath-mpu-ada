"""Bounded BDD bridge to the shared checked U128 AUnit suite."""
from pytest_bdd import given, parsers, scenarios, then, when
from test_bdd_powers import powers_runner, run_selected, selected_test_passes

scenarios("features/wide_primality.feature")

# Justification: reuse the existing checked runner locator for wide arithmetic.
given("the checked Ada wide primality runner is built",
      target_fixture="runner")(powers_runner)
# Justification: reuse bounded AUnit selection for each observable criterion.
when(parsers.parse('the wide test "{selection}" runs'),
     target_fixture="result")(run_selected)
# Justification: reuse the shared count and failure checks for each scenario.
then("the selected AUnit test passes within one minute")(selected_test_passes)
