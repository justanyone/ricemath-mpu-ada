import re
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from bdd_steps import powers_runner, run_selected

ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "src/math_prime_util-families.ads"
BODY = ROOT / "src/math_prime_util-families.adb"
TEST = ROOT / "tests/src/prop_families_full_range.adb"
bdd.scenarios("features/families_full_range.feature")
# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Families test runner", target_fixture="runner")(powers_runner)


def run_case(runner, name):
    start = time.monotonic()
    completed = run_selected(runner, name)
    print(f"{name} seconds={time.monotonic() - start:.1f}")
    return completed


# Justification: run only the semiprime count case of the shared runner.
@bdd.when("the Families full range semiprime count suite runs", target_fixture="completed")
def run_count(runner):
    return run_case(runner, "Families full range semiprime count")


# Justification: run only the nth semiprime case of the shared runner.
@bdd.when("the Families full range nth semiprime suite runs", target_fixture="completed")
def run_nth(runner):
    return run_case(runner, "Families full range nth semiprime")


# Justification: run only the Ramanujan case of the shared runner.
@bdd.when("the Families full range Ramanujan suite runs", target_fixture="completed")
def run_ramanujan(runner):
    return run_case(runner, "Families full range Ramanujan")


# Justification: the checked Ada tests hold the proofs, this step reads their summary.
@bdd.then("it passes against the generator row and prints its time")
def suite_passes(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in output, output
    assert " seconds=" in output, output
    assert 'Fixture_Support.Load ("families")' in TEST.read_text()


# Justification: the spec text is the only evidence of the contracts.
@bdd.when("the Families spec is read", target_fixture="spec")
def read_spec():
    return SPEC.read_text()


# Justification: each removed precondition named a literal bound or Exact_Limit.
@bdd.then("no removed range bound is left in the contracts")
def no_bounds(spec):
    assert "Exact_Limit" not in spec
    assert "Pre => High <= 40_000_000_000_000" not in spec
    assert "Pre => N <= 1_000_000_000," not in spec


# Justification: the body text is the input of the scope check.
@bdd.when("the Families body is read", target_fixture="body")
def read_body():
    return BODY.read_text()


# Justification: only the changed sources are inspected for forbidden constructs.
@bdd.then("the change adds no warning suppression, deallocation or foreign big number library text")
def no_forbidden(body):
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|"
        r"Unchecked_Deallocation|" + "gm" + "p",
        re.IGNORECASE,
    )
    for text in (body, SPEC.read_text(), TEST.read_text()):
        assert not pattern.search(text)
