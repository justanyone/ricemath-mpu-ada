I will fix the reported BDD bloat and unused-step findings while preserving the existing replay criteria.
I will inspect repository guidance and reuse the existing replay test helpers where suitable.
I will run the focused BDD tests and declared gate, recording any toolchain limits.
Consolidated three inventory steps into one and reused explicit BDD registration from the factor bridge: seven functions remain. Focused pytest skipped because pytest-bdd is absent; gate and tool availability checks are next.
Vulture reports no findings; AST confirms six functions (correction to the earlier estimate), below the eight-function budget. gnatcheck is unavailable through Alire. Development/release builds passed; the gate is running AUnit, and the focused runner is being built.
All three focused checked inventories passed directly: arith 189/68, real 255/17, rational 24/2, with independently verified fixture totals in 0.364 seconds combined. Full gate AUnit is still running; no further code changes are needed.
- 2026-11-28T22:08:05Z launcher: no commit for 60 s; 180 s elapsed. Files changed so far: docs/worker-notes/demand-8d2ceb625f0c4734a6c6b5caa80d32dd.md, tests/features/compat_arith_real_rational.feature, tests/src/arith_real_rational_runner.adb, tests/src/compat_arith.adb, tests/src/compat_rational.adb, tests/src/compat_real.adb, tests/test_bdd_compat_arith_real_rational.py.
