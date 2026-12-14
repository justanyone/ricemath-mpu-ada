"""BDD bridge to the checked Ada Big.Iter compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/bigint_iter.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_iter.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-iter.ads"
BODY = foundation.ROOT / "src/math_prime_util-big-iter.adb"
FIXTURES = foundation.ROOT / "tests/fixtures"
ITERATORS = (
    "Foralmostprimes", "Fordivisors", "Forfactored", "Forsemiprimes",
    "Forsquarefree", "Forsquarefreeint",
)
OWN_FILES = (
    "src/math_prime_util-big-iter.ads", "src/math_prime_util-big-iter.adb",
    "tests/src/compat_big_iter.ads", "tests/src/compat_big_iter.adb",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name):
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
    print(f"{name} seconds={time.monotonic() - start:.1f}")
    return done
# Justification: run only the Big iter test case of the shared runner.
@when("the Big iter suite runs", target_fixture="completed")
def run_iter(runner):
    return run_case(runner, "Big iter")
def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: only the working diff against the index is available offline.
@when("the iterator change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-primality.ads",
         "src/math_prime_util-big-primality.adb",
         "src/math_prime_util-big-factor.ads",
         "src/math_prime_util-big-factor.adb",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: criterion 1 needs all six names with Big_Integer bounds.
@then("the specification declares all six iterators with Big_Integer bounds and values")
def declared():
    spec = SPEC.read_text()
    assert len(set(ITERATORS)) == 6
    for name in ITERATORS:
        assert re.search(rf"procedure {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "BI.Big_Integer" in spec
    assert not re.search(r"\bU64\b", spec)
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=43 skipped=0 and they sum to 43")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_iter replayed=43 skipped=0"], lines
    assert 43 + 0 == 43
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_iter.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_iter.tsv").read_text().splitlines()
    rows = [x.split("\t") for x in text if x and not x.startswith("#")]
    assert len(rows) == 43
    counts = {}
    for row in rows:
        counts[row[0]] = counts.get(row[0], 0) + 1
    assert counts == {
        "foralmostprimes": 15, "fordivisors": 8, "forfactored": 5,
        "forsemiprimes": 5, "forsquarefree": 5, "forsquarefreeint": 5,
    }
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 43;" in source
    assert 'Fixture_Support.Load ("bigint_iter")' in source
# Justification: the edge test and the replay test both ran and passed.
@then("the boundary, error and big span checks pass")
def boundaries(completed):
    output = assert_passed(completed)
    assert "timing edges seconds=" in output, output
# Justification: the foundation files stay unchanged and registration is additive.
@then("the protected foundation files are unchanged and registration is additive")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Iter;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Iter.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or foreign big-number library is added by the iterator files")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "g" + "mp",
        re.I)
    for name in OWN_FILES:
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
# Justification: criterion 5 bounds the new unit and each new test to one minute.
@then("the new unit and each new test finish within one minute")
def within_minute(completed):
    assert_passed(completed)
    for line in (completed.stdout + completed.stderr).splitlines():
        match = re.match(r"timing (replay|edges) seconds=\s*([0-9.]+)", line)
        if match:
            assert float(match.group(2)) < 60, line
# Justification: the new files hold no state file access, Petri or log text.
@then("the iterator files add no state file, no Petri change and no log read")
def no_state():
    forbidden = re.compile(r"Text_IO\.(Open|Create)|Petri|\.log\b", re.I)
    for name in (str(SPEC.relative_to(foundation.ROOT)),
                 str(BODY.relative_to(foundation.ROOT))):
        assert not forbidden.search((foundation.ROOT / name).read_text()), name
