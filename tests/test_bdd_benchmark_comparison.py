"""BDD checks for strict result comparison, without a full benchmark run."""
from pathlib import Path
import tempfile
from pytest_bdd import given, scenarios, then, when
from benchmark_support import ROOT, EXPECTED, run

scenarios("features/benchmark_comparison.feature")


def compare(ada, perl):
    build = ROOT / "obj"
    build.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=build) as directory:
        ada_path, perl_path = (Path(directory) / name for name in ("ada.tsv", "perl.tsv"))
        ada_path.write_text(ada)
        perl_path.write_text(perl)
        return run(["sh", str(ROOT / "tools/bench_vs_perl.sh"), "--compare",
                    str(ada_path), str(perl_path)])


# Justification: in-memory timing fixtures keep acceptance checks deterministic.
@given("matching benchmark result fixtures", target_fixture="timings")
def timings():
    ada = "".join(f"{name} {count} 2.000000000 42\n" for name, count in EXPECTED.items())
    return ada, ada.replace("2.000000000", "4.000000000")


# Justification: execute the published shell interface rather than a mock comparator.
@when("the comparison entry point runs", target_fixture="comparison")
def matching(timings):
    return compare(*timings)


# Justification: exact ratios prove direction as well as workload completeness.
@then("it reports an Ada to Perl timing ratio for every workload")
def ratios(comparison):
    assert comparison.returncode == 0, comparison.stderr
    assert comparison.stdout == "".join(f"{name} Ada/Perl 0.500000\n" for name in EXPECTED)


# Justification: negative fixtures cover checksum and structural consistency failures.
@when("inconsistent benchmark result fixtures are compared", target_fixture="failures")
def inconsistent(timings):
    ada, perl = timings
    bad = [
        perl.replace(" 42\n", " 43\n", 1),
        "\n".join(perl.splitlines()[1:]) + "\n",
        perl + perl.splitlines()[0] + "\n",
        perl.replace("is_prime", "unknown", 1),
        perl.replace("1000000", "999999", 1),
        perl.replace("4.000000000", "NaN", 1),
        perl.replace("4.000000000", "Infinity", 1),
        perl.replace("4.000000000", "0", 1),
        perl.replace("4.000000000", "-1", 1),
        perl.replace(" 42\n", " 1000000007\n", 1),
        perl + "unexpected\n",
        "",
    ]
    return [compare(ada, text) for text in bad] + [compare(text, perl) for text in bad]


# Justification: no partial ratios should escape from invalid comparisons.
@then("checksum mismatches missing workloads and duplicate workloads fail")
def rejected(failures):
    assert all(result.returncode != 0 for result in failures)
    assert all(not result.stdout for result in failures)
    assert all("comparison failed" in result.stderr for result in failures)


# Justification: the manual shell setup has no equivalent native AUnit step.
@given("the manual comparison entry point", target_fixture="entry_point")
def entry_point():
    return (ROOT / "tools/bench_vs_perl.sh").read_text()


# Justification: inspect setup without running the expensive manual benchmarks.
@when("its setup and gate integration are checked", target_fixture="setup")
def setup(entry_point):
    return entry_point, (ROOT / "bench/bench_perl.pl").read_text(), (ROOT / "tools/gate.sh").read_text()


# Justification: enforce the oracle version, XS path, offline preflight and gate exclusion.
@then("it requires MPU 0.75 XS and sources the Perl environment outside the gate")
def manual(setup):
    shell, perl, gate = setup
    assert '. "$root/tools/perl-env.sh"' in shell
    assert 'eq "0.75"' in shell and "->{xs}" in shell
    assert "eq '0.75'" in perl and "->{xs}" in perl
    assert shell.index("perl -I") < shell.index('. "$root/tools/perl-env.sh"')
    assert "bench_vs_perl" not in gate
