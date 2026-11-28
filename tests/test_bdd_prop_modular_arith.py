"""Bounded bridge to AUnit; build via alr exec -- gprbuild -P
math_prime_util_tests.gpr prop_modular_arith_runner.adb in tests/ first.
Run pytest with PYTHONDONTWRITEBYTECODE=1 and -p no:cacheprovider.
"""

import os
import subprocess
import time
from pathlib import Path

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")

bdd.scenarios("features/prop_modular_arith.feature")
ROOT = Path(__file__).resolve().parents[1]


@pytest.fixture(scope="module")
def checked_run():
    runner = ROOT / "tests/bin/prop_modular_arith_runner"
    assert runner.is_file(), "Build the checked property acceptance runner first"
    env = os.environ.copy()
    env.pop("MPUADA_PROP_CASES", None)
    start = time.monotonic()
    result = subprocess.run(
        ["nice", "-n", "10", str(runner)], cwd=ROOT / "tests", env=env,
        capture_output=True, text=True, timeout=59, check=False,
    )
    elapsed = time.monotonic() - start
    assert result.returncode == 0, result.stdout + result.stderr
    for summary in ("Total Tests Run:   18", "Successful Tests:  18",
                    "Failed Assertions: 0", "Unexpected Errors: 0"):
        assert summary in result.stdout, result.stdout + result.stderr
    return result.stdout, elapsed


# Justification: previous shared powers bridge was removed; locate the bounded runner.
def runner(checked_run):
    return checked_run


# Justification: share one bounded checked AUnit execution across all six scenarios.
def run_suites(runner):
    return runner


# Justification: parameterize the same observable law checks for both Ada suites.
def laws_pass(result, family, laws):
    suite = {"modular": "Prop_Modular", "arithmetic": "Prop_Arith"}[family]
    for law in laws.split():
        assert f"OK {suite} seed 20261020 : {law}\n" in result[0], result[0]


# Justification: count actual discovered native laws and bound total execution time.
def discovered(result):
    assert result[1] < 60
    for family in ("Modular", "Arith"):
        assert result[0].count(f"OK Prop_{family} seed 20261020 : ") == 9
        source = (ROOT / f"tests/src/prop_{family.lower()}.adb").read_text()
        assert "Case_Count" in source
        assert f'Check (Good, "Prop_{family}", Default_Seed, I, Law\'Image)' in source


# Justification: prove additive registration directly against the assigned checkout baseline.
def registration():
    path = "tests/src/all_suites.adb"
    base = subprocess.run(
        ["git", "show", f"1f149f86b7212c258c87d3ef350daf4be073780f:{path}"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    ).stdout
    actual = (ROOT / path).read_text()
    for family in ("Modular", "Arith"):
        for addition in (f"with Prop_{family};\n",
                         f"      Result.Add_Test (Prop_{family}.Suite);\n"):
            assert actual.count(addition) == 1
            actual = actual.replace(addition, "")
    assert actual == base

bdd.given("the checked modular and arithmetic property runner", target_fixture="runner")(runner)

bdd.when("the modular and arithmetic suites run", target_fixture="result")(run_suites)

bdd.then(bdd.parsers.parse("the {family} laws {laws} pass"))(laws_pass)

bdd.then("both seeded suites expose nine laws within one minute")(discovered)

bdd.then("registration adds only the two property suites")(registration)
