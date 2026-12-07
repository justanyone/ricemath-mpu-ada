"""Shared bounded helpers and steps for optional pytest-bdd bridges.

Build the tests crate with Alire before running these scenarios.
"""

import subprocess
from pathlib import Path

import pytest
from pytest_bdd import given, then


def built_runner(name):
    """Return an existing named tests/bin main without invoking a build.

    Skip the scenario when the main is not built: a plain checkout has no Ada build.
    """
    runner = Path(__file__).resolve().parent / "bin" / name
    if not runner.is_file():
        pytest.skip(f"Build the tests crate with Alire first: {runner}")
    return runner


# Justification: share the unified checked Ada executable across BDD families.
@given("the compiled powers test runner", target_fixture="powers_runner")
def powers_runner():
    return built_runner("test_runner")


def run_selected(runner, selection, *, memory_limit=None):
    """Run the AUnit name prefix at nice 10 with a sub-minute timeout."""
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


# Justification: verify both the process status and the selected AUnit test count.
@then("the selected AUnit test passes within one minute")
def selected_test_passes(result):
    assert result.returncode == 0, result.stdout + result.stderr
    # AUnit's prefix filter also selects part_sum when selecting part.
    # The same prefix filter selects prime_signature_scalar when selecting prime_signature.
    both = ("OK Compat_Factor : prime_signature\n" in result.stdout
            and "OK Compat_Factor : prime_signature_scalar\n" in result.stdout)
    expected = 2 if "OK Compat_Families : powerfree_part (" in result.stdout or both else 1
    for summary in (
        f"Total Tests Run:   {expected}",
        f"Successful Tests:  {expected}",
        "Failed Assertions: 0",
        "Unexpected Errors: 0",
    ):
        assert summary in result.stdout, result.stdout
