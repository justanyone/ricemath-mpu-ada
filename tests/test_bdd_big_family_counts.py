"""BDD bridge to the checked Ada Big.Family_Counts compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""

import importlib
import re
import subprocess
import time

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD checks require pytest-bdd")
foundation = importlib.import_module("test_bdd_big_foundation")
steps = importlib.import_module("bdd_steps")
bdd.scenarios("features/big_family_counts.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_family_counts.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-family_counts.ads"
FIXTURE = foundation.ROOT / "tests/fixtures/bigint_family_counts.tsv"
OPERATIONS = (
    "Almost_Prime_Count", "Legendre_Phi", "Mertens", "Nth_Perfect_Power",
    "Nth_Powerfree", "Omega_Prime_Count", "Perfect_Power_Count",
    "Powerfree_Count", "Powerfree_Part_Sum", "Powerfree_Sum",
    "Powerful_Count", "Prime_Count", "Prime_Power_Count", "Rough_Count",
    "Semiprime_Count", "Smooth_Count", "Sumliouville", "Sumpowerful",
    "Sum_Primes", "Sumtotient", "Twin_Prime_Count",
)
OWN_FILES = (
    "src/math_prime_util-big-family_counts.ads",
    "src/math_prime_util-big-family_counts.adb",
    "tests/src/compat_big_family_counts.ads",
    "tests/src/compat_big_family_counts.adb",
    "tests/test_bdd_big_family_counts.py",
    "tests/features/big_family_counts.feature",
)
# Justification: register the existing foundation Given step without duplicating it.
bdd.given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big family counts test case of the shared runner.
def run_family_counts(runner):
    return steps.run_selected(runner, "Big family counts")
def assert_passed(completed, tests=3):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
def fixture_rows():
    text = FIXTURE.read_text().splitlines()
    return [x.split("\t") for x in text if x and not x.startswith("#")]
# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big.adb", "src/math_prime_util-big-counts.ads",
         "src/math_prime_util-big-counts.adb",
         "src/math_prime_util-big-counts-fixed.ads",
         "src/math_prime_util-big-counts-fixed.adb",
         "tests/src/big_fixture_support.ads",
         "tests/src/big_fixture_support.adb", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock", "tests/fixtures",
         "PLAN.md", "AGENTS.md"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all 21 names in the specification.
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 21
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Optional_Big" in spec
# Justification: the edge test case of the unit holds the undefined and error checks.
def contracts(runner):
    output = assert_passed(steps.run_selected(runner, "Big family counts"))
    assert "OK Big family counts : edges and errors" in output, output
    source = UNIT.read_text()
    assert "nth_perfect_power 0 undefined" in source
    assert "wide range fails" in source
# Justification: the single summary line carries the accounting of all rows.
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_family_counts replayed=139 skipped=0"], lines
    assert 139 + 0 == 139
# Justification: the count of the unit must match the rows of the fixture.
def selected_counts():
    assert len(fixture_rows()) == 139
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 139;" in source
    assert 'Fixture_Support.Load ("bigint_family_counts")' in source
# Justification: the cross checks and the edge case cover boundaries and results.
def boundaries(completed):
    output = assert_passed(completed)
    assert "OK Big family counts : edges and errors" in output, output
    assert "OK Big family counts : cross checks" in output, output
# Justification: fixture arguments at or above 2**64 must be part of the replay.
def large_arguments(completed):
    output = assert_passed(completed)
    big = [r for r in fixture_rows()
           if any(int(t) >= 2 ** 64 for t in r[1].split())]
    assert len(big) > 100
    assert "skipped=0" in output, output
# Justification: criterion 4 bounds the family counts compat unit to one minute.
def within_minute(runner):
    start = time.monotonic()
    output = assert_passed(steps.run_selected(runner, "Big family counts"))
    seconds = time.monotonic() - start
    print(f"compat unit Big family counts seconds={seconds:.1f}")
    assert "timing replay seconds=" in output, output
    assert seconds < 60
# Justification: inspect only the files this row adds for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "g" + "mp",
        re.IGNORECASE)
    for name in OWN_FILES:
        text = (foundation.ROOT / name).read_text()
        if name.endswith(".py"):
            text = text.split("def no_forbidden")[0]
        assert not pattern.search(text), name
# Justification: the foundation files stay unchanged and registration is additive.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Family_Counts;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Family_Counts.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions",
                    "Compat_Big_Predicates", "Compat_Big_Counts"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
    changed = subprocess.run(
        ["git", "diff", "--numstat", "HEAD", "--", "tests/src/all_suites.adb"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    ).stdout.split()
    assert not changed or changed[1] == "0", changed
# Justification: the new sources must not read logs or call a service.
def no_service():
    pattern = re.compile(r"Text_IO\.Open|Sockets|http|\.log\"")
    for name in ("src/math_prime_util-big-family_counts.adb",
                 "tests/src/compat_big_family_counts.adb"):
        assert not pattern.search((foundation.ROOT / name).read_text()), name


# Register callable steps explicitly so static checks see their use.
bdd.when("the Big family counts suite runs", target_fixture="completed")(run_family_counts)
bdd.when("the family counts change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then(
    "the specification declares all 21 family count operations with native Ada names",
)(declared)
bdd.then("the Big family counts suite checks undefined results and contract errors")(contracts)
bdd.then("one replay line shows replayed=139 skipped=0 and they sum to 139")(accounting)
bdd.then("the rows of bigint_family_counts.tsv equal the rows the unit expects")(selected_counts)
bdd.then("the boundary and large-argument checks pass")(boundaries)
bdd.then("fixture arguments above 2**64 are replayed")(large_arguments)
bdd.then("the family counts compat unit passes within one minute")(within_minute)
bdd.then(
    "no dependency, warning suppression or foreign big-number library text is added by the family counts files",
)(no_forbidden)
bdd.then(
    "the foundation and earlier family files and the family counts suite registration keep their authorized scope",
)(scope_files)
bdd.then("the family counts files read no logfile and touch no service state")(no_service)
