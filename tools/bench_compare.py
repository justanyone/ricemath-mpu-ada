"""Validate benchmark result records and report Ada seconds / Perl seconds."""
import argparse
from decimal import Decimal, InvalidOperation
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
WORKLOADS = {
    "is_prime": 1_000_000,
    "bpsw": 100_000,
    "next_prime": 100_000,
    "prime_count_1e10": 1,
    "prime_count_1e12": 1,
    "nth_prime": 1,
    "factor_semiprime": 20_000,
    "factor_small": 2_000,
}


def parse_results(text, smoke=False):
    """Require exactly one finite timing and bounded checksum per workload."""
    rows = {}
    for line in text.splitlines():
        fields = line.split()
        if len(fields) != 4:
            raise ValueError("expected name count seconds checksum")
        name, count_text, seconds_text, checksum_text = fields
        if name not in WORKLOADS or name in rows:
            raise ValueError(f"unknown or duplicate workload: {name}")
        count, checksum = int(count_text), int(checksum_text)
        seconds = Decimal(seconds_text)
        expected = min(WORKLOADS[name], 4) if smoke else WORKLOADS[name]
        if count != expected or not 0 <= checksum < 1_000_000_007:
            raise ValueError(f"invalid count or checksum: {name}")
        if not seconds.is_finite() or seconds <= 0:
            raise ValueError(f"invalid elapsed seconds: {name}")
        rows[name] = count, seconds, checksum
    if rows.keys() != WORKLOADS.keys():
        raise ValueError("missing workload")
    return rows


def compare(ada_text, perl_text, smoke=False):
    """Validate all records before returning any timing ratios."""
    ada = parse_results(ada_text, smoke)
    perl = parse_results(perl_text, smoke)
    for name in WORKLOADS:
        if ada[name][0::2] != perl[name][0::2]:
            raise ValueError(f"count/checksum mismatch: {name}")
    return "\n".join(
        f"{name} Ada/Perl {ada[name][1] / perl[name][1]:.6f}"
        for name in WORKLOADS
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--compare", nargs=2, metavar=("ADA_RESULTS", "PERL_RESULTS"))
    parser.add_argument("--smoke", action="store_true")
    args = parser.parse_args()
    try:
        if args.compare:
            ada_text, perl_text = (Path(p).read_text() for p in args.compare)
        else:
            subprocess.run(
                ["nice", "-n", "10", "alr", "-n", "build", "--release"],
                cwd=ROOT / "bench", check=True,
            )
            options = ["--smoke"] if args.smoke else []
            ada_text = subprocess.check_output(
                ["nice", "-n", "10", str(ROOT / "bench/bin/bench_main"), *options],
                cwd=ROOT, text=True,
            )
            perl_text = subprocess.check_output(
                ["nice", "-n", "10", "perl", str(ROOT / "bench/bench_perl.pl"), *options],
                cwd=ROOT, text=True,
            )
            print("# Ada: name count seconds checksum\n" + ada_text, end="")
            print("# Perl XS: name count seconds checksum\n" + perl_text, end="")
        print(compare(ada_text, perl_text, args.smoke))
    except (ValueError, InvalidOperation, OSError, subprocess.CalledProcessError) as exc:
        print(f"benchmark comparison failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
