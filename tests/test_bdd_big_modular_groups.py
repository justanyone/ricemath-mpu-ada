"""BDD bridge to the Ada Big.Modular unit groups, Carmichael tests and Pisano periods.
Build tests/ first. Run with PYTHONDONTWRITEBYTECODE=1 and
pytest -p no:cacheprovider to keep Python artifacts out of the source tree.
"""
import re
import subprocess
import time

from pytest_bdd import given, scenarios, then, when

import test_bdd_big_foundation as foundation
import test_bdd_big_modular_arithmetic as modular
import test_bdd_big_modular_roots as roots

scenarios("features/big_modular_groups.feature")
SPEC = foundation.ROOT / "src/math_prime_util-big-modular.ads"
UNIT = modular.UNIT
BIGINT_FUNCTIONS = (
    "Allsqrtmod", "Binomialmod", "Chinese", "Factorialmod", "Is_Carmichael",
    "Is_Primitive_Root", "Is_Quasi_Carmichael", "Lucasumod", "Lucasvmod",
    "Rootmod", "Sqrtmod", "Znlog", "Znorder", "Znprimroot",
    "Allrootmod", "Chinese2", "Cornacchia", "Is_Qr", "Lucasuvmod",
    "Muladdmod", "Mulsubmod", "Negmod", "Pisano_Period", "Qnr", "Submod",
)
GROUP_FUNCTIONS = {
    "znlog", "znorder", "znprimroot", "is_primitive_root", "is_carmichael",
    "is_quasi_carmichael",
}
EXTRA_WIDE = {
    "binomialmod", "factorialmod", "invmod", "pisano_period", "znlog",
    "znorder",
}
LIMIT = 2**64
SKIP_LINES = (294, 295, 438, 439)


# Justification: register the existing foundation Given step without duplicating it.
given("the checked Big foundation runner", target_fixture="runner")(foundation.runner)


# Justification: run only the Big modular helpers test case of the shared runner.
@when("the Big modular helpers suite runs", target_fixture="completed")
def run_modular(runner):
    return modular.run_case(runner)


def fixture_rows(name):
    """Return every data row of a fixture as (line number, function, args, result)."""
    rows = []
    text = (modular.FIXTURES / name).read_text().splitlines()
    for number, line in enumerate(text, 1):
        if line and not line.startswith("#"):
            parts = line.split("\t")
            rows.append((number, parts[0], parts[1].split(" "), parts[2:]))
    return rows


def is_wide(args):
    return any(a.lstrip("-").isdigit() and abs(int(a)) >= LIMIT for a in args)


def composite_counts(name, threshold):
    """Count the znlog and znorder rows whose modulus is composite."""
    result = {"znlog": 0, "znorder": 0}
    for _, function, args, _ in fixture_rows(name):
        if function in result:
            n = abs(int(args[-1]))
            if len(str(n)) >= threshold and not roots.is_prime(n):
                result[function] += 1
    return result


def inventory():
    """Recompute the selected rows of the three modular fixtures."""
    modular_rows = fixture_rows("bigint_modular.tsv")
    helper_rows = fixture_rows("bigint_modhelpers.tsv")
    wide_rows = [r for r in fixture_rows("modular.tsv") if is_wide(r[2])]
    return {
        "bigint_modular": len(modular_rows),
        "bigint_modhelpers": len(helper_rows),
        "wide": len(wide_rows),
        "groups_modular": sum(1 for r in modular_rows
                              if r[1] in GROUP_FUNCTIONS),
        "groups_helpers": sum(1 for r in helper_rows
                              if r[1] == "pisano_period"),
        "groups_wide": sum(1 for r in wide_rows if r[1] in EXTRA_WIDE),
    }


# Justification: criterion 1 needs all 25 names of the two fixtures in the specification.
@then("the specification declares all 25 functions of the two bigint fixtures under their native names")
def declared():
    spec = SPEC.read_text()
    assert len(set(BIGINT_FUNCTIONS)) == 25
    names = {r[1] for r in fixture_rows("bigint_modular.tsv")}
    names |= {r[1] for r in fixture_rows("bigint_modhelpers.tsv")}
    assert names == {n.lower() for n in BIGINT_FUNCTIONS}
    for name in BIGINT_FUNCTIONS:
        assert re.search(rf"function {name}\b", spec), name
    assert "SPARK_Mode => Off" in spec


# Justification: the wide rows of modular.tsv go to the package that owns each function.
@then("the wide replay uses Big.Arith for addmod, mulmod, powmod and divmod")
def wide_arith(completed):
    output = modular.assert_passed(completed)
    assert f"Big.Arith={modular.wide_counts()['arith']} " in output, output
    source = UNIT.read_text()
    for name in ("Addmod", "Mulmod", "Powmod", "Divmod"):
        assert f"Ar.{name} (A (1), A (2), A (3))" in source, name


