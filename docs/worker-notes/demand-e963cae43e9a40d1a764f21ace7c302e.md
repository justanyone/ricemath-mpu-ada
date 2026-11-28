Implement the packet's U128 modular exponentiation and primality entry points.
Inspect the existing wide arithmetic and random API, then follow MPU's wide BPSW algorithm.
Add shared Compat_Wide replay/parity coverage and the specified BDD scenarios.
Run focused tests and the declared project gate; record any environment limitations.
Confirmed native Is_Prime returns Prime_Result, and random MR takes U64; implemented wide Powmod, private BPSW helpers, Boolean entry point, and delegating random overload.
Initial build exposed missing U128 operator visibility; fixed spec use clauses. Alire requires XDG_RUNTIME_DIR under obj on this host. Adding four bounded Compat_Wide checks next.
- 2026-11-28T21:46:14Z launcher: no commit for 60 s; 210 s elapsed. Files changed so far: docs/worker-notes/demand-e963cae43e9a40d1a764f21ace7c302e.md, src/math_prime_util-errors.ads, src/math_prime_util-int-wide.adb, src/math_prime_util-int-wide.ads, src/math_prime_util-primality.adb, src/math_prime_util-primality.ads, src/math_prime_util-random_primes.adb, src/math_prime_util-random_primes.ads, src/math_prime_util-wide_primality.adb, src/math_prime_util-wide_primality.ads.
Development library build passes. Generated the four Compat_Wide tests and BDD scenarios after correcting the generator working directory; next build and run them.
Started focused checked build/run for Compat_Wide; library builds already pass. Existing code emits numerous style warnings, so new changes are kept localized.
Focused run and declared gate are in progress. The system Python lacks pytest-bdd and gnatprove is absent from PATH; Ada tests remain the executable validation available here.
The focused tests are compiled; gate development build is green and release build is running. Added explicit documentation for the MPU Lucas parameter exhaustion exception.
Reviewed wide arithmetic boundaries: N=U128 Last is rejected before N+1; Lucas halving avoids A+N overflow; random shared inputs delegate unchanged. Builds are linking the complete caller suite.
All four focused Compat_Wide tests pass (each under 0.1 seconds): Powmod, exactly 20,000 parity cases, 198 replay/186 skips, and random MR outcome/stream parity. Gate development and release builds pass; final checked caller build is running.
Port sources: reference/mpu/factor128.c mont_powmod128_u128, miller_rabin128, select_extra_strong_parameters128, is_extra_strong_lucas128, is_bpsw128; reference/mpu/random_prime.c is_mr_random.
Focused checks are green; validating the separate native random runner as an importing caller while the complete gate finishes. BDD module syntax is valid, but pytest-bdd execution is unavailable offline on this host.
Separate native random compatibility runner passes (one suite, no failures). Gate development, release, and checked test builds all pass; the complete AUnit suite is now running.
- 2026-11-28T21:51:22Z launcher: no commit for 60 s; 518 s elapsed. Files changed so far: docs/worker-notes/demand-e963cae43e9a40d1a764f21ace7c302e.md, src/math_prime_util-errors.ads, src/math_prime_util-int-wide.adb, src/math_prime_util-int-wide.ads, src/math_prime_util-primality.adb, src/math_prime_util-primality.ads, src/math_prime_util-random_primes.adb, src/math_prime_util-random_primes.ads, src/math_prime_util-wide_primality.adb, src/math_prime_util-wide_primality.ads, tests/features/wide_primality.feature, tests/src/all_suites.adb.
Full gate AUnit run is still active; it buffers output until completion. No source changes after the successful focused checks and final checked build.
Gate remains in its buffered full-suite phase. An earlier redundant concurrent test build had a transient linker failure; the subsequent sequential gate test build succeeded and the focused executable passed.
