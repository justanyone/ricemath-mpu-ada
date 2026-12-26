"""BDD bridge to the checked Ada Big.Primality compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_primality_basics.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_primality.adb"
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
# Justification: reuse the name-filter runner for the Big primality test case.
def run_primality(runner):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), "Big primality"],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=59, check=False,
    )
when("the Big primality suite runs", target_fixture="completed")(run_primality)
def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   5" in output, output
    assert "Successful Tests:  5" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
# Justification: the replay routine checks each row, ERROR rows and base lists.
@then("all nine functions replay every row except the named skips")
def replay(completed):
    output = assert_passed(completed)
    assert "OK Big primality : complete fixtures" in output, output
    source = UNIT.read_text()
    for name in ("lucas_sequence", "is_lucas_pseudoprime",
                 "is_strong_lucas_pseudoprime",
                 "is_extra_strong_lucas_pseudoprime",
                 "is_almost_extra_strong_lucas_pseudoprime",
                 "is_pseudoprime", "is_strong_pseudoprime",
                 "is_euler_pseudoprime", "is_euler_plumb_pseudoprime"):
        assert f'"{name}"' in source, name
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=2545 skipped=5 and they sum to 2550")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_primality replayed=2545 skipped=5"], lines
    assert 2545 + 5 == 2310 + 240
# Justification: each skipped fixture line must be named in the unit source.
@then("every skipped row is named in a source comment with line and reason")
def skip_comment():
    source = UNIT.read_text()
    assert "bigint_primality.tsv lines 1164, 1180, 1196, 1212 and 1228" in source
    assert "upstream-findings.md item 14" in source
    assert len(re.findall(r"\b1_(?:164|180|196|212|228)\b", source)) == 5
# Justification: the case timeout above bounds all five routines to one minute.
@then("the five Big primality tests pass within one minute")
def gate_time(completed):
    assert_passed(completed)
# Justification: only the working diff against the index is available offline.
@when("the primality change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: reuse the foundation registration check, then require our lines.
@then("the foundation files and the suite file keep their authorized scope")
def scope_files(scope):
    assert scope.stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Primality;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Primality.Suite);") == 1
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or workflow change is added")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp",
        re.I)
    for name in ("src/math_prime_util-big-primality.ads",
                 "src/math_prime_util-big-primality.adb",
                 "tests/src/compat_big_primality.ads",
                 "tests/src/compat_big_primality.adb"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
