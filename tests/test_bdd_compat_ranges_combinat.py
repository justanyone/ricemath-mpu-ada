"""Combinatorial range checks and bridge to checked Ada replay; build tests/ first."""
import re
import subprocess
from pathlib import Path

from pytest_bdd import given, parsers, scenarios, then, when

from aunit_support import powers_runner, run_selected

scenarios("features/compat_ranges_combinat.feature")
ROOT = Path(__file__).resolve().parents[1]


def sources():
    return tuple(
        (ROOT / f"src/math_prime_util-combinat.{ext}").read_text()
        for ext in ("ads", "adb")
    )


def run_suites(runner, selection):
    names = ["Compat_Ranges_Combinat"]
    if selection == "importer":
        names.extend(("Compat_Combinat", "Prop_Combinat"))
    return [run_selected(runner, name, memory_limit=2_000_000_000) for name in names]


def check_results(completed, outcome):
    for result in completed:
        output = result.stdout + result.stderr
        assert result.returncode == 0, output
        for summary in ("Failed Assertions: 0", "Unexpected Errors: 0"):
            assert summary in output, output
        assert "Total Tests Run:   0" not in output, output
        if outcome == "every applicable combinatorial fixture row is accounted for":
            # Ada independently totals the applicable rows and checks equality.
            for line in (
                "fixture tests/fixtures/combinat.tsv replayed=1006 skipped=2 total=1008",
                "fixture tests/fixtures/arith.tsv replayed=74 skipped=0 total=74",
            ):
                assert line in output
            assert "skip tests/fixtures/combinat.tsv:3510 integer_complexity" in output
            assert "skip tests/fixtures/combinat.tsv:4319 is_congruent_number" in output
        elif outcome == "every class number fixture row passes without a skip":
            assert "OK Compat_Ranges_Combinat : combinatorial replay" in output
            assert "skip tests/fixtures/arith.tsv" not in output
            assert " hclassno " not in "\n".join(
                line for line in output.splitlines() if line.startswith("skip ")
            )
        elif outcome == "the combinatorial boundaries pass their five second checks":
            assert "OK Compat_Ranges_Combinat : combinatorial boundaries" in output


def check_bounds(sources):
    spec, _ = sources
    for term in [
        "UV_MAX",
        "IV_MAX",
        "2**28 - 32_768",
        "512 MiB",
        "0 .. 2**64-1",
        "18 s",
        "2**36 took 3.0 s",
        "60 seconds",
    ]:
        assert term in spec


def check_wide_contract(sources):
    spec, body = sources
    assert "function Hclassno (N : U64) return Optional_U64" in spec
    assert "Pre => N <= 2 ** 36" in spec
    assert "function Hclassno_Wide (N : Math_Prime_Util.Int.I128)" in spec
    assert "return Math_Prime_Util.Int.Optional_I128" in spec
    assert "N >= -(2 ** 63) and then N <= 2 ** 63 - 1" in spec
    wide = body[body.index("   function Hclassno_Wide") :]
    assert "return (True, -1)" in wide
    assert "return (True, 0)" in wide
    # The signed minus one never travels through an Optional_U64.
    assert "Optional_U64" not in wide.split("end Hclassno_Wide")[0]


def check_guardrails(sources):
    spec, _ = sources
    for name, pattern in (
        ("Integer_Complexity", r"function Integer_Complexity \(N : U64\) return U64"),
        ("Is_Congruent_Number", r"function Is_Congruent_Number \(N : U64\) return Boolean"),
        ("Hclassno", r"function Hclassno \(N : U64\) return Optional_U64"),
    ):
        assert re.search(pattern, spec), name
    diff = subprocess.check_output(
        [
            "git", "diff", "--name-only", "HEAD", "--",
            "tests/src/compat_combinat.adb", "tests/src/compat_arith.adb",
            "tests/fixtures", "reference",
        ],
        cwd=ROOT,
        text=True,
        timeout=5,
    )
    assert diff.strip() == "", diff
    tree = "\n".join(
        (ROOT / "src" / name).read_text()
        for name in ("math_prime_util-combinat.adb",)
    )
    assert "pragma Suppress" not in tree
    assert "Ada.Directories" not in tree and "Text_IO" not in tree


# Justification: audit scenarios share the public combinatorial sources.
given("the audited combinatorial sources", target_fixture="sources")(sources)
# Justification: reuse the existing checked AUnit runner locator.
given("the checked combinatorial range runner", target_fixture="runner")(
    lambda: powers_runner()
)
# Justification: one memory-limited executor covers replay and importer suites.
when(
    parsers.re(r"the combinatorial (?P<selection>range|importer) suites? runs?"),
    target_fixture="completed",
)(run_suites)
# Justification: all executable scenarios share AUnit and accounting assertions.
then(
    parsers.re(
        r"(?P<outcome>every class number fixture row passes without a skip|"
        r"every applicable combinatorial fixture row is accounted for|"
        r"the combinatorial boundaries pass their five second checks|"
        r"combinatorial importer tests pass within one minute)"
    )
)(check_results)
# Justification: bound inspection and its outcome reuse the declaration check.
when("the combinatorial bound declarations are inspected")(check_bounds)
then("every audited function states its C and Ada bounds with reasons")(check_bounds)
# Justification: contract inspection and outcome reuse the signed API check.
when("the wide class number contract is inspected")(check_wide_contract)
then("it accepts the signed 64-bit domain and the old signature is unchanged")(
    check_wide_contract
)
# Justification: diff inspection and outcome reuse the signature and file check.
when("the combinatorial integration diff is inspected")(check_guardrails)
then("existing compatibility files are unchanged and signatures are kept")(
    check_guardrails
)
