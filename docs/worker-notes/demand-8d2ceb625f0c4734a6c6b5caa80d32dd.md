I will fix the reported BDD bloat and unused-step findings while preserving the existing replay criteria.
I will inspect repository guidance and reuse the existing replay test helpers where suitable.
I will run the focused BDD tests and declared gate, recording any toolchain limits.
Consolidated three inventory steps into one and reused explicit BDD registration from the factor bridge: seven functions remain. Focused pytest skipped because pytest-bdd is absent; gate and tool availability checks are next.
Vulture reports no findings; AST confirms six functions (correction to the earlier estimate), below the eight-function budget. gnatcheck is unavailable through Alire. Development/release builds passed; the gate is running AUnit, and the focused runner is being built.
All three focused checked inventories passed directly: arith 189/68, real 255/17, rational 24/2, with independently verified fixture totals in 0.364 seconds combined. Full gate AUnit is still running; no further code changes are needed.
