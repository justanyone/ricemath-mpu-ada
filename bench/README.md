# Manual benchmarks

Build with `cd bench && nice -n 10 alr -n build --release`. Run
`nice -n 10 bench/bin/bench_main` from the repository root. These workloads
are deliberately outside `tools/gate.sh` and can take considerable time.

`tools/bench_vs_perl.sh` builds the release benchmark, runs Ada and Perl XS,
checks item counts and checksums, and prints Ada seconds / Perl seconds.
Install the project-local Math::Prime::Util **0.75 XS**, including local::lib,
before running it. The entry point sources `tools/perl-env.sh` after checking
that no bootstrap is needed; it never downloads dependencies.
`tools/bench_vs_perl.sh --smoke` runs bounded arithmetic fixtures instead.
To compare existing four-column result records without Perl or a build, use
`tools/bench_vs_perl.sh --compare ADA_RESULTS PERL_RESULTS`.

Both executables accept `--list`, `--smoke`, `--inputs`, and
`--workload NAME`. `--list` prints the full workload counts. Normal output is
`name count seconds checksum`; time uses a monotonic clock. Inputs are prepared
before timing; each measured operation and its checksum update are timed.
Timing results include language harness overhead and are manual observations,
not performance guarantees. Ada and Perl each run in a fresh process.

The full workloads are:

| Name | Items | Inputs |
| --- | ---: | --- |
| is_prime | 1,000,000 | Consecutive odds starting at 10^12 + 1 |
| bpsw | 100,000 | Seeded odd values in [2^63, 2^64) |
| next_prime | 100,000 | Successor chain starting at 10^15 |
| prime_count_1e10 | 1 | 10^10 |
| prime_count_1e12 | 1 | 10^12 |
| nth_prime | 1 | Index 10^9 |
| factor_semiprime | 20,000 | Product of two primes just above 2^31 |
| factor_small | 2,000 | Multiples of 15015 just below 2^64 |

Each workload resets a 32-bit LCG to hexadecimal 12345678; its recurrence is
`state = (1664525 * state + 1013904223) mod 2^32`. BPSW uses two draws,
`2^63 + high * 2^31 + ((low mod 2^31) or 1)`. Semiprime factors are the strict
prime successors of `2^31 + 2 * (draw mod 1000000)`, using two draws.
Small-factor inputs are `U64_MAX - U64_MAX mod 15015 - 15015 * (draw mod 1000000)`.

The checksum starts at zero. Each update is
`(checksum * 65599 + value mod 1000000007) mod 1000000007`. Mix the input,
then the result (primality normalized to 0 or 1). For factors, mix the factor
count followed by ascending prime factors including multiplicity.

Smoke mode uses four items for loop workloads and substitutes 10000, 100000,
and index 1000 for the three expensive scalar workloads. Input mode prints
`name index input` and does not time operations; the successor chain still
executes to construct its inputs. It is intended for bounded checks together
with `--smoke`.

For acceptance tests, build the release benchmark, make MPU 0.75 XS available
on PERL5LIB, install `tests/requirements.txt` in your Python environment with
pytest 8 (pytest-bdd 8.1 is incompatible with pytest 9.2), then run:

```
nice -n 10 python3 -m pytest -p no:cacheprovider tests/test_bdd_benchmark_build.py tests/test_bdd_benchmark_contract.py tests/test_bdd_benchmark_comparison.py
```

The tests exercise real smoke workloads and strict comparison edge cases, and
write temporary benchmark records only under `obj/`.
