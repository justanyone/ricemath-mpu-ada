"""Seeded factor and iterator laws run through the registered AUnit runner."""
import os
import subprocess
import time
from pathlib import Path
import pytest
bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
bdd.scenarios("features/prop_factor_iter.feature")
ROOT = Path(__file__).resolve().parents[1]
# First commit of this row, before any of its own work.
START = "aeb64b93e6459277bb062d9ca0314927c58b06ee"
SUITES = {"Modular": 9, "Arith": 9, "Vec": 10, "Factor_Laws": 13, "Iter": 9}
NEW_FILES = {
    "tests/src/prop_factor_laws.ads", "tests/src/prop_factor_laws.adb",
    "tests/src/prop_iter.ads", "tests/src/prop_iter.adb",
    "tests/src/all_suites.adb", "tests/features/prop_factor_iter.feature",
    "tests/test_bdd_prop_factor_iter.py",
}
@pytest.fixture(scope="module")
def checked_run():
    env = os.environ.copy()
    env.pop("MPUADA_PROP_CASES", None)
    out, times = "", {}
    for suite, laws in SUITES.items():
        start = time.monotonic()
        result = subprocess.run(
            ["nice", "-n", "10", "./bin/test_runner", f"Prop_{suite}"],
            cwd=ROOT / "tests", env=env, capture_output=True, text=True,
            timeout=60, check=True,
        )
        times[suite] = time.monotonic() - start
        assert f"Successful Tests:  {laws}\n" in result.stdout, result.stdout
        assert "Failed Assertions: 0" in result.stdout, result.stdout
        assert "Unexpected Errors: 0" in result.stdout, result.stdout
        out += result.stdout
    return {"output": out, "times": times}
# Justification: one bounded native run supplies all seven acceptance scenarios.
def runner(checked_run):
    return checked_run
bdd.given("the checked factor and iterator property runner")(runner)
bdd.when("the factor and iterator suites run", target_fixture="result")(runner)
bdd.when("the five suites run with the default case count", target_fixture="result")(runner)
# Justification: check the actual native law names with one parameterized step.
def laws_pass(result, family, laws):
    suite = {"factor": "Prop_Factor_Laws", "iterator": "Prop_Iter"}[family]
    for law in laws.split():
        assert f"OK {suite} seed 20261020 : {law}\n" in result["output"], law
bdd.then(bdd.parsers.parse("the {family} laws {laws} pass"))(laws_pass)
# Justification: each suite lists its laws under a seeded name, within the time limit.
def law_counts(result):
    for suite, laws in SUITES.items():
        assert laws >= 8
        assert result["output"].count(f"OK Prop_{suite} seed 20261020 : ") == laws
        assert result["times"][suite] < 60
bdd.then("all five seeded suites expose at least eight laws each within one minute")(law_counts)
# Justification: compare against the row's starting commit to prove additive registration.
def registration():
    path = "tests/src/all_suites.adb"
    actual = (ROOT / path).read_text()
    for unit in ("Prop_Modular", "Prop_Arith", "Prop_Factor_Laws", "Prop_Iter", "Prop_Vec"):
        assert actual.count(f"with {unit};\n") == 1
        assert actual.count(f"      Result.Add_Test ({unit}.Suite);\n") == 1
    for unit in ("Prop_Factor_Laws", "Prop_Iter"):
        for line in (f"with {unit};\n", f"      Result.Add_Test ({unit}.Suite);\n"):
            actual = actual.replace(line, "")
    start = subprocess.check_output(
        ["git", "show", f"{START}:{path}"], cwd=ROOT, text=True, timeout=5)
    assert actual == start
    changed = set(subprocess.check_output(
        ["git", "diff", "--name-only", START], cwd=ROOT, text=True, timeout=10).split())
    assert changed <= NEW_FILES, changed
    deleted = subprocess.check_output(
        ["git", "diff", "--diff-filter=D", "--name-only", START], cwd=ROOT, text=True, timeout=10)
    assert deleted == ""
    for name in ("prop_factor_laws", "prop_iter"):
        source = (ROOT / f"tests/src/{name}.adb").read_text()
        assert "Case_Count" in source and "Default_Seed" in source
        assert "pragma Suppress" not in source and "pragma Warnings" not in source
        assert "pragma Unreferenced" not in source
bdd.then("registration adds only the five suite lines and leaves existing units alone")(registration)
# Justification: run the real project gate once; it holds the compiler warning policy.
def gate_green(result):
    assert sum(result["times"].values()) < 60
    done = subprocess.run(
        ["nice", "-n", "10", "tools/gate.sh"], cwd=ROOT, capture_output=True,
        text=True, timeout=3000,
    )
    lines = done.stdout.splitlines()
    assert lines[-1] == "== gate: green", done.stdout[-2000:]
    assert not [x for x in lines if "warning:" in x and ("prop_iter" in x or "prop_factor_laws" in x)]
bdd.then("the five suites add under sixty seconds and the gate is green")(gate_green)
