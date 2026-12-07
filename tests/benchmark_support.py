"""Shared bounded subprocess support for manual benchmark acceptance tests."""
import os
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parent.parent
ADA = [str(ROOT / "bench/bin/bench_main")]
PERL = ["perl", str(ROOT / "bench/bench_perl.pl")]
EXPECTED = {
    "is_prime": 1_000_000, "bpsw": 100_000, "next_prime": 100_000,
    "prime_count_1e10": 1, "prime_count_1e12": 1, "nth_prime": 1,
    "factor_semiprime": 20_000, "factor_small": 2_000,
}
CHECKSUMS = [854190800, 860293931, 574641069, 655991229,
             559909550, 65606919, 187215850, 541121849]


def perl_environment():
    """Environment for a child process: the project-local Perl library comes first.

    tools/perl-env.sh sets up .perl-local (Math::Prime::Util 0.75) the same way. This
    function never builds it and never downloads anything.
    """
    env = os.environ.copy()
    library = ROOT / ".perl-local" / "lib" / "perl5"
    if library.is_dir():
        paths = [str(library), *(str(path) for path in sorted(library.glob("*-linux*")))]
        if env.get("PERL5LIB"):
            paths.append(env["PERL5LIB"])
        env["PERL5LIB"] = os.pathsep.join(paths)
    return env


def perl_oracle_loads():
    """True when perl loads Math::Prime::Util 0.75 with its XS code."""
    result = subprocess.run(
        ["perl", "-MMath::Prime::Util=prime_get_config", "-e",
         "exit(($Math::Prime::Util::VERSION eq '0.75' && prime_get_config()->{xs}) ? 0 : 1)"],
        cwd=ROOT, env=perl_environment(), capture_output=True, text=True,
        timeout=10, check=False,
    )
    return result.returncode == 0


def run(command, *, cwd=ROOT, timeout=10):
    start = time.monotonic()
    result = subprocess.run(
        ["nice", "-n", "10", *command], cwd=cwd, env=perl_environment(),
        capture_output=True, text=True, timeout=timeout, check=False,
    )
    assert time.monotonic() - start < 60
    return result


def successful(command):
    result = run(command)
    assert result.returncode == 0, result.stdout + result.stderr
    return result.stdout


def records(text):
    rows = [line.split() for line in text.splitlines()]
    assert len(rows) == 8
    assert all(len(row) == 4 for row in rows)
    assert [row[0] for row in rows] == list(EXPECTED)
    assert [int(row[1]) for row in rows] == [min(n, 4) for n in EXPECTED.values()]
    assert all(float(row[2]) > 0 for row in rows)
    assert [int(row[3]) for row in rows] == CHECKSUMS
    return [(row[0], row[1], row[3]) for row in rows]
