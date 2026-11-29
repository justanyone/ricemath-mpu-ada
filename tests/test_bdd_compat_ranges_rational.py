"""Farey range checks, complete replay totals and the range inventory."""

import re
import subprocess
from pathlib import Path

from pytest_bdd import given, parsers, scenarios, then, when
from aunit_support import powers_runner, run_selected

scenarios("features/compat_ranges_rational.feature")
ROOT = Path(__file__).resolve().parents[1]
ROW = "MPUADA-NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED-3"
INVENTORY = [
    "Nth_Ramanujan_Prime_Approx",
    "Nth_Ramanujan_Prime",
    "Nth_Ramanujan_Prime_Lower",
    "Nth_Ramanujan_Prime_Upper",
    "Ramanujan_Primes",
    "Semiprime_Count",
    "Nth_Semiprime",
    "Integer_Complexity",
    "Is_Congruent_Number",
    "Hclassno",
    "Hclassno_Wide",
    "Farey",
    "Farey_Rank",
    "Next_Farey",
]


def sources():
    return tuple(
        (ROOT / f"src/math_prime_util-rational.{ext}").read_text()
        for ext in ("ads", "adb")
    )


def run_suites(runner, selection):
    names = ["Compat_Ranges_Rational"]
    if selection == "complete":
        names = ["Compat_Ranges"]
    elif selection == "importer":
        names = ["Compat_Rational", "Prop_Rational", "Compat_Range_Helpers"]
    return [run_selected(runner, name, memory_limit=2_000_000_000) for name in names]


def output_of(completed):
    for result in completed:
        output = result.stdout + result.stderr
        assert result.returncode == 0, output
        for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
            assert summary in output, output
        assert "Total Tests Run:   0" not in output, output
    return "\n".join(r.stdout + r.stderr for r in completed)


def check_rational_replay(completed):
    output = output_of(completed)
    # Ada totals the applicable rows itself and checks replayed + skipped.
    assert (
        "fixture tests/fixtures/rational.tsv replayed=924 skipped=7 total=931"
        in output
    )
    skips = [l for l in output.splitlines() if l.startswith("skip tests/fixtures/rational.tsv:")]
    assert len(skips) == 7
    for line in skips:
        assert re.match(r"skip tests/fixtures/rational\.tsv:\d+ next_farey \S", line)


def check_totals(completed):
    output = output_of(completed)
    expected = {
        "families": (520, 0, 520),
        "combinat": (1006, 2, 1008),
        "arith": (74, 0, 74),
        "rational": (924, 7, 931),
    }
    for name, (done, skipped, total) in expected.items():
        assert (
            f"fixture tests/fixtures/{name}.tsv replayed={done} "
            f"skipped={skipped} total={total}"
        ) in output
    lines = [l for l in output.splitlines() if l.startswith("replay compat_ranges ")]
<<<<<<< HEAD
    assert lines == ["replay compat_ranges replayed=2512 skipped=9"], lines
=======
    assert lines == ["replay compat_ranges replayed=2518 skipped=9"], lines
>>>>>>> origin/dev-mpuada-001
    for line in output.splitlines():
        if line.startswith("skip "):
            assert re.match(r"skip tests/fixtures/\w+\.tsv:\d+ \w+ \S", line), line


def check_boundaries(completed):
    output = output_of(completed)
    assert "OK Compat_Ranges_Rational : farey boundaries" in output


def check_bounds(sources):
    spec, _ = sources
    for term in [
        "uint32_t",
        "118_868",
        "4_294_911_711",
        "retained at 1_000_000",
        "Storage_Error",
        "24_621_519",
        "2 GB",
        "Rank_Limit = 20_000_000",
        "2**32-1",
        "5 second budget",
        "0.2 microseconds",
    ]:
        assert term in spec, term
    assert "Farey_Tested_Order : constant := 9_000;" in spec
    assert "with Pre => N <= 1_000_000," in spec
    assert "Rank_Limit : constant := 20_000_000;" in spec


def commit_text():
    return subprocess.check_output(
        ["git", "log", "-n", "30", "--format=%B", f"--grep={ROW}"],
        cwd=ROOT,
        text=True,
        timeout=10,
    )


