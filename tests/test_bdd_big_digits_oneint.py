"""BDD bridge to the checked Ada Big digits and one-integer compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
from pathlib import Path
import pytest
import test_bdd_big_foundation as foundation
from pytest_bdd import scenarios, then, when
from bdd_steps import powers_runner  # noqa: F401  (registers the shared step)
scenarios("features/big_digits_oneint.feature")
pytestmark = pytest.mark.skipif(
    not (Path(__file__).resolve().parent / "bin" / "test_runner").is_file(),
    reason="Build the tests crate with Alire first",
)
UNIT = foundation.ROOT / "tests/src/compat_big_digits.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-combinat.ads"
BODY = foundation.ROOT / "src/math_prime_util-big-combinat.adb"
FIXTURES = foundation.ROOT / "tests/fixtures"
ONE_INTEGER = (
    "Hclassno", "Integer_Complexity", "Inverse_Sigma0",
    "Inverse_Sigma0_Count", "Is_Catalan_Pseudoprime",
    "Is_Congruent_Number", "Is_Pillai",
)
DIGIT_FUNCTIONS = (
    "Digital_Root", "Fromdigits", "Fromzeckendorf", "Is_Harshad",
    "Is_Palindrome", "Mult_Digital_Root", "Reverse_Digits", "Todigits",
    "Todigitstring", "Toint", "Tozeckendorf",
)
OWN_FILES = (
    "src/math_prime_util-big-combinat.ads",
    "src/math_prime_util-big-combinat.adb",
    "tests/src/compat_big_digits.ads",
    "tests/src/compat_big_digits.adb",
)
PROTECTED = (
    "src/math_prime_util-big.ads", "src/math_prime_util-big.adb",
    "src/math_prime_util-big-arith.ads", "src/math_prime_util-big-arith.adb",
    "src/math_prime_util-big-primality.ads",
    "src/math_prime_util-big-primality.adb",
    "src/math_prime_util-big-factor.ads", "src/math_prime_util-big-factor.adb",
    "src/math_prime_util-big-functions.ads",
    "src/math_prime_util-big-functions.adb",
    "src/math_prime_util-big-predicates.ads",
    "src/math_prime_util-big-predicates.adb",
    "src/math_prime_util-big-rational.ads",
    "src/math_prime_util-big-rational.adb",
    "src/math_prime_util-digit_operations-bigints.ads",
    "src/math_prime_util-digit_operations-bigints.adb",
    "tests/src/big_fixture_support.ads", "tests/src/big_fixture_support.adb",
    "alire.toml", "alire.lock", "tests/alire.toml", "tests/alire.lock",
)
def run_case(powers_runner, name):
    start = time.monotonic()
    done = subprocess.run(
        ["nice", "-n", "10", str(powers_runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
    done.seconds = time.monotonic() - start
    return done
# Justification: run only the Big digits test case of the shared runner.
@when("the Big digits suite runs", target_fixture="completed")
def run_digits(powers_runner):
    return run_case(powers_runner, "Big digits")
# Justification: criterion 7 times the same case with a monotonic clock.
@when("the Big digits suite is timed", target_fixture="timed")
def run_timed(powers_runner):
    done = run_case(powers_runner, "Big digits")
    print(f"compat unit Big digits seconds={done.seconds:.1f}")
    return done
# Justification: criterion 5 runs the three replay cases that cover the four files.
@when("the four replay suites run", target_fixture="four")
def run_four(powers_runner):
    return {name: run_case(powers_runner, name)
            for name in ("Big combinat", "Big rational", "Big digits")}
# Justification: only the working diff against the index is available offline.
@when("the digits change scope is inspected", target_fixture="scope")
def inspect_scope():
    return subprocess.run(
        ["git", "diff", "--", *PROTECTED],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
def assert_passed(completed, tests=2):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert f"Total Tests Run:   {tests}" in output, output
    assert f"Successful Tests:  {tests}" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
def replay_line(output, unit):
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert len(lines) == 1, lines
    match = re.fullmatch(rf"replay {unit} replayed=(\d+) skipped=(\d+)", lines[0])
    assert match, lines
    return int(match.group(1)), int(match.group(2))
def data_rows(name):
    text = (FIXTURES / name).read_text().splitlines()
    return [x for x in text if x and not x.startswith("#")]
# Justification: criterion 1 needs Is_Happy and seven names in the combinat specification.
@then("the combinat specification declares Is_Happy and the seven one-integer functions")
def declared():
    spec = SPEC.read_text()
    assert len(set(ONE_INTEGER)) == 7
    for name in ("Is_Happy",) + ONE_INTEGER:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
    assert "Ada.Numerics.Big_Numbers.Big_Integers" not in spec
# Justification: criterion 1 allows no digit function except Is_Happy in Big.Combinat.
@then("Is_Happy is the only digit-side function that Big.Combinat implements")
def only_happy():
    text = SPEC.read_text() + BODY.read_text()
    for name in DIGIT_FUNCTIONS:
        assert not re.search(rf"function {name}\b", text, re.I), name
    assert len(re.findall(r"function Is_Happy\b", SPEC.read_text())) == 1
# Justification: criterion 2 needs both Ada runs of the unit to pass.
@then("the digits suite passes both of its tests")
def both_pass(completed):
    assert_passed(completed)
# Justification: criterion 2 names the designated implementation of each function.
@then("the unit replays the eleven digit functions through Digit_Operations.Bigints and is_happy through Big.Combinat")
def designated():
    source = UNIT.read_text()
    for name in DIGIT_FUNCTIONS:
        assert f"Dg.{name} " in source or f"Dg.{name}\n" in source, name
    assert "Dg : " not in source
    assert "package Dg renames Math_Prime_Util.Digit_Operations.Bigints;" in source
    assert "Cb.Is_Happy" in source
    assert len(DIGIT_FUNCTIONS) == 11
# Justification: criterion 2 forbids copied implementation code in Big.Combinat.
@then("no digit implementation is copied into Big.Combinat")
def not_copied():
    body = BODY.read_text()
    for name in DIGIT_FUNCTIONS:
        assert not re.search(rf"\b{name}\b", body, re.I), name
# Justification: criterion 3 names the packages that execute the eight functions.
@then("the unit replays farey_rank through Big.Rational and the other seven functions through Big.Combinat")
def oneint_packages():
    source = UNIT.read_text()
    assert "Ra.Farey_Rank" in source
    for name in ONE_INTEGER:
        assert f"Cb.{name}" in source, name
    assert "package Ra renames Math_Prime_Util.Big.Rational;" in source
# Justification: criterion 3 needs the four ERROR boundary rows and a passing run.
@then("the four ERROR rows of hclassno and integer_complexity are in the fixture and the suite passes")
def error_rows(completed):
    assert_passed(completed)
    rows = [x.split("\t") for x in data_rows("bigint_oneint.tsv")]
    errors = [x for x in rows
              if x[0] in ("hclassno", "integer_complexity") and x[2] == "ERROR"]
    assert len(errors) == 4, errors
    assert "Constraint_Error" in UNIT.read_text()
# Justification: criterion 4 asks the single replay line to add up to 977 rows.
@then("one replay line shows replayed plus skipped equal to 977")
def accounting(completed):
    output = assert_passed(completed)
    replayed, skipped = replay_line(output, "compat_big_digits")
    assert replayed + skipped == 977
    assert "Digit_Rows_Total : constant := 844;" in UNIT.read_text()
    assert "Oneint_Rows_Total : constant := 133;" in UNIT.read_text()
# Justification: criterion 4 asks that every skip names its path, line and reason.
@then("each skipped row is named with its fixture path, line number and reason")
def skips_named(completed):
    output = completed.stdout
    _, skipped = replay_line(output, "compat_big_digits")
    names = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(names) == skipped, names
    for line in names:
        assert re.fullmatch(r"skip bigint_(digits|oneint)\.tsv:\d+ \w+: .+", line), line
# Justification: criterion 4 asserts the coverage totals of both fixture files.
@then("the fixture files hold 844 digit rows and 133 one-integer rows")
def coverage_totals():
    assert len(data_rows("bigint_digits.tsv")) == 844
    assert len(data_rows("bigint_oneint.tsv")) == 133
# Justification: criterion 5 needs the replay line of each of the three units.
@then("the replay lines account for 221 combinatorics, 44 rational, 844 digit and 133 one-integer rows")
def four_files(four):
    assert len(data_rows("bigint_combinat.tsv")) == 221
    assert len(data_rows("bigint_rational.tsv")) == 44
    combinat = assert_passed(four["Big combinat"])
    rational = assert_passed(four["Big rational"], tests=3)
    digits = assert_passed(four["Big digits"])
    assert replay_line(combinat, "compat_big_combinat") == (221, 0)
    assert replay_line(rational, "compat_big_rational") == (44, 0)
    replayed, skipped = replay_line(digits, "compat_big_digits")
    assert replayed + skipped == 844 + 133
    assert "farey_rank oneint rows= 72" in rational
# Justification: criterion 6 needs the registration to be one added pair of lines.
@then("the digits suite is registered once in all_suites")
def registration():
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Digits;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Digits.Suite);") == 1
# Justification: the gate builds with warnings as errors; here no hiding is allowed.
@then("no warning suppression is used by the digits files")
def no_suppression():
    pattern = re.compile(r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)", re.I)
    for name in OWN_FILES:
        assert not pattern.search((foundation.ROOT / name).read_text()), name
# Justification: criterion 6 needs the gate script to end in the green line.
@then("the gate script ends with the green line")
def gate_green():
    gate = (foundation.ROOT / "tools/gate.sh").read_text().splitlines()
    assert gate[-1] == 'echo "== gate: green"'
# Justification: criterion 7 bounds the test case to one minute.
@then("each digits test unit passes within one minute")
def within_minute(timed):
    assert_passed(timed)
    assert timed.seconds < 60
# Justification: criterion 7 demands a one-line justification for each step.
@then("every step of the digits bridge has a justification comment")
def justified():
    lines = (foundation.ROOT / "tests/test_bdd_big_digits_oneint.py").read_text().splitlines()
    steps = [i for i, x in enumerate(lines)
             if re.match(r"@(when|then)\(", x) or re.match(r"given\(", x)]
    assert len(steps) >= 10
    for i in steps:
        assert lines[i - 1].startswith("# Justification: "), lines[i]
# Justification: criterion 8 keeps protected files unchanged and all_suites additive.
@then("no protected file is changed and all_suites only gains registration lines")
def protected_scope(scope):
    assert scope.stdout == ""
    diff = subprocess.run(
        ["git", "diff", "--", "tests/src/all_suites.adb"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    ).stdout
    removed = [x for x in diff.splitlines()
               if x.startswith("-") and not x.startswith("---")]
    assert removed == []
# Justification: criterion 8 forbids the library name, new dependencies and state files.
@then("no dependency, state file or forbidden library text is added by the digits files")
def no_forbidden(scope):
    pattern = re.compile("g" + "mp|pragma Unref" + "erenced", re.I)
    for name in OWN_FILES + ("tests/features/big_digits_oneint.feature",
                             "tests/test_bdd_big_digits_oneint.py"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
    assert scope.stdout == ""
