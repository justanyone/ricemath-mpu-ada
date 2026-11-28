"""Shared bounded bridge to the checked, unified Ada test runner."""

import subprocess
from pathlib import Path

from pytest_bdd import given, then


# Justification: this is the first BDD bridge to the native Ada test executable.
@given("the compiled powers test runner", target_fixture="powers_runner")
def powers_runner():
    runner = Path(__file__).parent / "bin" / "test_runner"
    assert runner.is_file(), "Build the tests crate with Alire first"
    return runner.resolve()


def run_selected(runner, selection, *, memory_limit=None):
    command = [str(runner), selection]
    if memory_limit is not None:
        command = ["prlimit", f"--as={memory_limit}", "--", *command]
    return subprocess.run(
        ["nice", "-n", "10", *command],
        cwd=runner.parent.parent,
        capture_output=True,
        text=True,
        timeout=59,
        check=False,
    )


# Justification: AUnit's text runner reports failures without a failing exit code.
@then("the selected AUnit test passes within one minute")
def selected_test_passes(result):
    assert result.returncode == 0, result.stdout + result.stderr
    # AUnit's prefix filter also selects part_sum when selecting part.
    expected = 2 if "OK Compat_Families : powerfree_part (" in result.stdout else 1
    for summary in (
        f"Total Tests Run:   {expected}",
        f"Successful Tests:  {expected}",
        "Failed Assertions: 0",
        "Unexpected Errors: 0",
    ):
        assert summary in result.stdout, result.stdout


