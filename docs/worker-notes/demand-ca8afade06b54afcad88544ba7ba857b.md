Review the existing range-helper implementation and its validation setup.
Fix the reported gnatcheck report issue and reduce the change to the 400-line budget.
Reuse existing helpers and run focused tests followed by the project gate.
Reused the signed Image helper and a shared serialization loop for both range vectors, removing duplicated fixture replay code without changing row coverage.
The compact replay exposed unavailable container indexing symbols at link time; switched to the existing Element accessor. The initial build warnings are on unchanged arithmetic test routines.
The revised test build linked successfully; fixed one new 80-column style diagnostic before the full gate. Focused arithmetic tests are running.
GNATcheck/LKQL executables are absent from PATH and the Alire environment; no structured report can be produced here. Both gate builds passed; full suite is running.
Focused arithmetic suite passed 12/12, replaying all 24 phi and 23 Mobius range rows with zero skips; the full gate runner is still active.
- 2026-11-28T20:18:19Z launcher: no commit for 60 s; 241 s elapsed. Files changed so far: docs/worker-notes/demand-ca8afade06b54afcad88544ba7ba857b.md, src/math_prime_util-arith.adb, src/math_prime_util-arith.ads, src/math_prime_util-int.adb, src/math_prime_util-int.ads, src/math_prime_util-rational.adb, src/math_prime_util-rational.ads, tests/src/all_suites.adb, tests/src/compat_arith.adb, tests/src/compat_range_helpers.adb, tests/src/compat_range_helpers.ads.
The full suite remains active after the focused pass; waiting for its final verdict, with the patch still below 400 changed lines.
Finished: tools/gate.sh exited 0 with == gate: green; all 31 farey_len rows replayed without skips and the helper runtime assertion passed. GNATcheck remains unavailable on this machine.
