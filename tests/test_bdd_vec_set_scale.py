"""Bridge to the checked Ada scale tests of the native list and set operations.

Build tests/ first; a plain checkout without tests/bin skips every scenario.
"""

from pytest_bdd import given, parsers, scenarios, then, when

from bdd_steps import powers_runner, run_selected

scenarios("features/vec_set_scale.feature")

# Justification: reuse the shared runner step locally; bdd_steps is not a plugin.
given("the compiled powers test runner", target_fixture="powers_runner")(powers_runner)


# Justification: one named AUnit routine of the shared runner per scenario.
@when(parsers.parse('the Ada test "{selection}" runs'), target_fixture="result")
def run_named_test(powers_runner, selection):
    return run_selected(powers_runner, selection)


# Justification: the process status, the summary and one printed line show the result.
@then(parsers.parse('the selected Ada test passes and prints "{line}"'))
def passes_and_prints(result, line):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in output, output
    assert line in output, output
