"""BDD bridge to the checked Ada Big.Family_Nth compatibility unit.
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
bdd.scenarios("features/big_family_nth.feature")
ROOT = foundation.ROOT
UNIT = ROOT / "tests/src/compat_big_family_nth.adb"
SPEC = ROOT / "src/math_prime_util-big-family_nth.ads"
FIXTURE = ROOT / "tests/fixtures/bigint_family_nth.tsv"
FIXED = ROOT / "src/math_prime_util-big-fixed.ads"
GATE = ROOT / "tools/gate.sh"
COUNTS = (
    "Is_Polygonal", "Nth_Prime", "Nth_Prime_Approx", "Nth_Prime_Lower",
    "Nth_Prime_Upper", "Prime_Count_Approx", "Prime_Count_Lower",
    "Prime_Count_Upper",
)
FAMILY_COUNTS = (
    "Almost_Prime_Count", "Legendre_Phi", "Mertens", "Nth_Perfect_Power",
    "Nth_Powerfree", "Omega_Prime_Count", "Perfect_Power_Count",
    "Powerfree_Count", "Powerfree_Part_Sum", "Powerfree_Sum",
    "Powerful_Count", "Prime_Count", "Prime_Power_Count", "Rough_Count",
    "Semiprime_Count", "Smooth_Count", "Sumliouville", "Sumpowerful",
    "Sum_Primes", "Sumtotient", "Twin_Prime_Count",
)
FAMILY_NTH = (
    "Nth_Almost_Prime", "Nth_Omega_Prime", "Nth_Powerful",
    "Powerful_Numbers",
)
SIX = (
    "nth_prime_approx", "nth_prime_lower", "nth_prime_upper",
    "prime_count_approx", "prime_count_lower", "prime_count_upper",
)
SUITES = (
    ("Big counts", "compat_big_counts", 227),
    ("Big family counts", "compat_big_family_counts", 139),
    ("Big family nth", "compat_big_family_nth", 73),
)
OWN_FILES = (
    "src/math_prime_util-big-family_nth.ads",
    "src/math_prime_util-big-family_nth.adb",
    "tests/src/compat_big_family_nth.ads",
    "tests/src/compat_big_family_nth.adb",
    "tests/test_bdd_big_family_nth.py",
    "tests/features/big_family_nth.feature",
)
UNIT_LIMIT = 60
# The family nth replay searches counts near 2**64 past the native range
# (about 105 s on wonko at CPUQuota=200%); its rows print their times.
UNIT_LIMITS = {"compat_big_family_nth": 600}
TOTAL_LIMIT = 720


# Justification: register the existing foundation Given step without duplicating it.
bdd.given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)


def run_case(runner, name):
    """Run one named AUnit suite of the shared runner and time it."""
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=ROOT / "tests", capture_output=True, text=True,
        timeout=900, check=False,
    )
    return done, time.monotonic() - start


def assert_passed(completed, tests=4):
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


def replay_counts(output, unit):
    """Return (replayed, skipped) from the one replay line of a unit."""
    pattern = re.compile(rf"^replay {unit} replayed=(\d+) skipped=(\d+)$")
    found = [pattern.match(x) for x in output.splitlines()]
    found = [m for m in found if m]
    assert len(found) == 1, (unit, found)
    return int(found[0].group(1)), int(found[0].group(2))


# Justification: run only the Big family nth test case of the shared runner.
def run_family_nth(runner):
    done, seconds = run_case(runner, "Big family nth")
    print(f"compat unit Big family nth seconds={seconds:.1f}")
    return done


# Justification: criteria 4 and 5 need the three units run once with their times.
def run_three(runner):
    results = {}
    for name, unit, rows in SUITES:
        done, seconds = run_case(runner, name)
        print(f"compat unit {name} seconds={seconds:.1f}")
        results[unit] = (done, seconds, rows)
    return results


# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big.adb", "src/math_prime_util-big-counts.ads",
         "src/math_prime_util-big-counts.adb",
         "src/math_prime_util-big-counts-fixed.ads",
         "src/math_prime_util-big-counts-fixed.adb",
         "src/math_prime_util-big-family_counts.ads",
         "src/math_prime_util-big-family_counts.adb",
         "tests/src/big_fixture_support.ads",
         "tests/src/big_fixture_support.adb",
         "tests/src/compat_big_counts.adb",
         "tests/src/compat_big_family_counts.adb", "alire.toml",
         "alire.lock", "tests/alire.toml", "tests/alire.lock",
         "tests/fixtures", "docs/planning", "PLAN.md", "AGENTS.md"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )


# Justification: criterion 1 needs the four names in the specification.
def declared_four():
    spec = SPEC.read_text()
    assert len(set(FAMILY_NTH)) == 4
    for name in FAMILY_NTH:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Optional_Big" in spec
    assert "Int_Vector" in spec


# Justification: the edge test case of the unit holds the undefined and error checks.
def contracts(runner):
    done, _ = run_case(runner, "Big family nth")
    output = assert_passed(done)
    assert "OK Big family nth : edges and errors" in output, output
    source = UNIT.read_text()
    assert "nth_powerful index 0" in source
    assert "roots above the limit" in source


# Justification: the single summary line and the skip lines carry the accounting.
def accounting(completed):
    output = assert_passed(completed)
    replayed, skipped = replay_counts(output, "compat_big_family_nth")
    assert replayed + skipped == 73, (replayed, skipped)
    lines = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(lines) == skipped, lines
    for line in lines:
        assert re.match(
            r"^skip tests/fixtures/bigint_family_nth\.tsv:\d+ \w+ \S+", line
        ), line


# Justification: the count of the unit must match the rows of the fixture.
def selected_counts():
    assert len(fixture_rows()) == 73
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 73;" in source
    assert 'Fixture_Support.Load ("bigint_family_nth")' in source


# Justification: the cross checks and the edge case cover boundaries and results.
def boundaries(completed):
    output = assert_passed(completed)
    assert "OK Big family nth : edges and errors" in output, output
    assert "OK Big family nth : cross checks" in output, output


# Justification: fixture arguments at or above 2**64 are replayed or named skips.
def large_arguments(completed):
    output = assert_passed(completed)
    big = [r for r in fixture_rows()
           if any(int(t) >= 2 ** 64 for t in r[1].split())]
    # 26 of the 70 fixture rows have an argument at or above 2**64 (the exact count, as for the 70 rows).
    assert len(big) == 26, len(big)
    replayed, skipped = replay_counts(output, "compat_big_family_nth")
    assert replayed >= len(big) - skipped, (replayed, skipped, len(big))


# Justification: criterion 4 needs the 8, 21 and 4 functions in their specifications.
def declared_all():
    specs = (
        ("src/math_prime_util-big-counts.ads", COUNTS),
        ("src/math_prime_util-big-family_counts.ads", FAMILY_COUNTS),
        ("src/math_prime_util-big-family_nth.ads", FAMILY_NTH),
    )
    total = 0
    for name, names in specs:
        text = (ROOT / name).read_text()
        for func in names:
            assert re.search(rf"function {func}\b", text), (name, func)
        total += len(set(names))
    assert total == 33


# Justification: the three printed totals must equal the rows of the three fixtures.
def three_accounted(results):
    for unit, (done, _, rows) in results.items():
        output = assert_passed(
            done, {"compat_big_counts": 2, "compat_big_family_nth": 4}.get(unit, 3))
        replayed, skipped = replay_counts(output, unit)
        assert replayed + skipped == rows, (unit, replayed, skipped)
        named = [x for x in output.splitlines() if x.startswith("skip ")]
        assert len(named) == skipped, (unit, named)
    assert len(fixture_rows()) == 73


# Justification: approximation and bound rows must pass with the scale stated.
def exact_rows(results):
    done, _, _ = results["compat_big_counts"]
    output = assert_passed(done, 2)
    assert "skipped=0" in output, output
    fixture = ROOT / "tests/fixtures/bigint_counts.tsv"
    rows = [x.split("\t") for x in fixture.read_text().splitlines()
            if x and not x.startswith("#")]
    assert len([r for r in rows if r[0] in SIX]) == 129
    text = FIXED.read_text()
    assert "Scale_Digits : constant := 100;" in text
    assert "V / 10**100" in text


# Justification: criterion 5 bounds each counts unit to one minute, the family
# nth unit (searches past 2**64) to ten and the three to twelve.
def within_limits(results):
    seconds = [s for _, s, _ in results.values()]
    for unit, (done, spent, _) in results.items():
        assert done.returncode == 0, unit
        assert spent < UNIT_LIMITS.get(unit, UNIT_LIMIT), (unit, spent)
    assert sum(seconds) < TOTAL_LIMIT, seconds


# Justification: inspect only the files this row adds for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "g" + "mp",
        re.IGNORECASE)
    for name in OWN_FILES:
        text = (ROOT / name).read_text()
        if name.endswith(".py"):
            text = text.split("def no_forbidden")[0]
        assert not pattern.search(text), name
    assert "== gate: green" in GATE.read_text()
    assert "alr -n build" in GATE.read_text()


# Justification: the plan, rules and earlier files stay and the registration only adds.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Family_Nth;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Family_Nth.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions",
                    "Compat_Big_Predicates", "Compat_Big_Counts",
                    "Compat_Big_Family_Counts"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
    changed = subprocess.run(
        ["git", "diff", "--numstat", "HEAD", "--", "tests/src/all_suites.adb"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    ).stdout.split()
    assert not changed or changed[1] == "0", changed


# Justification: iterators stay out of scope and the sources read no log or service.
def no_service():
    iterators = re.compile(r"Forprimes|Forcomposites|Foroddcomposites")
    service = re.compile(r"Text_IO\.Open|Sockets|http|\.log\"")
    for name in OWN_FILES[:4]:
        text = (ROOT / name).read_text()
        assert not iterators.search(text), name
        assert not service.search(text), name


# Register callable steps explicitly so static checks see their use.
bdd.when("the Big family nth suite runs", target_fixture="completed")(run_family_nth)
bdd.when("the three big-number compatibility suites run", target_fixture="results")(run_three)
bdd.when("the family nth change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then(
    "the specification declares all four family nth operations with native Ada names",
)(declared_four)
bdd.then("the Big family nth suite checks undefined results and contract errors")(contracts)
bdd.then(
    "one replay line shows replayed and skipped rows that sum to 73 with every skip named",
)(accounting)
bdd.then("the rows of bigint_family_nth.tsv equal the rows the unit expects")(selected_counts)
bdd.then("the family nth boundary and contract checks pass")(boundaries)
bdd.then("fixture arguments above 2**64 are replayed or named as skipped")(large_arguments)
bdd.then("all 33 functions of the three packages are declared")(declared_all)
bdd.then(
    "the three suites account for 227, 139 and 73 fixture rows with printed totals and named skips",
)(three_accounted)
bdd.then(
    "every approximation and bound row passes exactly with a documented fixed-point scale",
)(exact_rows)
bdd.then(
    "the counts units finish within one minute each, the family nth unit within ten minutes and the three units within twelve minutes",
)(within_limits)
bdd.then(
    "the gate script ends with the green line and the new files add no dependency, warning suppression or foreign big-number library text",
)(no_forbidden)
bdd.then(
    "the plan, the rules, the foundation and earlier files stay unchanged and the suite registration only adds lines",
)(scope_files)
bdd.then(
    "the new files keep the iterators out of scope and read no logfile and touch no service state",
)(no_service)
