"""BDD bridge to the checked Ada arithmetic suite and foundation steps.

Install tests/requirements.txt in the Python environment used for both pytest
and Pyright (pass its interpreter with --pythonpath).
"""

import subprocess

import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when

scenarios("features/big_arith_modular.feature")
# Justification: register the existing foundation Given steps without duplicating them.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)

# Justification: reuse the foundation runner with this family's name filter.
def run_modular(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big modular"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=59, check=False,
    )

when("the Big modular suite runs", target_fixture="completed")(run_modular)

def check_replay(completed):
    output = foundation.assert_passed(completed)
    for family, count in (("modular", 130), ("euclidean", 105),
                          ("symbols", 94), ("arith", 329)):
        assert f"replay big-{family} replayed={count} skipped=0" in output

# Justification: checked Ada tests cover the API, every fixture and signed edges.
for step in (
    "the modular API and signed edge contracts pass",
    "all 130 modular rows pass",
    "all 105 Euclidean rows and boundary identities pass",
    "all 94 symbol rows and domain edges pass",
    "exactly 329 arithmetic rows are replayed without skips",
):
    then(step)(check_replay)

# Justification: reuse helper regression checks for the importing suite.
def integration(completed, runner):
    foundation.assert_passed(completed)
    foundation.accounting(foundation.run_foundation(runner))

then("modular tests and existing foundation helpers pass within one minute")(integration)

# Justification: restrict the existing dependency inspection to the new backend.
def modular_backend():
    return subprocess.run(
        ["rg", "-n", "-i", "gmp", "src/math_prime_util-big-arith.ads",
         "src/math_prime_util-big-arith.adb", "alire.toml", "tests/alire.toml"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5, check=False,
    )

when("the modular backend scope is inspected", target_fixture="backend")(modular_backend)

# Justification: reuse manifest protection and standard-backend assertions.
then("the modular backend has no external dependency")(foundation.scope)

# Justification: the existing registration step protects shared sources.
then("modular changes obey the authorized scope")(foundation.registration)
given("foundation integration", target_fixture="integration")(foundation.integration)
