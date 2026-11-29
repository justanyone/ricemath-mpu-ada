"""BDD bridge for independently checked Vec scaling and fixture regressions."""
import pytest

bdd = pytest.importorskip("pytest_bdd")
from pytest_bdd import parsers, scenarios, then, when
from bdd_steps import powers_runner, run_selected, selected_test_passes

scenarios("features/vec_scaling.feature")


# Justification: select each independent large-input Ada regression by name.
@when(parsers.parse("the Vec scaling {operation} regression runs"),
      target_fixture="result")
def scaling(powers_runner, operation):
    return run_selected(powers_runner, f"Vec scaling : {operation}")


# Justification: replay the unchanged Vec oracle through its existing suite.
@when("the existing Vec compatibility tests run", target_fixture="result")
def compatibility(powers_runner):
    return run_selected(powers_runner, "Compat_Vec")


# Justification: the existing compatibility family contains multiple tests.
@then("every selected Vec compatibility test passes")
def compatibility_passes(result):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    assert "Total Tests Run:   0" not in output, output
