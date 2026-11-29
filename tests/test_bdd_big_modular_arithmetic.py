"""BDD bridge to the checked Ada Big.Modular compatibility unit.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time
import test_bdd_big_foundation as foundation
from pytest_bdd import given, scenarios, then, when
scenarios("features/big_modular_arithmetic.feature")
UNIT = foundation.ROOT / "tests/src/compat_big_modular.adb"
SPEC = foundation.ROOT / "src/math_prime_util-big-modular.ads"
FIXTURES = foundation.ROOT / "tests/fixtures"
# The binomialmod rows of bigint_modular.tsv that PP.pm cannot compute
# (entry 8 of docs/upstream-findings.md) are named skips of the unit.
BINOMIAL_SKIPS = 34
OPERATIONS = (
    "Binomialmod", "Chinese", "Chinese2", "Factorialmod", "Lucasumod",
    "Lucasvmod", "Lucasuvmod", "Muladdmod", "Mulsubmod", "Negmod", "Submod",
)
# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)
def run_case(runner, name="Big mod helpers"):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), name],
        cwd=foundation.ROOT / "tests", capture_output=True, text=True,
        timeout=119, check=False,
    )
# Justification: run only the Big modular helpers test case of the shared runner.
@when("the Big modular helpers suite runs", target_fixture="completed")
def run_modular(runner):
    return run_case(runner)
def assert_passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Total Tests Run:   2" in output, output
    assert "Successful Tests:  2" in output, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    return output
def rows(name, functions):
    text = (FIXTURES / name).read_text().splitlines()
    parts = [x.split("\t") for x in text if x and not x.startswith("#")]
    return [p for p in parts if p[0] in functions]
# Justification: criterion 1 needs all 11 names in the specification.
@then("the specification declares the 11 modular operations with native Ada names")
def declared():
    spec = SPEC.read_text()
    assert len(set(OPERATIONS)) == 11
    for name in OPERATIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec
# Justification: the accounting line and the fixture counts must agree.
@then("the foundational rows of bigint_modular.tsv and bigint_modhelpers.tsv are replayed and the 34 binomialmod rows of finding 8 are named skips")
def foundational(completed):
    output = assert_passed(completed)
    assert len(rows("bigint_modular.tsv", {
        "binomialmod", "chinese", "factorialmod", "lucasumod",
        "lucasvmod"})) == 623
    errors = [p for p in rows("bigint_modular.tsv", {"binomialmod"})
              if p[2:] == ["ERROR"]]
    assert len(errors) == BINOMIAL_SKIPS
    assert len(rows("bigint_modhelpers.tsv", {
        "chinese2", "lucasuvmod", "muladdmod", "mulsubmod", "negmod",
        "submod"})) == 18
    assert (f"rows foundation bigint_modular={623 - BINOMIAL_SKIPS} "
            "bigint_modhelpers=18") in output
    assert (f"skips foundation binomialmod named {BINOMIAL_SKIPS} "
            "(finding 8)") in output
    named = [x for x in output.splitlines()
             if x.startswith("named skip bigint_modular.tsv:")]
    assert len(named) == BINOMIAL_SKIPS, named
    assert all(" binomialmod finding 8 of docs/upstream-findings.md" in x
               for x in named), named
# Justification: the edge cases of the unit run in the same checked suite.
@then("the signed and zero modulus edge cases pass")
def edges(completed):
    assert "OK Big mod helpers : edges and errors" in assert_passed(completed)
def wide_counts():
    counts = {"arith": 0, "owner": 0, "excluded": 0}
    for p in rows("modular.tsv", {"addmod", "mulmod", "powmod", "divmod",
                                  "submod", "muladdmod", "mulsubmod"}):
        args = p[1].split(" ")
        if all(a.isdigit() and int(a) < 2**64 for a in args):
            counts["excluded"] += 1
        elif p[0] in ("addmod", "mulmod", "powmod", "divmod"):
            counts["arith"] += 1
        else:
            counts["owner"] += 1
    return counts
# Justification: the wide split of modular.tsv is recomputed independently.
@then("the wide addmod, mulmod, powmod and divmod rows of modular.tsv use Big.Arith")
def wide_arith(completed):
    output = assert_passed(completed)
    assert f"Big.Arith={wide_counts()['arith']} " in output, output
@then("the wide submod, muladdmod and mulsubmod rows use Big.Modular")
def wide_owner(completed):
    output = assert_passed(completed)
    assert f"Big.Modular={wide_counts()['owner']} " in output, output
@then("the rows whose arguments all fit U64 are excluded from the wide replay")
def wide_excluded(completed):
    output = assert_passed(completed)
    assert f"excluded_u64={wide_counts()['excluded']}" in output, output
# Justification: the single summary line carries the accounting of all rows.
@then("one replay line shows the replayed and skipped counts and covers the selected fixture rows")
def accounting(completed):
    output = assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    assert len(lines) == 1, lines
    counts = wide_counts()
    foundation_rows = (623 - BINOMIAL_SKIPS + 18 + counts["arith"]
                       + counts["owner"])
    assert foundation_rows == 6842
    # Rows of the roots unit are counted by test_bdd_big_modular_roots.py.
    match = re.fullmatch(
        r"replay compat_big_modular replayed=(\d+) skipped=(\d+)", lines[0])
    assert match and int(match.group(1)) >= foundation_rows, lines
    source = UNIT.read_text()
    assert 'Fixture_Support.Load ("bigint_modular")' in source
    assert 'Fixture_Support.Load ("bigint_modhelpers")' in source
    assert 'Fixture_Support.Load ("modular")' in source
# Justification: criterion 3 bounds the unit run to one minute.
@then("the unit passes within one minute")
def within_minute(runner):
    start = time.monotonic()
    assert_passed(run_case(runner))
    seconds = time.monotonic() - start
    print(f"compat unit Big mod helpers seconds={seconds:.1f}")
    assert seconds < 60
# Justification: only the working diff against the index is available offline.
def protected_diff():
    return subprocess.run(
        ["git", "diff", "--", "src/math_prime_util-big.ads",
         "src/math_prime_util-big-arith.ads",
         "src/math_prime_util-big-arith.adb",
         "src/math_prime_util-big-primality.ads",
         "src/math_prime_util-big-primality.adb",
         "src/math_prime_util-big-factor.ads",
         "src/math_prime_util-big-factor.adb",
         "src/math_prime_util-big-functions.ads",
         "src/math_prime_util-big-functions.adb",
         "src/math_prime_util-big-predicates.ads",
         "src/math_prime_util-big-predicates.adb",
         "tests/src/big_fixture_support.ads", "alire.toml", "alire.lock",
         "tests/alire.toml", "tests/alire.lock"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=True,
    )
# Justification: the foundation files stay unchanged and registration is additive.
@then("the protected files, manifests and suite registration keep their authorized scope")
def scope_files():
    assert protected_diff().stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("with Compat_Big_Modular;") == 1
    assert suites.count("Result.Add_Test (Compat_Big_Modular.Suite);") == 1
    for earlier in ("Compat_Big_Arith", "Compat_Big_Primality",
                    "Compat_Big_Factor", "Compat_Big_Functions",
                    "Compat_Big_Predicates"):
        assert f"Result.Add_Test ({earlier}.Suite);" in suites
# Justification: inspect only the files this row adds for forbidden constructs.
@then("no dependency, warning suppression or GMP text is added by the modular files")
def no_forbidden():
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|gmp", re.I)
    for name in ("src/math_prime_util-big-modular.ads",
                 "src/math_prime_util-big-modular.adb",
                 "tests/src/compat_big_modular.ads",
                 "tests/src/compat_big_modular.adb"):
        text = (foundation.ROOT / name).read_text()
        assert not pattern.search(text), name
