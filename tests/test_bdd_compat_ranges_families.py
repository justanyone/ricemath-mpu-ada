"""Range audit checks and bridge to checked Ada replay; build tests/ first."""

import resource
import subprocess
from functools import partial
from pathlib import Path

from pytest_bdd import given, parsers, scenarios, then, when
from test_bdd_powers import powers_runner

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
    return [
        subprocess.run(
            ["nice", "-n", "10", str(runner), name],
            cwd=ROOT / "tests",
            capture_output=True,
            text=True,
            timeout=59,
            check=False,
            preexec_fn=partial(
                resource.setrlimit,
                resource.RLIMIT_AS,
                (2_000_000_000, 2_000_000_000),
            ),
        )
        for name in names
    ]


def check_results(completed, outcome):
    for result in completed:
        output = result.stdout + result.stderr
        assert result.returncode == 0, output
        assert "Failed Assertions: 0" in output, output
        assert "Unexpected Errors: 0" in output, output
        assert "Total Tests Run:   0" not in output, output
        if outcome == "every applicable family fixture row is accounted for":
            functions = {
                "semiprime_count",
                "nth_semiprime",
                "semiprime_count_approx",
                "nth_semiprime_approx",
                "ramanujan_primes",
                "ramanujan_prime_count",
                "nth_ramanujan_prime",
                "nth_ramanujan_prime_lower",
                "nth_ramanujan_prime_upper",
                "nth_ramanujan_prime_approx",
            }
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
        "ptypes.h",
        "constants.h",
        "203_280_221",
        "2_000_000_000",
        "200_000_000_000_000_000",
        "1_000_000_000",
        "C UV bound U64'Last",
        "203 seconds (>60)",
    ):
        assert term in spec
    for name in (
        "Ramanujan_Primes",
        "Ramanujan_Prime_Count",
        "Nth_Ramanujan_Prime",
        "Nth_Ramanujan_Prime_Lower",
        "Nth_Ramanujan_Prime_Upper",
        "Nth_Ramanujan_Prime_Approx",
        "Semiprime_Count",
        "Nth_Semiprime",
    ):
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
    diff = subprocess.run(
        [
            "git",
            "diff",
            "--",
            "tests/src/compat_families.adb",
            "tests/src/all_suites.adb",
        ],
        cwd=ROOT,
        capture_output=True,
        text=True,
        timeout=5,
        check=True,
    ).stdout
    assert "compat_families.adb" not in diff
    additions = [
        line
        for line in diff.splitlines()
        if line.startswith("+") and not line.startswith("+++")
    ]
    assert all(
        line
        in {"+with Compat_Ranges;", "+      Result.Add_Test (Compat_Ranges.Suite);"}
        for line in additions
    )
    registration = (ROOT / "tests/src/all_suites.adb").read_text()
    assert registration.count("with Compat_Ranges;") == 1
    assert registration.count("Result.Add_Test (Compat_Ranges.Suite);") == 1
    assert not any(
        line.startswith("-") and not line.startswith("---")
        for line in diff.splitlines()
    )


# Justification: bounds and resource scenarios share the audited public sources.
given("the audited family sources", target_fixture="sources")(sources)
# Justification: reuse the established powers runner locator for family suites.
given("the checked family range runner", target_fixture="runner")(powers_runner)
# Justification: a shared bounded executor covers range replay and family importers.
when(
    parsers.re(r"the family (?P<selection>range|importer) suites? runs?"),
    target_fixture="completed",
)(run_suites)
# Justification: all executable scenarios require the same AUnit success summaries.
then(
    parsers.re(
        r"(?P<outcome>every applicable family fixture row is accounted for|"
        r"the raised boundaries pass their five second checks|"
        r"family importer tests pass within one minute)"
    )
)(check_results)
# Justification: contract inspection and its outcome share the complete bound checks.
when("the native range contracts are inspected")(check_contracts)
# Justification: the outcome requires the same complete contract evidence.
then("every affected family has C and Ada bound evidence")(check_contracts)
# Justification: both resource steps verify segmentation and bounded workspace.
when("the native range algorithms are inspected")(check_algorithms)
# Justification: the outcome reuses the segmented workspace assertions.
then("the expanded algorithms retain bounded segmented work")(check_algorithms)
# Justification: both integration steps verify only protected task-local paths.
when("the family integration diff is inspected")(check_integration)
# Justification: the outcome reuses the protected-path and suite registration checks.
then("protected compatibility files are unchanged and registration is additive")(
    check_integration
)
