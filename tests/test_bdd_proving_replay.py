"""BDD bridge to the checked Ada BLS15, Lucas and replay tests; build tests/ first."""
import re
import pytest
from test_bdd_proving_status import ROOT, assert_passed, proving_runner, run_proving
# The optional Python bridge needs pytest-bdd; the Ada suite runs independently.
bdd = pytest.importorskip("pytest_bdd", reason="BDD bridge requires pytest-bdd")
bdd.scenarios("features/proving_replay.feature")
# Justification: reuse the status bridge's runner locator for the same Ada suite.
bdd.given("the checked proving status runner", target_fixture="runner")(
    proving_runner
)
# Justification: reuse the status bridge's one-minute bounded run of that suite.
bdd.when("the certificate status suite runs", target_fixture="completed")(
    run_proving
)
# Justification: the kind counts test prints one proven count for each kind.
@bdd.then(
    "every U64 BLS3, Pocklington, BLS15 and Lucas fixture proof is proven and counted"
)
def kind_counts(completed):
    assert_passed(completed)
    output = completed.stdout
    assert "OK proving kind counts" in output, output
    for kind in ("BLS3", "POCKLINGTON", "BLS15", "LUCAS"):
        assert re.search(rf"^kind {kind} proven=[1-9]\d*$", output, re.M), output
# Justification: the failed checks test replays every refused BLS15 and Lucas row.
@bdd.then(
    "failed BLS15 checks and incomplete or invalid Lucas proofs are not proven"
)
def failed_checks(completed):
    assert_passed(completed)
    assert "OK proving failed checks" in completed.stdout, completed.stdout
# Justification: the full replay test prints the replayed and skipped row counts.
@bdd.then("every verify_prime row is replayed or skipped by name and the sum is 144")
def full_replay(completed):
    assert_passed(completed)
    output = completed.stdout
    found = re.search(
        r"^replay Compat_Proving replayed=(\d+) skipped=(\d+)$", output, re.M
    )
    assert found, output
    replayed, skipped = int(found.group(1)), int(found.group(2))
    fixture = (ROOT / "tests/fixtures/bigint_proving.tsv").read_text()
    rows = sum(1 for line in fixture.splitlines() if line.startswith("verify_prime\t"))
    assert replayed + skipped == 144 == rows, output
    named = re.findall(
        r"^skip tests/fixtures/bigint_proving\.tsv:\d+ \S+: integer \d+ is at least 2\*\*64$",
        output,
        re.M,
    )
    assert len(named) == skipped, output
# Justification: the all kinds test holds one changed-digit case per kind and the empty text.
@bdd.then("each kind's changed digit and the empty text return their expected status")
def changed_digits(completed):
    assert_passed(completed)
    assert "OK proving changed digits all kinds" in completed.stdout
# Justification: registration is one Compat_Proving line in all_suites.adb; the run bound is the timeout.
@bdd.then("the suite is registered once and its tests pass inside the time limit")
def registered(completed):
    assert_passed(completed)
    suites = (ROOT / "tests/src/all_suites.adb").read_text()
    assert suites.count("Compat_Proving.Suite") == 1
