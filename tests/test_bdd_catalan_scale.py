"""Bridge to the checked Ada scale tests of Is_Catalan_Pseudoprime.

Build tests/ first; a plain checkout without tests/bin skips every scenario.
"""

import subprocess

from pytest_bdd import given, parsers, scenarios, then, when

from bdd_steps import powers_runner

scenarios("features/catalan_scale.feature")

# Justification: reuse the shared runner step locally; bdd_steps is not a plugin.
given("the compiled powers test runner", target_fixture="powers_runner")(powers_runner)


# Justification: one named AUnit routine per scenario; the call may take up to
# the 60 second hang guard of the test, so the timeout here is longer than the
# shared helper allows.
@when(parsers.parse('the Ada test "{selection}" runs'), target_fixture="result")
def run_named_test(powers_runner, selection):
    return subprocess.run(
        ["nice", "-n", "10", str(powers_runner), selection],
        cwd=powers_runner.parent.parent,
        capture_output=True,
        text=True,
        timeout=300,
        check=False,
    )


# Justification: the process status, the summary and one printed line show the result.
@then(parsers.parse('the selected Ada test passes and prints "{line}"'))
def passes_and_prints(result, line):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in output, output
    assert line in output, output
