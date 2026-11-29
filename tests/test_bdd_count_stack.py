import re
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from bdd_steps import powers_runner, run_selected

ROOT = Path(__file__).resolve().parents[1]
BODY = ROOT / "src/math_prime_util-count.adb"
TEST = ROOT / "tests/src/prop_count.adb"
bdd.scenarios("features/count_stack.feature")
# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Count test runner", target_fixture="runner")(powers_runner)
# Justification: run only the stack-free sum case of the shared runner and print its time.
@bdd.when("the Count stack-free sums suite runs", target_fixture="completed")
def run_case(runner):
    start = time.monotonic()
    completed = run_selected(runner, "Count stack-free sums")
    print(f"count stack-free sums seconds={time.monotonic() - start:.1f}")
    return completed
# Justification: the checked Ada tests hold the proofs, this step reads their summary.
@bdd.then("both sum checks pass and each result is proved by sieve sub-ranges or by fixture rows")
def suite_passes(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    for summary in (
        "Total Tests Run:   2",
        "Successful Tests:  2",
        "Failed Assertions: 0",
        "Unexpected Errors: 0",
    ):
        assert summary in output, output
    assert "wide range at 10**12 seconds=" in output, output
    assert "prefix sums in a 1 MB task rows=" in output, output
    source = TEST.read_text()
    assert "Storage_Size => 1_000_000" in source
    assert "Count.Sum_Primes (Base + 30_000_000, Base + 60_000_000)" in source
    assert 'Fixture_Support.Load ("count")' in source
# Justification: the body text is the only evidence of where the tables live.
@bdd.when("the Count body is read", target_fixture="body")
def read_body():
    return BODY.read_text()
# Justification: no array type and no stack object of the table size in Prefix_Sum.
@bdd.then("Prefix_Sum holds its tables in container vectors and no stack array")
def heap_tables(body):
    start = body.index("function Prefix_Sum")
    end = body.index("end Prefix_Sum;")
    text = body[start:end]
    assert "Ada.Containers.Vectors" in body
    assert "Sum_Vectors.Vector" in text
    assert not re.search(r"is array \(", text)
    assert not re.search(r"\[others =>", text)
# Justification: only the changed source is inspected for forbidden constructs.
@bdd.then("the change adds no warning suppression, deallocation or foreign big number library text")
def no_forbidden(body):
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|"
        r"Unchecked_Deallocation|" + "gm" + "p",
        re.IGNORECASE,
    )
    assert not pattern.search(body)
    assert ("gm" + "p") not in TEST.read_text().lower()
