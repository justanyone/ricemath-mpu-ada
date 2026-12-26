"""Bridge to the checked Ada replay of the NumSeq, signature, polygonal and sum rows.
Build tests/ first; a plain checkout without tests/bin skips every scenario.
"""
from pytest_bdd import parsers, scenarios, then, when

from bdd_steps import built_runner, run_selected


scenarios("features/numseq_signature_polygonal_divisor_sum.feature")


# Justification: one named AUnit routine of the shared runner per scenario.
@when(parsers.parse('the Ada test "{selection}" runs'), target_fixture="result")
def run_named_test(selection):
    return run_selected(built_runner("test_runner"), selection)


# Justification: the process status, the summary and one printed line show the replay.
@then(parsers.parse('the selected Ada test passes and prints "{line}"'))
def passes_and_prints(result, line):
    output = result.stdout + result.stderr
    assert result.returncode == 0, output
    for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in output, output
    assert line in output, output
