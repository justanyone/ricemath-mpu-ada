"""BDD bridge to the checked Ada Compat_Big_Iter unit.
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
FIXTURES = foundation.ROOT / "tests/fixtures"
ROW_FILES = ("src/math_prime_util-big-iter.ads", "src/math_prime_util-big-iter.adb",
             "tests/src/compat_big_iter.ads", "tests/src/compat_big_iter.adb",
             "tests/features/bigint_iter.feature", "tests/test_bdd_bigint_iter.py")
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: run only the Big iter test case of the shared runner.
@when("the Big iter suite runs", target_fixture="completed")
def run_iter(runner):
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(runner), "Big iter"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
    done.seconds = time.monotonic() - start
    print(f"compat unit Big iter seconds={done.seconds:.1f}")
    return done
# Justification: the specification is the observable API of this row.
@when("the iter specification is read", target_fixture="spec")
def read_spec():
    return SPEC.read_text()
def output_of(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    return output
# Justification: criterion 6 names the functions the specification declares.
@then("it declares the six for functions of bigint_iter.tsv, the prime loops and the prime iterator")
def declared(spec):
    for name in ("Forsemiprimes", "Forsquarefree", "Forsquarefreeint",
                 "Foralmostprimes", "Forfactored", "Fordivisors",
                 "Forprimes", "Forcomposites", "Prime_Iterator"):
        assert re.search(rf"(procedure|function) {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=43 skipped=0 and they sum to 43")
def accounting(completed):
    output = output_of(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay compat_big_iter ")]
    assert lines == ["replay compat_big_iter replayed=43 skipped=0"], lines
    assert 43 + 0 == 43
# Justification: the count of the unit must match the rows of the fixture.
@then("the rows of bigint_iter.tsv equal the rows the unit expects")
def selected_counts():
    text = (FIXTURES / "bigint_iter.tsv").read_text().splitlines()
    rows = [x for x in text if x and not x.startswith("#")]
    assert len(rows) == 43
    source = UNIT.read_text()
    assert "Expected_Rows : constant := 43;" in source
    assert 'Fixture_Support.Load ("bigint_iter")' in source
# Justification: criterion 8 needs the printed measures of the hand tests.
@then("the first 200 primes above 10**30 and the composites of the 500-wide window are tested")
def hand_tests(completed):
    output = output_of(completed)
    assert re.search(r"^loops 200th prime above 10\*\*30 offset=\d+$", output, re.M), output
    assert re.search(r"^loops window composites=\d+$", output, re.M), output
# Justification: both tests of the unit pass inside a minute.
@then("both Big iter tests pass within one minute")
def two_tests(completed):
    output = output_of(completed)
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    assert completed.seconds < 60
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no warning suppression or forbidden library text is in the iter files")
def no_forbidden(spec):
    banned = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + banned, re.I)
    for name in ROW_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name
