"""Range audit checks and bridge to checked Ada replay; build tests/ first."""

import subprocess
from pathlib import Path

from pytest_bdd import given, parsers, scenarios, then, when
from test_bdd_arith import built_runner
from test_bdd_powers import run_selected

scenarios("features/compat_ranges_families.feature")
ROOT = Path(__file__).resolve().parents[1]


def sources():
    return tuple(
        (ROOT / f"src/math_prime_util-families.{ext}").read_text()
        for ext in ("ads", "adb")
    )


def run_suites(runner, selection):
    names = (
        ("Compat_Ranges",)
        if selection == "range"
        else ("Compat_Families", "Prop_Families", "Compat_Ranges")
    )
    return [run_selected(runner, name, memory_limit=2_000_000_000) for name in names]


def check_results(completed, outcome):
    for result in completed:
        output = result.stdout + result.stderr
        assert result.returncode == 0, output
        for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
            assert summary in output, output
        assert "Total Tests Run:   0" not in output, output
        if outcome == "every applicable family fixture row is accounted for":
            functions = (
                "semiprime_count nth_semiprime semiprime_count_approx "
                "nth_semiprime_approx ramanujan_primes ramanujan_prime_count "
                "nth_ramanujan_prime nth_ramanujan_prime_lower "
                "nth_ramanujan_prime_upper nth_ramanujan_prime_approx"
            ).split()
            total = sum(
                line.split("\t")[0] in functions
                for line in (ROOT / "tests/fixtures/families.tsv")
                .read_text()
                .splitlines()
            )
            assert total == 520
            assert f"replay compat_ranges replayed={total} skipped=0" in output
        elif outcome == "the raised boundaries pass their five second checks":
            assert "family boundaries" in output


def check_contracts(sources):
    spec, _ = sources
    for term in (
        "ptypes.h|constants.h|203_280_221|2_000_000_000|"
        "200_000_000_000_000_000|1_000_000_000|C UV bound U64'Last|"
        "203 seconds (>60)"
    ).split("|"):
        assert term in spec
    for name in (
        "Ramanujan_Primes Ramanujan_Prime_Count Nth_Ramanujan_Prime "
        "Nth_Ramanujan_Prime_Lower Nth_Ramanujan_Prime_Upper "
        "Nth_Ramanujan_Prime_Approx Semiprime_Count Nth_Semiprime"
    ).split():
        assert f"function {name} (" in spec


def check_algorithms(sources):
    _, body = sources
    window = body[
        body.index("   function Index_Range (") : body.index(
            "   function Nth_Ramanujan_Prime (N"
        )
    ]
    assert "U64'Min (Stop - Low, 32_767)" in window
    assert "Prime_Sieve.Primes (Low, High)" in window
    assert "Prime_Sieve.Primes ((Low + 1) / 2, High / 2)" in window
    assert "Prime_Sieve.Primes (Start, Stop)" not in window
    assert "Window : constant U64 := 1_000_000" in body
    assert "Semi_Primes (Lo, Hi)" in body


def check_integration():
    diff = subprocess.check_output(
        [
            "git",
            "diff",
            "--unified=0",
            "--",
            "tests/src/compat_families.adb",
            "tests/src/all_suites.adb",
        ],
        cwd=ROOT,
        text=True,
        timeout=5,
    )
    assert "compat_families.adb" not in diff
    registration = (ROOT / "tests/src/all_suites.adb").read_text()
    for line in ("with Compat_Ranges;", "      Result.Add_Test (Compat_Ranges.Suite);"):
        assert registration.count(line) == 1
    for line in diff.splitlines():
        if line.startswith("+") and not line.startswith("+++"):
            assert line[1:].strip() in (
                "with Compat_Ranges;",
                "Result.Add_Test (Compat_Ranges.Suite);",
            )
        assert not (line.startswith("-") and not line.startswith("---"))


# Justification: audit scenarios share the public sources and bound checks.
given("the audited family sources", target_fixture="sources")(sources)
# Justification: reuse the existing checked AUnit runner locator.
given("the checked family range runner", target_fixture="runner")(
    lambda: built_runner("powers_runner")
)
# Justification: one memory-limited executor covers replay and family importers.
when(
    parsers.re(r"the family (?P<selection>range|importer) suites? runs?"),
    target_fixture="completed",
)(run_suites)
# Justification: all executable scenarios share AUnit and accounting assertions.
then(
    parsers.re(
        r"(?P<outcome>every applicable family fixture row is accounted for|"
        r"the raised boundaries pass their five second checks|"
        r"family importer tests pass within one minute)"
    )
)(check_results)
# Justification: inspection and outcome steps reuse each complete audit check.
for action, outcome, check in (
    (
        "the native range contracts are inspected",
        "every affected family has C and Ada bound evidence",
        check_contracts,
    ),
    (
        "the native range algorithms are inspected",
        "the expanded algorithms retain bounded segmented work",
        check_algorithms,
    ),
    (
        "the family integration diff is inspected",
        "protected compatibility files are unchanged and registration is additive",
        check_integration,
    ),
):
    when(action)(check)
    then(outcome)(check)
