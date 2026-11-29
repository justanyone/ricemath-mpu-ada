Implement the assigned wide random replay using the existing Big.Random interface.
Preserve existing replay code and fixtures, and update only the assigned comments and documentation.
Build the 416-export coverage record from repository export and fixture metadata.
Run focused checks and the declared gate; use its replay verdicts for README totals.
- 2026-11-29T12:54:55Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: docs/worker-notes/demand-827abd4e429f4d8781580cabf34accb2.md.
Added the third replay and native skip cross-references; the first build attempt exposed an unwritable Alire runtime directory, so builds will use TMPDIR under obj.
Alire builds now run with XDG_RUNTIME_DIR under obj; enumerated the oracle's exact 416 exports and found 322 same-name Big entry points before alias resolution.
Checked build passes. Wrote the 416-export inventory with explicit native-only gaps and shared Big-capable Vec APIs; running the third replay before the full gate.
Focused replay fails at random.tsv:73 (urandomb 65): got 12167250717629140245, expected 32489370119990489433. Preserving the assertion and investigating seed semantics without editing protected Big.Random.
Verified hex seeding against tools/fixtures/random.pl and the native replay. Changed the new replay to check all selected rows before asserting failures, so mismatches cannot prevent coverage accounting. Full gate is running.
Added BDD scenarios for the exact replay, export inventory, and README package/fixture inventory, reusing the shared runner steps. The coverage record explicitly reports the current bit-exact failure rather than claiming green coverage.
Both BDD metadata scenario bodies pass when run directly; pytest-bdd is unavailable, so pytest skips the bridge. Regenerated only obj/STATUS.md: 427 completed inventory names, including all 416 MPU exports.
Correction: the metadata check exposed 45 files and 286980 rows on this checkout, not the packet's 44/286958. README now distinguishes the 44-file arithmetic/random corpus from the additional 22 configuration rows; the previous note claiming both bodies passed was premature.
Both metadata scenario bodies now pass against the actual branch fixture counts. Development/release builds and standalone status/prove/cover wrapper checks pass; the gate's complete AUnit run is still running.
The gate's full test process has not yet emitted its buffered verdict; waiting for replay summaries and the final test counts, with no library or fixture changes.
Focused third replay completed in 1.380514 seconds: replayed=464 skipped=42, with 354 bit-exact mismatches and one final failed assertion. Documented the measured failure; Big.Random and Big.Proving remain untouched.
Full gate ended red (test runner exit 1). Inspecting its captured tool output for the terminating exception before finalizing README test counts; the focused wide replay itself completed all rows.
The tool truncated the full gate output before its AUnit summary. Re-running the gate with live stdout filtered to replay verdicts and AUnit totals (no logfile reads) to recover trustworthy README numbers.
- 2026-11-29T13:04:15Z launcher: no commit for 60 s; 649 s elapsed. Files changed so far: README.md, docs/bigint-coverage.md, docs/worker-notes/demand-827abd4e429f4d8781580cabf34accb2.md, tests/features/big_wide_random.feature, tests/src/compat_big_native_wide.adb, tests/src/compat_random.adb, tests/src/compat_random_select.adb, tests/test_bdd_big_wide_random.py.
The filtered gate rerun has reached tests-run; builds remain green. Waiting for the AUnit totals, preserving all 354 failing fixture comparisons and the exact 464/42 accounting.
Filtered full-suite execution is still in progress; no edits to protected packages or generated STATUS.md. Focused replay remains deterministic at 464 attempted checks, 42 typed skips, 354 mismatches.
Final: third replay, 416-export record, API table and native cross-references are written; metadata checks pass, pytest-bdd is unavailable. Both gates ended red before final AUnit totals; builds and standalone wrapper checks pass. Remaining: resolve the 354 Big.Random bit-exact mismatches in its owning task, obtain a green gate and complete passing-suite totals. The actual 45-file/286980-row checkout is documented with the packet's 44-file/286958-row baseline distinguished.
