"""BDD bridge to dependency-free mutation checks; never builds the library."""

import subprocess
import sys
import time

from pytest_bdd import scenarios, when

from mutation_steps import run_checks

# Public entry point discovered dynamically by pytest.
__all__ = ["pytest_plugins"]
pytest_plugins = ("mutation_steps",)
scenarios("features/mutation_finder.feature")


# Justification: expose every lexical edge case through the planned scenario.
@when("the finder edge-case checks run", target_fixture="mutation_result")
def finder_checks(mutation_checks):
    return run_checks(mutation_checks, ["FinderTests"])


# Justification: verify isolated-mode invocation without a compiler or dependencies.
@when("the isolated mutation script runs", target_fixture="mutation_result")
def isolated_script(mutation_checks):
    start = time.monotonic()
    result = subprocess.run([sys.executable, "-I", mutation_checks.__file__],
                            capture_output=True, text=True, timeout=59)
    return result.returncode == 0, time.monotonic() - start, result.stdout + result.stderr
