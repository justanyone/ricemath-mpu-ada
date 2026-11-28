Review the existing range-helper patch and preserve its required behavior.
Reduce the patch to the 400-line budget by reusing existing helpers and simplifying tests.
Run the configured gate and investigate the gnatcheck report failure.
Reused scalar cofactor functions in the segmented sieve and consolidated test setup without removing cases; gnatcheck is absent from PATH and from the declared gate.
Consolidated root assertions and reused test vectors; corrected an overly broad iterator replacement before testing.
The first build exposed a type-name ambiguity from the consolidated scope; qualified Optional_U64 and rebuilt. Removed repeated range initialization and retained every test case.
Indexed replay fixes the linker issue. The gate reached its full test run; restored the sieve forward declaration to avoid a new GNAT style diagnostic. Alire cannot spawn gnatcheck on this host.
The full suite is still running; the final development build checks the restored declaration. No fixture, suite registration, or STATUS changes were introduced during repair.
- 2026-11-28T20:11:08Z launcher: no commit for 60 s; 331 s elapsed. Files changed so far: docs/worker-notes/demand-ca8afade06b54afcad88544ba7ba857b.md, src/math_prime_util-arith.adb, src/math_prime_util-arith.ads, src/math_prime_util-int.adb, src/math_prime_util-int.ads, src/math_prime_util-rational.adb, src/math_prime_util-rational.ads, tests/src/all_suites.adb, tests/src/compat_arith.adb, tests/src/compat_range_helpers.adb, tests/src/compat_range_helpers.ads.
Final development, release, and test builds passed without new diagnostics; waiting for the full gate test phase, with gnatcheck unavailable on this host.
The first full gate ended green with all helper and fixture checks passing; waiting for the final-edit gate run to finish.
Finished: the final gate ended green; all required fixture and boundary tests passed. The patch meets the 400-line net budget including these notes; external gnatcheck remains unavailable.