def check_inventory(sources):
    text = commit_text()
    for name in INVENTORY:
        rows = [
            l
            for l in text.splitlines()
            if l.startswith(f"- {name} |") and "|" in l
        ]
        assert rows, name
        fields = [f.strip() for f in rows[0][2:].split("|")]
        assert len(fields) == 5, rows[0]
        assert fields[1] and fields[2], rows[0]
        assert re.search(r"\w+\.[ch]:\d+", fields[3]), rows[0]
        assert fields[4], rows[0]


def check_integration(sources):
    spec, _ = sources
    for pattern in (
        r"function Farey \(N : Positive\) return Fraction_Array",
        r"function Farey_Rank \(N : Natural; Num, Den : U64\) return U64",
        r"function Next_Farey \(N, Num, Den : U64\) return Fraction",
        r"function Farey_Len \(N : U64\) return Int.Optional_U64",
    ):
        assert re.search(pattern, spec), pattern
    combinat = (ROOT / "src/math_prime_util-combinat.ads").read_text()
    assert "function Hclassno (N : U64) return Optional_U64" in combinat
    assert "function Hclassno_Wide (N : Math_Prime_Util.Int.I128)" in combinat
    diff = subprocess.check_output(
        [
            "git", "diff", "--name-only", "HEAD", "--",
            "tests/src/compat_rational.adb", "tests/src/compat_combinat.adb",
            "tests/src/compat_arith.adb", "tests/src/compat_families.adb",
            "tests/src/all_suites.adb", "tests/fixtures", "reference",
        ],
        cwd=ROOT,
        text=True,
        timeout=5,
    )
    assert diff.strip() == "", diff
    registration = (ROOT / "tests/src/all_suites.adb").read_text()
    assert registration.count("Compat_Ranges.Suite") == 1


def check_guardrails(sources):
    for path in (
        "src/math_prime_util-rational.adb",
        "src/math_prime_util-rational.ads",
        "tests/src/compat_ranges.adb",
    ):
        text = (ROOT / path).read_text()
        for banned in (
            "pragma Suppress",
            "pragma Unreferenced",
            "pragma Warnings",
            "Ada.Directories",
            "Ada.Unchecked_Deallocation",
        ):
            assert banned not in text, (path, banned)
    status = subprocess.check_output(
        ["git", "status", "--porcelain"], cwd=ROOT, text=True, timeout=10
    )
    for line in status.splitlines():
        assert "STUCK" not in line and ".db" not in line and "settings" not in line


# Justification: audit scenarios share the public rational sources.
given("the audited rational sources", target_fixture="sources")(sources)
# Justification: reuse the existing checked AUnit runner locator.
given("the checked rational range runner", target_fixture="runner")(
    lambda: powers_runner()
)
# Justification: one memory-limited executor covers all suite selections.
when(
    parsers.re(r"the (?:rational range|(?P<selection>complete range|rational importer)) suites? runs?"),
    target_fixture="completed",
)(lambda runner, selection=None: run_suites(
    runner, {"complete range": "complete", "rational importer": "importer"}.get(selection, "rational")))
then("every applicable rational fixture row is replayed or named as a skip")(
    check_rational_replay
)
then("each fixture total reconciles and one aggregate line is printed")(
    check_totals
)
then("the Farey boundaries pass their five second checks")(check_boundaries)


@then("importer tests pass within one minute each")
def importer_tests_pass(completed):
    output_of(completed)


# Justification: bound inspection and its outcome reuse the declaration check.
when("the Farey bound declarations are inspected")(check_bounds)
then(
    "Farey, Farey_Rank and Next_Farey state their C and Ada bounds with reasons"
)(check_bounds)
# Justification: inventory inspection and outcome reuse the commit text check.
when("the commit text of this row is inspected")(check_inventory)
then("every function of the range inventory has old bound, new bound and C line")(
    check_inventory
)
# Justification: diff inspection and outcome reuse the signature check.
when("the final integration diff is inspected")(check_integration)
then("signatures are kept and only the allowed files changed")(check_integration)
# Justification: guardrail inspection and outcome share one source scan.
when("the owner guardrails are inspected")(check_guardrails)
then("no persistence, logfile read or warning suppression was added")(
    check_guardrails
)
