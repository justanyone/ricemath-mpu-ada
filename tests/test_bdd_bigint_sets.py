"""BDD bridge to the checked Ada Compat_Big_Sets unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""

import re
import subprocess
import time

import pytest

# These optional bridges require the dependencies in tests/requirements.txt.
# Check before shared step imports, which also depend on pytest-bdd.
bdd = pytest.importorskip("pytest_bdd", reason="install tests/requirements.txt")
given, scenarios, then, when = bdd.given, bdd.scenarios, bdd.then, bdd.when

import test_bdd_big_foundation as foundation
from bdd_steps import run_selected

scenarios("features/bigint_sets.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_sets.adb"
ROW_FILES = (
    "tests/src/compat_big_sets.ads",
    "tests/src/compat_big_sets.adb",
    "tests/features/bigint_sets.feature",
    "tests/test_bdd_bigint_sets.py",
)


# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)


# Justification: run only the Big sets test case of the shared runner.
@when("the Big sets suite runs", target_fixture="completed")
def run_sets(runner):
    start = time.monotonic()
    done = run_selected(runner, "Big sets")
    done.seconds = time.monotonic() - start
    print(f"compat unit Big sets seconds={done.seconds:.1f}")
    return done


def output_of(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    return output


# Justification: only the working diff against the index is available offline.
@when("the sets change scope is inspected", target_fixture="scope")
def inspect_scope():
    def diff(*paths, unified=3):
        return subprocess.run(
            ["git", "diff", f"-U{unified}", "--", *paths],
            cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
            check=True).stdout
    return {
        "protected": diff("src/math_prime_util-big.ads",
                          "tests/src/big_fixture_support.ads",
                          "alire.toml", "alire.lock", "tests/alire.toml",
                          "tests/alire.lock"),
        "suites": diff("tests/src/all_suites.adb", unified=0),
        "vec": diff("src/math_prime_util-vec.ads",
                    "src/math_prime_util-vec.adb", unified=0),
    }


# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows replayed=1530 skipped=52 and they sum to 1582")
def accounting(completed):
    output = output_of(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay compat_big_sets ")]
    assert lines == ["replay compat_big_sets replayed=1530 skipped=52"], lines
    assert 1530 + 52 == 1582


# Justification: each skip line names fixture, line, function and reason.
@then("every skipped row is named by fixture, line and reason")
def skips_named(completed):
    output = output_of(completed)
    skips = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(skips) == 52, len(skips)
    for line in skips:
        assert re.match(r"skip bigint_sets\.tsv:\d+ \w+: \S", line), line


# Justification: criterion 2 counts the 72 rows the native replay cannot hold.
@then("the replay counts 72 setbinop rows with arguments above U64")
def above_u64(completed):
    output = output_of(completed)
    pattern = r"^replay beyond-u64 rows=\d+ setbinop=72$"
    assert re.search(pattern, output, re.MULTILINE), output


# Justification: criterion 3 bounds the unit to two passing tests in a minute.
@then("both Big sets tests pass within one minute")
def two_tests(completed):
    output = output_of(completed)
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    assert completed.seconds < 60


# Justification: the edge cases live in the unit; check that they are there.
@then("the unit checks empty, duplicate, order, relation, sumset and error cases")
def edge_cases():
    text = UNIT.read_text()
    for needle in ("vecmin of empty is undef", "Vecmin of an empty vector is an error",
                   "uniq keeps first occurrences", "reverse sort",
                   "equal sets in any order", "sumset above 64 bits",
                   "negative vecmex", "non-positive vecpmex"):
        assert needle in text, needle


# Justification: protected files stay unchanged and no new package appears.
@then("the protected foundation files are unchanged and no set or vector package is added")
def protected(scope):
    assert scope["protected"] == ""
    listing = subprocess.run(
        ["git", "ls-files", "--others", "--cached", "src"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True).stdout.split()
    assert not [x for x in listing if re.search(r"(set|vector|vec)", x)
                and x not in ("src/math_prime_util-vec.ads",
                              "src/math_prime_util-vec.adb",
                              "src/math_prime_util-vec-folds.ads",
                              "src/math_prime_util-vec-folds.adb")], listing


# Justification: registration and Vec edits are additions only.
@then("the suite registration and the Vec edits only add lines")
def additive(scope):
    for key in ("suites", "vec"):
        removed = [x for x in scope[key].splitlines()
                   if x.startswith("-") and not x.startswith("---")]
        assert removed == [], (key, removed)
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Sets;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Sets.Suite);") == 1


# Justification: inspect only the files this row adds for forbidden constructs.
@then("no warning suppression or forbidden library text is in the files of this row")
def no_forbidden():
    banned = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + banned, re.IGNORECASE)
    for name in ROW_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name


# Justification: the unit asserts only the Test_Timing processor limit and prints its time.
@then("the unit finishes under 60 seconds and asserts no smaller limit")
def time_limit(completed):
    output_of(completed)
    assert completed.seconds < 60
    assert "Test_Timing.Limit_Seconds" in UNIT.read_text()
    assert re.search(r"^timing replay seconds=", completed.stdout, re.MULTILINE)
