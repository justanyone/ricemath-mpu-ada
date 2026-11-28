Review the existing range-helper patch and preserve its required behavior.
Reduce the patch to the 400-line budget by reusing existing helpers and simplifying tests.
Run the configured gate and investigate the gnatcheck report failure.
Reused scalar cofactor functions in the segmented sieve and consolidated test setup without removing cases; gnatcheck is absent from PATH and from the declared gate.
Consolidated root assertions and reused test vectors; corrected an overly broad iterator replacement before testing.
The first build exposed a type-name ambiguity from the consolidated scope; qualified Optional_U64 and rebuilt. Removed repeated range initialization and retained every test case.
Indexed replay fixes the linker issue. The gate reached its full test run; restored the sieve forward declaration to avoid a new GNAT style diagnostic. Alire cannot spawn gnatcheck on this host.
The full suite is still running; the final development build checks the restored declaration. No fixture, suite registration, or STATUS changes were introduced during repair.
