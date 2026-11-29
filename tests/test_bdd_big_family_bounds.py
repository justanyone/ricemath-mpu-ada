"""BDD bridge to the checked Ada Big.Family_Bounds compatibility unit.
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
bdd.scenarios("features/big_family_bounds.feature")
ROOT = foundation.ROOT
UNIT = ROOT / "tests/src/compat_big_family_bounds.adb"
SPEC = ROOT / "src/math_prime_util-big-family_bounds.ads"
FIXTURE = ROOT / "tests/fixtures/bigint_family_bounds.tsv"
GATE = ROOT / "tools/gate.sh"
SIX = (
    "Almost_Prime_Count_Approx", "Almost_Prime_Count_Lower",
    "Almost_Prime_Count_Upper", "Nth_Almost_Prime_Approx",
    "Nth_Almost_Prime_Lower", "Nth_Almost_Prime_Upper",
)
POWERS = (
    "Perfect_Power_Count_Approx", "Perfect_Power_Count_Lower",
    "Perfect_Power_Count_Upper", "Nth_Perfect_Power_Approx",
    "Nth_Perfect_Power_Lower", "Nth_Perfect_Power_Upper",
    "Prime_Power_Count_Approx", "Prime_Power_Count_Lower",
    "Prime_Power_Count_Upper", "Nth_Prime_Power_Approx",
    "Nth_Prime_Power_Lower", "Nth_Prime_Power_Upper",
)
BOUNDS = (
    "Inverse_Li", "Lucky_Count_Approx", "Lucky_Count_Lower",
    "Lucky_Count_Upper", "Nth_Lucky_Approx", "Nth_Lucky_Lower",
    "Nth_Lucky_Upper", "Ramanujan_Prime_Count_Approx",
    "Ramanujan_Prime_Count_Lower", "Ramanujan_Prime_Count_Upper",
    "Nth_Ramanujan_Prime_Approx", "Nth_Ramanujan_Prime_Lower",
    "Nth_Ramanujan_Prime_Upper", "Semiprime_Count_Approx",
    "Nth_Semiprime_Approx", "Twin_Prime_Count_Approx",
    "Nth_Twin_Prime_Approx",
)
ALMOST_ROWS = 387
POWER_ROWS = 159
BOUNDS_ROWS = 172
ROWS = ALMOST_ROWS + POWER_ROWS + BOUNDS_ROWS
BODY = ROOT / "src/math_prime_util-big-family_bounds.adb"
FIXED_SPEC = ROOT / "src/math_prime_util-big-fixed.ads"
OWN_FILES = (
    "src/math_prime_util-big-family_bounds.ads",
    "src/math_prime_util-big-family_bounds.adb",
    "tests/src/compat_big_family_bounds.ads",
    "tests/src/compat_big_family_bounds.adb",
    "tests/test_bdd_big_family_bounds.py",
    "tests/features/big_family_bounds.feature",
)
UNIT_LIMIT = 60
# Justification: register the existing foundation Given step without duplicating it.
bdd.given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name):
    """Run one named AUnit suite of the shared runner and time it."""
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=ROOT / "tests", capture_output=True, text=True,
        timeout=300, check=False,
    )
    return done, time.monotonic() - start
def assert_passed(completed, tests=3):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
def almost_rows(names=SIX):
    text = FIXTURE.read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    return [r for r in rows if r[0].lower() in {s.lower() for s in names}]
def replay_counts(output):
    """Return (replayed, skipped) from the one replay line of the unit."""
    pattern = re.compile(
        r"^replay compat_big_family_bounds replayed=(\d+) skipped=(\d+)$")
    found = [pattern.match(x) for x in output.splitlines()]
    found = [m for m in found if m]
    assert len(found) == 1, found
    return int(found[0].group(1)), int(found[0].group(2))
# Justification: run only the Big family bounds test case of the shared runner, timed.
def run_family_bounds(runner):
    done, seconds = run_case(runner, "Big family bounds")
    print(f"compat unit Big family bounds seconds={seconds:.1f}")
    return done, seconds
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
         "src/math_prime_util-big-family_nth.ads",
         "src/math_prime_util-big-family_nth.adb",
         "src/math_prime_util-families.ads",
         "src/math_prime_util-families.adb",
         "tests/src/big_fixture_support.ads",
         "tests/src/big_fixture_support.adb", "alire.toml",
         "alire.lock", "tests/alire.toml", "tests/alire.lock",
         "tests/fixtures", "docs/planning", "PLAN.md", "AGENTS.md"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )
# Justification: criterion 1 needs the six native names and the foundation result types.
def declared_six(scope):
    assert scope.returncode == 0
    spec = SPEC.read_text()
    assert len(set(SIX)) == 6
    for name in SIX:
        result = "Optional_Big" if name.startswith("Nth") else "BI.Big_Integer"
        assert re.search(
            rf"function {name} \(K, N : BI.Big_Integer\)\s+return {result}\b",
            spec), name
    assert "SPARK_Mode => Off" in spec
    assert "package Math_Prime_Util.Big.Family_Bounds" in spec
# Justification: the edge test case of the unit holds the undefined and error checks.
def contracts(runner):
    done, _ = run_case(runner, "Big family bounds")
    output = assert_passed(done)
    assert "OK Big family bounds : edges and errors" in output, output
    source = UNIT.read_text()
    assert "index 0 is undefined" in source
    assert "K above K_Limit" in source
    assert "search step above 2**64" in source
# Justification: the single summary line and the skip lines carry the accounting.
def accounting(completed):
    done, _ = completed
    output = assert_passed(done)
    replayed, skipped = replay_counts(output)
    assert replayed + skipped == ROWS, (replayed, skipped)
    lines = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(lines) == skipped, lines
    for line in lines:
        assert re.match(
            r"^skip tests/fixtures/bigint_family_bounds\.tsv:\d+ \w+ \S+", line
        ), line
# Justification: the count of the unit must match the almost-prime rows of the fixture.
def selected_counts():
    assert len(almost_rows()) == ALMOST_ROWS
    source = UNIT.read_text()
    assert f"Almost_Rows : constant := {ALMOST_ROWS};" in source
    assert ("Expected_Rows : constant := Almost_Rows + Power_Rows"
            " + Bounds_Rows;") in source
    assert 'Fixture_Support.Load ("bigint_family_bounds")' in source
# Justification: criterion 2 counts the 159 power rows of the fixture in the unit.
def power_counts():
    assert len(almost_rows(POWERS)) == POWER_ROWS
    source = UNIT.read_text()
    assert f"Power_Rows : constant := {POWER_ROWS};" in source
    assert "all power rows of bigint_family_bounds.tsv selected" in source
# Justification: criterion 1 needs the twelve power names beside the six almost-prime ones.
def declared_twelve(scope):
    declared_six(scope)
    spec = SPEC.read_text()
    assert len(set(POWERS)) == 12
    for name in POWERS:
        result = "Optional_Big" if name.startswith("Nth") else "BI.Big_Integer"
        assert re.search(
            rf"function {name} \(N : BI.Big_Integer\)\s+return {result}\b",
            spec), name
    assert "Not_A_Number : exception;" in spec
# Justification: criterion 3 bounds the unit to one minute; the times are printed.
def within_limit(completed):
    done, seconds = completed
    output = assert_passed(done)
    assert seconds < UNIT_LIMIT, seconds
    for part in ("replay", "cross checks", "edges"):
        assert f"timing {part} seconds=" in output, (part, output)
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
# Justification: the foundation, fixtures and earlier files stay and the registration only adds.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Family_Bounds;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Family_Bounds.Suite);") == 1
    for earlier in ("Compat_Big_Counts", "Compat_Big_Family_Counts",
                    "Compat_Big_Family_Nth"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
    changed = subprocess.run(
        ["git", "diff", "--numstat", "HEAD", "--", "tests/src/all_suites.adb"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    ).stdout.split()
    assert not changed or changed[1] == "0", changed
# Justification: criterion 4 forbids board reads, logfiles, service state and Petri net changes.
def no_service():
    service = re.compile(
        r"Text_IO\.Open|Sockets|http|\.log\"|/tasks|board|petri", re.IGNORECASE)
    for name in OWN_FILES[:4]:
        text = (ROOT / name).read_text()
        assert not service.search(text), name
    petri = subprocess.run(
        ["git", "status", "--porcelain", "--", "src/petri", "net"],
        cwd=ROOT, capture_output=True, text=True, timeout=5, check=True,
    )
    assert petri.stdout == ""
# Justification: criterion 1 needs the 17 new names beside the 18 earlier ones.
def declared_all(scope):
    declared_twelve(scope)
    spec = SPEC.read_text()
    assert len(set(SIX + POWERS + BOUNDS)) == 35
    for name in BOUNDS:
        result = "Optional_Big" if name.startswith("Nth") else "BI.Big_Integer"
        assert re.search(
            rf"function {name} \(N : BI.Big_Integer\)\s+return {result}\b",
            spec), name
    assert len(re.findall(r"^   function \w+ \(", spec, re.MULTILINE)) == 35
# Justification: criterion 2 counts the 172 rows of the seventeen functions in the unit.
def bounds_counts():
    assert len(almost_rows(BOUNDS)) == BOUNDS_ROWS
    assert len(almost_rows(SIX + POWERS + BOUNDS)) == ROWS == 718
    source = UNIT.read_text()
    assert f"Bounds_Rows : constant := {BOUNDS_ROWS};" in source
    assert "all rows of the seventeen functions selected" in source
# Justification: criterion 3 checks references and definitions as rg would, without rg.
def helpers_reused(scope):
    assert scope.returncode == 0
    body = BODY.read_text()
    assert "with Math_Prime_Util.Big.Fixed;" in body
    assert "package Fx renames Math_Prime_Util.Big.Fixed;" in body
    for call in ("Fx.Li (", "Fx.Ln (", "Fx.Mul (", "Fx.From_Int (",
                 "Fx.To_Int (", "Bc.Prime_Count_Lower (",
                 "Bc.Prime_Count_Upper (", "Bc.Nth_Prime_Lower (",
                 "Bc.Nth_Prime_Upper ("):
        assert call in body, call
    assert "private package Math_Prime_Util.Big.Fixed" in FIXED_SPEC.read_text()
    sources = {p.name: p.read_text()
               for p in sorted((ROOT / "src").glob("math_prime_util-big*.adb"))}
    owners = {"Li": "math_prime_util-big-fixed.adb",
              "Ln": "math_prime_util-big-fixed.adb",
              "Atanh": "math_prime_util-big-fixed.adb",
              "Prime_Count_Lower": "math_prime_util-big-counts.adb",
              "Prime_Count_Upper": "math_prime_util-big-counts.adb",
              "Nth_Prime_Lower": "math_prime_util-big-counts.adb",
              "Nth_Prime_Upper": "math_prime_util-big-counts.adb"}
    for helper, owner in owners.items():
        pattern = re.compile(rf"^\s*function {helper} \(.*\bis\b",
                             re.MULTILINE)
        found = [name for name, text in sources.items()
                 if pattern.search(text)]
        assert found == [owner], (helper, found)
    assert not re.search(r"function (Atanh|Ln|Li) ", body)
# Register callable steps explicitly so static checks see their use.
bdd.when("the Big family bounds suite runs", target_fixture="completed")(run_family_bounds)
bdd.when("the family bounds change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then(
    "the specification declares all six almost-prime functions with native Ada names and foundation results",
)(declared_six)
bdd.then("the Big family bounds suite checks undefined results and contract errors")(contracts)
bdd.then(
    "one replay line shows replayed and skipped rows that sum to 718 with every skip named",
)(accounting)
bdd.then("the almost-prime rows of bigint_family_bounds.tsv equal the rows the unit expects")(selected_counts)
bdd.then("the power rows of bigint_family_bounds.tsv equal the rows the unit expects")(power_counts)
bdd.then(
    "the specification declares all twelve power functions with native Ada names and keeps the six almost-prime declarations",
)(declared_twelve)
bdd.then(
    "the family bounds unit finishes within one minute and prints its measured times",
)(within_limit)
bdd.then(
    "the gate script ends with the green line and the new files add no warning suppression or foreign big-number library text",
)(no_forbidden)
bdd.then(
    "the foundation, the fixtures and the earlier files stay unchanged and the suite registration only adds lines",
)(scope_files)
bdd.then(
    "the new files read no task board, no logfile and no service state and add no Petri net change",
)(no_service)
bdd.then(
    "the specification declares all 35 family-bound functions with native Ada names and foundation results",
)(declared_all)
bdd.then(
    "the rows of the seventeen new functions of bigint_family_bounds.tsv equal the rows the unit expects",
)(bounds_counts)
bdd.then(
    "the Family_Bounds body calls the shared fixed-point and count helpers and each reused helper has one definition",
)(helpers_reused)
