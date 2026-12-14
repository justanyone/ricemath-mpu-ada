"""BDD bridge to the checked Ada Big.Iter prime loop tests.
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

scenarios("features/bigint_prime_loops.feature")
SPEC = foundation.ROOT / "src/math_prime_util-big-iter.ads"
UNIT = foundation.ROOT / "tests/src/compat_big_iter.adb"
OWN_FILES = (
    "src/math_prime_util-big-iter.ads",
    "src/math_prime_util-big-iter.adb",
    "tests/src/compat_big_iter.adb",
)
LOOPS = ("Forprimes", "Forcomposites", "Foroddcomposites")
OBJECT_OPS = (
    "Prime_Iterator_Object",
    "Value",
    "Next",
    "Prev",
    "Peek",
    "Rewind",
    "Iterate",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)


# Each test case name is run by itself; the printed time goes to the report.
def run_case(runner, name):
    start = time.monotonic()
    done = run_selected(runner, name)
    print(f"{name} seconds={time.monotonic() - start:.1f}")
    return done


def passed(done, tests):
    output = done.stdout + done.stderr
    assert done.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output


# Justification: run only the Big prime loops test case of the shared runner.
def run_loops(runner):
    return run_case(runner, "Big prime loops")


# Justification: the fixture regression needs the parent test case Big iter.
def run_iter(runner):
    return run_case(runner, "Big iter")


# Justification: only the working diff against the index is available offline.
def inspect_scope():
    return subprocess.run(
        [
            "git",
            "diff",
            "--",
            "src/math_prime_util-big.ads",
            "tests/src/big_fixture_support.ads",
            "alire.toml",
            "alire.lock",
            "tests/alire.toml",
            "tests/alire.lock",
        ],
        cwd=foundation.ROOT,
        capture_output=True,
        text=True,
        timeout=5,
        check=True,
    )


# Justification: criterion 1 needs the three loops, the cursor and the object with Big_Integer.
def declared():
    spec = SPEC.read_text()
    for name in LOOPS:
        assert len(re.findall(rf"procedure {name}\b", spec)) == 2, name
    assert re.search(r"function Prime_Iterator \(Start : BI.Big_Integer", spec)
    assert "type Prime_Cursor is private" in spec
    assert "type Prime_Object is tagged private" in spec
    for name in OBJECT_OPS:
        assert re.search(rf"(function|procedure) {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert not re.search(r"\bU64\b", spec)


# Justification: the interface test compares each operation with the native one.
def interface_test(loops_done):
    output = passed(loops_done, 4)
    assert "OK Big prime loops : interfaces and edge cases" in output, output


# Justification: the test builds the chain by repeated Next_Prime and compares three sources.
def first_200(loops_done):
    output = passed(loops_done, 4)
    assert "OK Big prime loops : first 200 primes above 10**30" in output
    source = UNIT.read_text()
    assert "Chain (200)" in source and "Pr.Next_Prime (P)" in source


# Justification: the window test compares with an independent Is_Prime scan.
def window(loops_done):
    output = passed(loops_done, 4)
    assert "OK Big prime loops : composite loops on the big window" in output
    assert "Ten30 + 500" in UNIT.read_text()


# Justification: the object and cursor are compared with the native ones step by step.
def boundary(loops_done):
    output = passed(loops_done, 4)
    assert "OK Big prime loops : prime iterator boundaries" in output, output


# Justification: the parent replay accounting must stay at 43 rows.
def replay(iter_done):
    output = passed(iter_done, 2)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert lines == ["replay compat_big_iter replayed=43 skipped=0"], lines


# Justification: criterion 5 bounds each new test to one minute.
def within_minute(loops_done):
    output = passed(loops_done, 4)
    times = re.findall(r"^timing .* seconds=\s*([0-9.]+)", output, re.MULTILINE)
    assert len(times) == 4, output
    assert all(float(x) < 60 for x in times), times


# Justification: protected files stay unchanged; the new text has no forbidden construct.
def fixed_rules(scope):
    assert scope.stdout == ""
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + "g" + "mp"
        r"|Text_IO\.(Open|Create)|Petri|\.log\b",
        re.IGNORECASE,
    )
    for name in OWN_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name


# Register the step functions explicitly so static tools see their use.
when("the Big prime loops suite runs", target_fixture="loops_done")(run_loops)
when("the Big iter suite runs", target_fixture="iter_done")(run_iter)
when("the prime loop change scope is inspected", target_fixture="scope")(inspect_scope)
then(
    "the specification declares the prime loops and both iterator APIs with Big_Integer values"
)(declared)
then("the prime loop suite passes the interface test")(interface_test)
then("the first 200 primes test passes and equals the Next_Prime chain")(first_200)
then("the composite window test passes")(window)
then("the boundary test passes")(boundary)
then("one replay line still shows replayed=43 skipped=0")(replay)
then("every prime loop test finishes within one minute")(within_minute)
then(
    "the protected files are unchanged and the prime loop files hold no forbidden construct"
)(fixed_rules)
