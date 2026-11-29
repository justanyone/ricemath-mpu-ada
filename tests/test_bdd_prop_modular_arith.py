"""Bounded AUnit bridge using the project's registered test runner."""

import os
import subprocess
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
bdd.scenarios("features/prop_modular_arith.feature")
ROOT = Path(__file__).resolve().parents[1]
# First commit of this row, before any of its own work.
START = "1f149f86b7212c258c87d3ef350daf4be073780f"


@pytest.fixture(scope="module")
def checked_run():
    env = os.environ.copy()
    env.pop("MPUADA_PROP_CASES", None)
    output = ""
    for family in ("Modular", "Arith"):
        result = subprocess.run(
            ["nice", "-n", "10", "./bin/test_runner", f"Prop_{family}"],
            cwd=ROOT / "tests", env=env, capture_output=True, text=True,
            timeout=25, check=True,
        )
        assert "Successful Tests:  9" in result.stdout, result.stdout
        assert "Failed Assertions: 0" in result.stdout, result.stdout
        assert "Unexpected Errors: 0" in result.stdout, result.stdout
        output += result.stdout
    return output


# Justification: one bounded native run supplies all six acceptance scenarios.
def runner(checked_run):
    return checked_run


bdd.given("the checked modular and arithmetic property runner")(runner)
bdd.when("the modular and arithmetic suites run", target_fixture="result")(runner)


# Justification: check the actual native law names with one parameterized step.
def laws_pass(result, family, laws):
    suite = {"modular": "Prop_Modular", "arithmetic": "Prop_Arith"}[family]
    for law in laws.split():
        assert f"OK {suite} seed 20261020 : {law}\n" in result, result


bdd.then(bdd.parsers.parse("the {family} laws {laws} pass"))(laws_pass)


# Justification: inspect discovery and shared diagnostics as well as additive registration.
def registration(result):
    for family in ("Modular", "Arith"):
        assert result.count(f"OK Prop_{family} seed 20261020 : ") == 9
        source = (ROOT / f"tests/src/prop_{family.lower()}.adb").read_text()
        assert "Case_Count" in source
        assert f'Check (Good, "Prop_{family}", Default_Seed, I, Law\'Image)' in source
    path = "tests/src/all_suites.adb"
    actual = (ROOT / path).read_text()
    for family in ("Modular", "Arith"):
        for line in (f"with Prop_{family};\n", f"      Result.Add_Test (Prop_{family}.Suite);\n"):
            assert actual.count(line) == 1
    # Every line of the file at the start commit stays: later rows add other suites and
    # moved or merged some lines, so only a lost start line is a fault (order and repeats are not checked).
    start = subprocess.check_output(
        ["git", "show", f"{START}:{path}"], cwd=ROOT, text=True, timeout=5)
    kept = set(actual.splitlines())
    for line in start.splitlines():
        assert line in kept, f"all_suites.adb lost a line: {line}"


bdd.then("both seeded suites expose nine laws within one minute")(registration)
bdd.then("registration adds only the two property suites")(registration)
