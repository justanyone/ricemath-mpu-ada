"""Range audit checks and bridge to checked Ada replay; build tests/ first."""

import resource
import subprocess
from pathlib import Path

from pytest_bdd import given, scenarios, then, when

from test_bdd_arith import built_runner

scenarios("features/compat_ranges_families.feature")
ROOT = Path(__file__).resolve().parents[1]


# Justification: bounds and resource scenarios share the audited public sources.
@given("the audited family sources", target_fixture="sources")
def sources():
    return tuple((ROOT / f"src/math_prime_util-families.{ext}").read_text()
                 for ext in ("ads", "adb"))


# Justification: reuse the checked runner locator and existing family name filter.
@given("the checked family range runner", target_fixture="runner")
def runner():
    return built_runner("powers_runner")


def limit_memory():
    resource.setrlimit(resource.RLIMIT_AS, (2_000_000_000, 2_000_000_000))


def run_suite(runner, name):
    return subprocess.run(
        ["nice", "-n", "10", str(runner), name], cwd=ROOT / "tests",
        capture_output=True, text=True, timeout=59, check=False,
        preexec_fn=limit_memory,
    )


# Justification: one bounded executable checks both replay and raised endpoints.
@when("the family range suite runs", target_fixture="completed")
def range_suite(runner):
    return run_suite(runner, "Compat_Ranges")


# Justification: existing importers exercise the changed family implementation.
@when("the family importer suites run", target_fixture="completed")
def importer_suites(runner):
    return [run_suite(runner, name) for name in
            ("Compat_Families", "Prop_Families", "Compat_Ranges")]


def passed(completed):
    output = completed.stdout + completed.stderr
    assert completed.returncode == 0, output
    assert "Failed Assertions: 0" in output, output
    assert "Unexpected Errors: 0" in output, output
    assert "Total Tests Run:   0" not in output, output
    return output


# Justification: fixture totals are independently counted from the committed oracle.
@then("every applicable family fixture row is accounted for")
def accounted(completed):
    functions = {
        "semiprime_count", "nth_semiprime", "semiprime_count_approx",
        "nth_semiprime_approx", "ramanujan_primes", "ramanujan_prime_count",
        "nth_ramanujan_prime", "nth_ramanujan_prime_lower",
        "nth_ramanujan_prime_upper", "nth_ramanujan_prime_approx",
    }
    total = sum(line.split("\t")[0] in functions for line in
                (ROOT / "tests/fixtures/families.tsv").read_text().splitlines())
    assert total == 520
    assert f"replay compat_ranges replayed={total} skipped=0" in passed(completed)


# Justification: the Ada suite measures each actual raised endpoint against 5 s.
@then("the raised boundaries pass their five second checks")
def boundaries(completed):
    assert "family boundaries" in passed(completed)


# Justification: importer summaries prove checked integration without nested builds.
@then("family importer tests pass within one minute")
def importers(completed):
    for result in completed:
        passed(result)


# Justification: declarations must cite the UV evidence and numeric retained limits.
@when("the native range contracts are inspected")
def inspect_contracts(sources):
    spec, _ = sources
    for term in ("ptypes.h", "constants.h", "203_280_221", "2_000_000_000",
                 "200_000_000_000_000_000", "1_000_000_000"):
        assert term in spec


# Justification: all affected declarations retain their existing signatures.
@then("every affected family has C and Ada bound evidence")
def documented(sources):
    spec, _ = sources
    for name in ("Ramanujan_Primes", "Ramanujan_Prime_Count",
                 "Nth_Ramanujan_Prime", "Nth_Ramanujan_Prime_Lower",
                 "Nth_Ramanujan_Prime_Upper", "Nth_Ramanujan_Prime_Approx",
                 "Semiprime_Count", "Nth_Semiprime"):
        assert f"function {name} (" in spec
    assert "C UV bound U64'Last" in spec
    assert "203 seconds (>60)" in spec


# Justification: bound the two temporary prime lists independently of the index.
@when("the native range algorithms are inspected")
def inspect_algorithms(sources):
    _, body = sources
    window = body[body.index("   function Index_Range ("):
                  body.index("   function Nth_Ramanujan_Prime (N")]
    assert "U64'Min (Stop - Low, 32_767)" in window
    assert "Prime_Sieve.Primes (Low, High)" in window
    assert "Prime_Sieve.Primes ((Low + 1) / 2, High / 2)" in window
    assert "Prime_Sieve.Primes (Start, Stop)" not in window


# Justification: source evidence bounds workspace and the executable checks endpoints.
@then("the expanded algorithms retain bounded segmented work")
def bounded(sources):
    _, body = sources
    assert "Window : constant U64 := 1_000_000" in body
    assert "Semi_Primes (Lo, Hi)" in body


# Justification: inspect only the task's protected compatibility and registration paths.
@when("the family integration diff is inspected", target_fixture="diff")
def integration_diff():
    return subprocess.run(
        ["git", "diff", "--", "tests/src/compat_families.adb",
         "tests/src/all_suites.adb"], cwd=ROOT, capture_output=True,
        text=True, timeout=5, check=True,
    ).stdout


# Justification: no compatibility edits were needed because no range skips existed.
@then("protected compatibility files are unchanged and registration is additive")
def protected(diff):
    assert "compat_families.adb" not in diff
    additions = [line for line in diff.splitlines()
                 if line.startswith("+") and not line.startswith("+++")]
    assert all(line in {"+with Compat_Ranges;",
                        "+      Result.Add_Test (Compat_Ranges.Suite);"}
               for line in additions)
    registration = (ROOT / "tests/src/all_suites.adb").read_text()
    assert registration.count("with Compat_Ranges;") == 1
    assert registration.count("Result.Add_Test (Compat_Ranges.Suite);") == 1
    assert not any(line.startswith("-") and not line.startswith("---")
                   for line in diff.splitlines())
