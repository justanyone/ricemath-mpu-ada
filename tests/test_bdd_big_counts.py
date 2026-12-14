"""BDD bridge to the checked Ada Big.Counts compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time

import pytest

bdd = pytest.importorskip("pytest_bdd", reason="BDD scenarios require pytest-bdd")
import test_bdd_big_foundation as foundation

bdd.scenarios("features/big_counts.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_counts.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-counts.ads"
FIXED = foundation.ROOT / "src/math_prime_util-big-fixed.ads"
FIXTURE = foundation.ROOT / "tests/fixtures/bigint_counts.tsv"
OPERATIONS = (
    "Is_Polygonal", "Nth_Prime", "Nth_Prime_Approx", "Nth_Prime_Lower",
    "Nth_Prime_Upper", "Prime_Count_Approx", "Prime_Count_Lower",
    "Prime_Count_Upper",
)
SIX = ("nth_prime_approx", "nth_prime_lower", "nth_prime_upper",
       "prime_count_approx", "prime_count_lower", "prime_count_upper")
# Justification: register the existing foundation Given step without duplicating it.
bdd.given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big counts test case of the shared runner.
def run_counts(runner):
    return run_case(runner, "Big counts")
def assert_passed(completed, tests=2):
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
         "src/math_prime_util-big.adb", "tests/src/big_fixture_support.ads",
         "tests/src/big_fixture_support.adb", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock", "tests/fixtures",
         "PLAN.md", "AGENTS.md"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all eight names in the specification.
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 8
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Optional_Big" in spec
# Justification: the edge test case of the unit holds the undefined and error checks.
def contracts(runner):
    output = assert_passed(run_case(runner, "Big counts"))
    assert "OK Big counts : edges and errors" in output, output
    source = UNIT.read_text()
    assert "nth_prime 0 undefined" in source
    assert "k below 3 fails" in source
# Justification: the single summary line carries the accounting of all rows.
def accounting(completed, unit="compat_big_counts", replayed=251, skipped=0, tests=2):
    output = assert_passed(completed, tests=tests)
    lines = [x for x in output.splitlines() if x.startswith(f"replay {unit} ")]
    assert lines == [f"replay {unit} replayed={replayed} skipped={skipped}"], lines
# Justification: the count of the unit must match the rows of the fixture.
def selected_counts():
    assert len(fixture_rows()) == 251
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 251" in source
    assert 'Fixture_Support.Load ("bigint_counts")' in source
# Justification: criterion 3 needs the six estimate functions replayed exactly.
def six_functions(completed):
    output = assert_passed(completed)
    rows = [r for r in fixture_rows() if r[0] in SIX]
    assert len(rows) == 129
    assert "skipped=0" in output, output
# Justification: criterion 3 needs the decimal scale stated in the private package.
def scale_stated():
    text = FIXED.read_text()
    assert "private package Math_Prime_Util.Big.Fixed" in text
    assert "10**100" in text and "Scale_Digits : constant := 100" in text
# Justification: the edge case covers boundaries and the next_prime chain above 2**64.
def boundaries(completed):
    output = assert_passed(completed)
    assert "OK Big counts : edges and errors" in output, output
# Justification: fixture arguments above 2**64 must be part of the replay.
def large_arguments():
    big = [r for r in fixture_rows() if len(r[1].split()[0]) > 20]
    assert len(big) > 100
# Justification: criterion 5 bounds the counts compat unit to one minute.
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_case(runner, "Big counts"))
    seconds = time.monotonic() - start
    print(f"compat unit Big counts seconds={seconds:.1f}")
    assert seconds < 60
# Justification: inspect only the files this row adds for forbidden constructs.
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "g" + "mp",
        re.IGNORECASE)
    for name in ("src/math_prime_util-big-counts.ads",
                 "src/math_prime_util-big-counts.adb",
                 "src/math_prime_util-big-fixed.ads",
                 "src/math_prime_util-big-fixed.adb",
                 "tests/src/compat_big_counts.ads",
                 "tests/src/compat_big_counts.adb",
                 "tests/test_bdd_big_counts.py",
                 "tests/features/big_counts.feature"):
        text = (foundation.ROOT / name).read_text()
        if name.endswith(".py"):
            text = text.split("def no_forbidden")[0]
        assert not pattern.search(text), name
# Justification: the foundation files stay unchanged and registration is additive.
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Counts;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Counts.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions",
                    "Compat_Big_Predicates"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: the new sources must not read logs or call a service.
def no_service():
    pattern = re.compile(r"Text_IO\.Open|Sockets|http|\.log\"")
    for name in ("src/math_prime_util-big-counts.adb",
                 "src/math_prime_util-big-fixed.adb",
                 "tests/src/compat_big_counts.adb"):
        assert not pattern.search((foundation.ROOT / name).read_text()), name


bdd.when("the Big counts suite runs", target_fixture="completed")(run_counts)
bdd.when("the counts change scope is inspected", target_fixture="scope")(inspect_scope)
bdd.then("the specification declares all eight counts operations with native Ada names")(declared)
bdd.then("the Big counts suite checks undefined results and contract errors")(contracts)
bdd.then("one replay line shows replayed=251 skipped=0 and they sum to 251")(accounting)
bdd.then("the rows of bigint_counts.tsv equal the rows the unit expects")(selected_counts)
bdd.then("the six approximation and bound functions have 129 fixture rows and none is skipped")(six_functions)
bdd.then("the private fixed-point package states its decimal scale")(scale_stated)
bdd.then("the boundary and large-argument checks pass")(boundaries)
bdd.then("fixture arguments above 2**64 are replayed")(large_arguments)
bdd.then("the counts compat unit passes within one minute")(within_minute)
bdd.then("no dependency, warning suppression or foreign big-number library text is added by the counts files")(no_forbidden)
bdd.then("the foundation and earlier family files and the counts suite registration keep their authorized scope")(scope_files)
bdd.then("the counts files read no logfile and touch no service state")(no_service)


# Justification: verify exact wide-bound replay and per-call timing together.
@bdd.then("all eight bounds with at least 100 input digits match their fixtures within one minute")
def wide_bounds(completed):
    output = assert_passed(completed)
    timings = re.findall(
        r"timing prime_count_(?:lower|upper) digits=\s*(\d+) seconds=\s*([0-9.]+)",
        output,
    )
    assert len(timings) == 8, output
    assert all(int(digits) >= 100 and float(seconds) < 60
               for digits, seconds in timings), output
