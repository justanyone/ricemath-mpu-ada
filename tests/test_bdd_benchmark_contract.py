"""Execute real bounded Ada and MPU 0.75 XS workloads."""
import time
import pytest
from pytest_bdd import given, scenarios, then, when
from benchmark_support import ADA, PERL, ROOT, EXPECTED, perl_oracle_loads, records, successful

scenarios("features/benchmark_contract.feature")


# Justification: shared benchmark setup verifies both real language entry points.
@given("both benchmark executables are available")
def executables():
    assert (ROOT / "bench/bin/bench_main").is_file(), "Build bench with Alire first"
    if not perl_oracle_loads():
        pytest.skip("perl cannot load Math::Prime::Util 0.75 with XS (set up .perl-local with tools/perl-env.sh)")
    successful([*PERL, "--list"])


# Justification: native runner steps cannot inspect benchmark selection and fields.
@when("the workload selections and smoke results are collected", target_fixture="contract")
def contract():
    result = []
    for command in (ADA, PERL):
        listing = successful([*command, "--list"])
        result.append((listing, successful([*command, "--smoke"])))
        for name in EXPECTED:
            row = successful([*command, "--smoke", "--workload", name]).split()
            assert len(row) == 4 and row[0] == name
            assert int(row[1]) == min(EXPECTED[name], 4)
    return result


# Justification: full workload counts are checked without running long benchmarks.
@then("all eight named workloads have the required counts and result fields")
def complete(contract):
    for listing, output in contract:
        assert listing == "".join(f"{name} {count}\n" for name, count in EXPECTED.items())
        records(output)


# Justification: repeat actual generators and arithmetic to expose language drift.
@when("bounded inputs and checksums are collected twice", target_fixture="repeated")
def repeated():
    start = time.monotonic()
    traces, checksums = [], []
    for command in (ADA, PERL):
        for _ in range(2):
            traces.append(successful([*command, "--smoke", "--inputs"]))
            checksums.append(records(successful([*command, "--smoke"])))
    return traces, checksums, time.monotonic() - start


# Justification: fixed unsigned boundary fixtures detect matching generator mistakes.
@then("Ada and Perl agree with each other and the fixed fixtures")
def deterministic(repeated):
    traces, checksums, _ = repeated
    assert all(trace == traces[0] for trace in traces)
    assert all(checksum == checksums[0] for checksum in checksums)
    assert "is_prime 1 1000000000001\n" in traces[0]
    assert "bpsw 1 13448192397115678315\n" in traces[0]
    assert "bpsw 4 17656292807659259169\n" in traces[0]
    assert "next_prime 4 1000000000000159\n" in traces[0]
    assert "factor_semiprime 1 4615270739345550169\n" in traces[0]
    assert "factor_small 1 18446744068675217295\n" in traces[0]
    assert "factor_small 4 18446744068323671100\n" in traces[0]


# Justification: bounded execution and gate exclusion keep heavy benchmarks manual.
@then("bounded checks finish within one minute and manual tools stay outside the gate")
def guardrails(repeated):
    assert repeated[2] < 60
    gate = (ROOT / "tools/gate.sh").read_text()
    assert "bench" not in gate
    for path in ("bench/src/bench_main.adb", "bench/bench_perl.pl",
                 "tools/bench_compare.py", "tools/bench_vs_perl.sh"):
        text = (ROOT / path).read_text().lower()
        assert all(word not in text for word in ("petri", "requests.", "logfile"))
