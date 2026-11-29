Repair attempt: inspect existing wide-random changes and fix the reported static-check findings.
Preserve the requested replay and complete 416-export coverage record while reducing avoidable code.
Run focused BDD checks and the declared project gate; record any tool limitations.
Confirmed the mandatory inventory alone needs 416 rows, above the 400-line patch budget; removing export rows would violate the task. Fixed shared-step registration and regex narrowing; next run focused checks.
Ruff defaults, Pyright, and Vulture pass on the repaired bridge. System pytest skips because pytest-bdd is missing; the project gate is building. Next locate the existing test interpreter and run focused replay.
The focused Ada replay confirms 464 replayed / 42 skipped and 354 bit-exact failures. mw-test accepts the Python filename but runs zero AUnit tests, so it is not evidence of BDD success. pytest-bdd is absent; no network installation is permitted.
Direct execution of the inventory assertion functions passes: 416 unique oracle exports, all Big child packages, and 45 files / 286980 rows. Static F/FURB checks, Pyright and Vulture pass; gnatcheck executable is unavailable. Full gate is still in tests-run.
No warning suppressions or API changes were added. The repair reuses both shared BDD steps and run_selected; explicit registration also removes Vulture false positives. The 400-line total cannot include a required 416-line export table without an exception.
Rerunning default Ruff caught an import-spacing issue after compacting registration; its formatting fix is applied. Rechecking all reported Python findings now.
Python post-check repair is complete: default Ruff plus F/FURB, Pyright, and Vulture all pass. Remaining blockers are the pre-existing 354 replay mismatches and the impossible total-line budget; waiting for full gate completion.
