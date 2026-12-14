import re
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
from bdd_steps import powers_runner, run_selected

ROOT = Path(__file__).resolve().parents[1]
BODY = ROOT / "src/math_prime_util-count-lmo.adb"
TEST = ROOT / "tests/src/prop_count_lmo.adb"
bdd.scenarios("features/count_lmo_stack.feature")
# Justification: reuse the shared checked runner locator for this family.
bdd.given("the checked Count test runner", target_fixture="runner")(powers_runner)
# Justification: run only the small-stack case of the checked runner and print its time.
@bdd.when("the Count lmo small stack suite runs", target_fixture="completed")
def run_case(runner):
    start = time.monotonic()
    completed = run_selected(runner, "Count lmo small stack")
    print(f"count lmo small stack seconds={time.monotonic() - start:.1f}")
    return completed
# Justification: the checked Ada test holds the proof, this step reads its summary.
@bdd.then("the fixture row passes and the measured time is printed")
def suite_passes(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    for summary in (
        "Total Tests Run:   1",
        "Successful Tests:  1",
        "Failed Assertions: 0",
        "Unexpected Errors: 0",
    ):
        assert summary in output, output
    assert "prime_count 2*10**13 in a 512 KB task rows= 1 seconds=" in output, output
    source = TEST.read_text()
    assert "Storage_Size => 512 * 1024" in source
    assert 'Fixture_Support.Load ("count")' in source
# Justification: the body text is the only evidence of where the tables live.
@bdd.when("the Lmo body is read", target_fixture="body")
def read_body():
    return BODY.read_text()
# Justification: Compute and Count hold no table of N-dependent length on the stack.
@bdd.then("no array of N-dependent length is declared or made by an aggregate in Compute or Count")
def heap_tables(body):
    start = body.index("procedure Compute\n     (N, N2, Initial_M")
    start = body.index("procedure Compute", start + 1)
    end = body.index("end Count;")
    text = body[start:end]
    assert not re.search(r"is array \(", text)
    assert not re.search(r"\b(Totals|Indices|Ft|Ps|Fh|Ph) *: *(Words|Naturals|Factors) *\(", text)
    assert not re.search(r"\b(Words|Naturals|Factors)'\(0 \.\.", text)
    assert "Make_Words" in text and "Make_Naturals" in text and "Make_Factors" in text
    for name in ("Totals", "Indices"):
        assert re.search(name + r" : in out", text) or re.search(name + r" : (Words|Naturals) renames", text)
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
