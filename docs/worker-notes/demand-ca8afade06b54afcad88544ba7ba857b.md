Implement the six range, Farey, and root helpers within the assigned checkout.
Read the project plan and status, then follow the existing Ada interfaces and tests.
Replay all relevant fixtures, add exhaustive small-input checks, and run the declared gate.
Keep generated STATUS.md unchanged and leave git writes to the launcher.
Added helper specs and implementations; shared segmented factor removal handles high-offset ranges without scalar API loops.
- 2026-11-28T19:53:38Z launcher: no commit for 60 s; 150 s elapsed. Files changed so far: docs/worker-notes/demand-ca8afade06b54afcad88544ba7ba857b.md, src/math_prime_util-arith.adb, src/math_prime_util-arith.ads, src/math_prime_util-int.adb, src/math_prime_util-int.ads, src/math_prime_util-rational.adb, src/math_prime_util-rational.ads.
Added complete fixture replay and exhaustive small-root/Farey checks, plus native range boundaries; next compile and focused tests.
Alire initially failed on /run/user/1000 permissions; retried with TMPDIR and XDG_RUNTIME_DIR under obj/tmp, build running.
Build has not produced diagnostics yet; checking Alire startup while reviewing contracts and avoiding duplicate power-exponent evaluation.
Alire startup succeeded; development compilation is progressing. Existing unrelated style warnings appear; checking new units for diagnostics.
Added invalid-input contract checks for exponent zero, Farey order/index bounds, reversed ranges, and spans at the limit.
Development library build passed. The first tests build failed in the new unit; rebuilding directly to expose the full compiler diagnostic.
Fixed an ambiguous I128 reference in the new test unit and removed a redundant case choice; development library build passed.
Gate development build is green; release compilation is running. New tests now qualify signed intermediates explicitly and use a named access type.
New test compilation succeeded; removed its redundant Fraction use clause and wrapped two long assertions to leave no added warnings.
Linking exposed container temporary reference symbols in direct iteration over returned vectors; now bind each returned vector before iteration.
Container reference linking required explicit Element access in tests; replaced implicit indexing and iteration with the existing replay style.
Corrected test build passed without warnings in the new unit; farey_len replay reports 31 rows and zero skips. Full suite and gate running.
Both library profiles and tests build passed in the gate. Added a monotonic-clock assertion that the complete new helper unit finishes under 60 seconds.
- 2026-11-28T20:00:24Z launcher: no commit for 60 s; 556 s elapsed. Files changed so far: docs/worker-notes/demand-ca8afade06b54afcad88544ba7ba857b.md, src/math_prime_util-arith.adb, src/math_prime_util-arith.ads, src/math_prime_util-int.adb, src/math_prime_util-int.ads, src/math_prime_util-rational.adb, src/math_prime_util-rational.ads, tests/src/all_suites.adb, tests/src/compat_arith.adb, tests/src/compat_range_helpers.adb, tests/src/compat_range_helpers.ads.
Full-suite verification continues; final gate is running with the helper runtime assertion enabled.
Full-suite verification continues; final gate is running with the helper runtime assertion enabled.
Full-suite verification continues; final gate is running with the helper runtime assertion enabled.
Full-suite verification continues; final gate is running with the helper runtime assertion enabled.
Final verification passed: tools/gate.sh ended with == gate: green. Helper unit took 5.754542909 seconds; fixture replays were 31 Farey, 24 phi, and 23 moebius with zero skips. STATUS.md was not edited. Work complete.
