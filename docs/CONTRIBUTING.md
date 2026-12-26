# Contributing

Thank you for helping with the Ada port of Math::Prime::Util (MPU) 0.75. The working rules are in
[AGENTS.md](../AGENTS.md); this page is the short version for a new contributor. Start with the
[guide](guide/index.md) if you want to see how the library is used.

## The gate

Run `tools/gate.sh` before you ask for a review. It is the merge gate: it checks the style and
contracts of a development build, builds the release profile, builds and runs the test suite,
regenerates and checks the function checklist in a build copy, runs the unit tests of the tools,
builds the guide examples and compares each output with `examples/expected/<name>.txt`, runs the
offline link check (`tools/check_links.py`), and runs the pytest-bdd scenarios in `tests/`.
The gate uses no network. Its first red step stops the run and names the failure.

Do not claim a test, proof or coverage number that you did not run. The README numbers are
measured by the commands it names.

## Fixtures

The oracle fixtures are `tests/fixtures/*.tsv`. They hold results recorded from MPU 0.75 and are
shared with the Rust port in `../math-prime-util`. The tests never call Perl. Do not edit a fixture
by hand to make a test pass: a changed expected value must come from MPU 0.75 or from the finished
Rust code, and the change needs a reason in the commit message. The generator is
`tools/gen_fixtures.pl`; read its header before you run it.

## Adding a function

1. Find the MPU routine in `reference/mpu/` (read-only) and in the Rust port. Use the same name in
   Ada_Case (see [migrating from Perl](migrating-from-perl.md) for the naming rules).
2. Put the specification in the package that matches its area, with a comment that names the C or
   Perl routine it ports, and `Pre` and `Post` aspects for its inputs and results.
3. Write the body. Keep the smallest edit that does the job.
4. Add tests under `tests/src/` and rows to the matching `tests/fixtures/*.tsv` file when MPU has a
   recorded answer. A new Given/When/Then test goes in `tests/features/` with a step module named
   `tests/test_bdd_<feature>.py`; reuse existing steps, and give each new step a one-line
   justification comment.
5. Run `tools/gate.sh`. Do not edit the tracked `STATUS.md`: the factory regenerates it after merge.

Each new test must finish in under one minute.

## Branches and pull requests

Work lands on `dev-mpuada-NNN` branches through pull requests. Publishing a release is the
maintainer's step, not part of a contribution.

## Other links

- [Published API](https://justanyone.github.io/ricemath-mpu-ada/)
- [Rust port](https://github.com/justanyone/math-prime-util), the sibling implementation whose fixtures are shared
- [Licence](../README.md#license)