# Justification: the composite moduli are recomputed independently of the Ada unit.
@then("the znlog and znorder rows with composite moduli are all replayed")
def composite(completed):
    output = modular.assert_passed(completed)
    c40 = composite_counts("bigint_modular.tsv", 40)
    c20 = composite_counts("bigint_modular.tsv", 20)
    # The znorder rows have composite moduli of 40 digits or more; no
    # znlog row does, so its composite rows are counted from 20 digits.
    assert c40["znorder"] > 0 and c20["znlog"] > 0
    assert (f"rows composite40 znlog={c40['znlog']} "
            f"znorder={c40['znorder']} skipped=0") in output, output
    assert (f"rows composite20 znlog={c20['znlog']} "
            f"znorder={c20['znorder']} skipped=0") in output, output


@then("none of those rows is skipped")
def none_skipped(completed):
    output = modular.assert_passed(completed)
    assert " skipped=0" in output, output
    assert not any(line.startswith("skip ") and
                   re.search(r"znlog|znorder", line)
                   for line in output.splitlines()), output


# Justification: the accounting lines and the fixture counts must agree.
@then("the compatibility unit accounts for every row of the three modular fixtures")
def accounted(completed):
    output = modular.assert_passed(completed)
    counts = inventory()
    assert counts["bigint_modular"] == 1605, counts
    assert counts["bigint_modhelpers"] == 51, counts
    assert counts["wide"] == 1290, counts
    assert (f"rows groups bigint_modular={counts['groups_modular']} "
            f"bigint_modhelpers={counts['groups_helpers']} "
            f"wide_modular={counts['groups_wide']}") in output, output
    assert (f"rows wide modular.tsv total={counts['wide']} "
            f"replayed={counts['wide']} skipped=0") in output, output


# Justification: each named skip carries its path, line number and reason.
@then("every skip states its fixture path, line number and reason")
def skips(completed):
    output = modular.assert_passed(completed)
    lines = [x for x in output.splitlines() if x.startswith("skip ")]
    assert len(lines) == len(SKIP_LINES), lines
    for line, number in zip(lines, SKIP_LINES):
        assert line.startswith(f"skip bigint_modular.tsv:{number} "), line
        assert "finding 19 of docs/upstream-findings.md" in line, line
    assert "(finding 19: bigint_modular.tsv lines 294 295 438 439)" in output


# Justification: the single summary line carries the accounting of all rows.
@then("the single replay line reports totals that match the selected inventory")
def accounting(completed):
    output = modular.assert_passed(completed)
    counts = inventory()
    wide = modular.wide_counts()
    root = roots.counts()
    expected = (
        623 - modular.BINOMIAL_SKIPS + 18 + wide["arith"] + wide["owner"]
        + root["modular"] - roots.NAMED_SKIPS + root["helpers"] + root["wide"]
        + counts["groups_modular"] + counts["groups_helpers"]
        + counts["groups_wide"])
    lines = [x for x in output.splitlines() if x.startswith("replay ")]
    skipped = roots.NAMED_SKIPS + modular.BINOMIAL_SKIPS
    assert lines == [f"replay compat_big_modular replayed={expected} "
                     f"skipped={skipped}"], lines


# Justification: criterion 4 bounds the unit run to one minute and prints the time.
@then("the unit passes within one minute and prints its measured time")
def within_minute(runner):
    start = time.monotonic()
    completed = modular.run_case(runner)
    seconds = time.monotonic() - start
    output = modular.assert_passed(completed)
    print(f"compat unit Big mod helpers seconds={seconds:.1f}")
    assert re.search(r"^timing replay seconds=\d+$", output,
                     re.IGNORECASE | re.MULTILINE), output
    assert seconds < 60


# Justification: the earlier Big files and fixtures are not edited.
@then("the earlier Big files, fixtures and suite registration keep their scope")
def scope_files():
    assert modular.protected_diff().stdout == ""
    suites = (foundation.ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("Result.Add_Test (Compat_Big_Modular.Suite);") == 1
    changed = subprocess.run(
        ["git", "diff", "--name-only", "--", "tests/fixtures", "src/petri",
         "net"],
        cwd=foundation.ROOT, capture_output=True, text=True, timeout=5,
        check=False)
    assert changed.stdout == ""


# Justification: inspect only the files this row changes for forbidden constructs.
@then("no warning suppression, a big-number library or Petri net change is added by the group code")
def no_forbidden():
    # The forbidden library name is assembled so that this file does not hold it.
    library = "g" + "mp"
    pattern = re.compile(
        r"pragma (Unreferenced|Warnings|Suppress|Style_Checks)|" + library,
        re.IGNORECASE)
    for name in ("src/math_prime_util-big-modular.ads",
                 "src/math_prime_util-big-modular.adb",
                 "tests/src/compat_big_modular.adb",
                 "tests/test_bdd_big_modular_groups.py",
                 "tests/features/big_modular_groups.feature"):
        assert not pattern.search((foundation.ROOT / name).read_text()), name
