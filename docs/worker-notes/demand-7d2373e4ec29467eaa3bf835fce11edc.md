I will inspect Big.Counts, Big.Fixed and the bigint-count fixture generator, then reproduce the precision failure.
I will add generator-backed compatibility rows and a measured bound property test within the assigned scope.
I will adjust fixed-point working scale for Axler bounds while preserving existing <=100-digit behavior.
I will run focused tests and the project gate, recording outcomes and any unavailable checks.
- 2026-11-29T15:42:14Z launcher: no commit for 64 s; 487 s elapsed. Files changed so far: docs/worker-notes/demand-7d2373e4ec29467eaa3bf835fce11edc.md, src/math_prime_util-big-counts.adb, src/math_prime_util-big-fixed.adb, src/math_prime_util-big-fixed.ads, tests/features/big_counts.feature, tests/fixtures/bigint_counts.tsv, tests/src/compat_big_counts.adb, tests/test_bdd_big_counts.py, tools/fixtures/bigint_counts.pl.
