# Contributing

Thank you for helping. Start from the guide index, [guide/index.md](guide/index.md), for the runnable
examples, and from [AGENTS.md](../AGENTS.md) for the working rules. This page covers the three things
a change most often touches: the gate, the fixtures and adding a function.

## The gate

Run the merge gate before you ask for a review:

```
tools/gate.sh
```

The gate is the single check a head must pass. It builds the library in the development and release
profiles, runs the test runner, checks `STATUS.md`, runs the offline link check on `README.md` and
`docs/`, builds the examples and compares each program's output with `examples/expected/<name>.txt`, and
runs the pytest-bdd step when `pytest` and `pytest_bdd` can be imported. The gate uses no network. The
first red step stops the run, so fix the step it names and run the gate again.

Do not call a test, a proof or a coverage number ready unless you ran it. GNATprove and GNATcoverage are
not part of the gate; see [verification.md](verification.md).

## Fixtures

The expected results come from the oracle, not from this code:

- `tests/fixtures/*.tsv` holds rows recorded from Math::Prime::Util 0.75. The Rust port in
  `justanyone/math-prime-util` uses the same files.
- `reference/mpu/` holds the Perl reference copy. Treat it as read-only.
- Tests compare the Ada answers with the fixture rows. The tests never call Perl.

Do not edit a fixture by hand to make a test pass. If a row looks wrong, record the case in an issue and
compare it with the Perl reference before you change anything.

## Adding a function

1. Find the MPU name in `reference/mpu/` and choose the package that holds its area (see the API
   overview in [../README.md](../README.md)). Name the Ada subprogram in Ada_Case, as described in
   [migrating-from-perl.md](migrating-from-perl.md).
2. Add the declaration to the package spec with its `Pre` and `Post` contracts. Public subprograms
   must carry contracts, and the development profile runs them as assertions.
3. Write the body. Use the native `U64` or `U128` tier when the answer fits, and the `Big` tier
   otherwise. Keep packages that do arithmetic inside the SPARK subset.
4. Add tests in `tests/src/` that check the fixture rows for the function, and at least one edge case
   (zero, one, the largest native input, and an input that must give an undefined result).
5. Update the function's line in `STATUS.md` through `tools/status.py`. The file is generated; the
   gate's status step checks it.
6. If the function appears in a guide page, add a runnable example under `examples/` and its expected
   output under `examples/expected/`.
7. Run `tools/gate.sh` and fix each red step.

Each new test must finish in under one minute.
