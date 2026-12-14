# AGENTS.md: ricemath-mpu-ada

Ada port of Perl's Math::Prime::Util (MPU) 0.75. Read PLAN.md first, then STATUS.md. This file holds the rules
for every agent session and worker subtask in this repo. CLAUDE.md points here.

## Ground rules

- Follow established Ada conventions unless the owner says otherwise: Ada_Case identifiers, one spec/body per
  unit, hierarchical child packages (`Math_Prime_Util.Factor`), `.ads`/`.adb` naming from the unit name,
  Ada 2022, the Ada Style Guide / GNAT style (`-gnaty`) for layout. The Rust port's rule applies here too: the
  library should look native to Ada users.
- The oracle is MPU 0.75 (`reference/mpu/`, read-only, never edit) and the committed fixtures
  (`tests/fixtures/*.tsv`, copied from the Rust port). Tests never call Perl.
- A port commit cites the C function it translates (file and function) in the commit text.
- Where MPU is mathematically wrong, assert the correct value, skip the row with a named comment, and add it to
  `docs/upstream-findings.md`. Never edit a fixture to make a test pass.
- Work branch is `dev-mpuada-NNN`; `main` holds releases only. Do not push to `main`.

## Toolchain (use Alire; no system-wide installs)

- `alr build`, `alr test`, `alr exec -- <command>`; pinned dependencies live in `alire.lock`.
- Warnings are errors in every profile: `alire.toml` and `tests/alire.toml` set `"*".compile_checks = "Errors"`.
  Verified with `alr -n build --<profile> -- -v` (development, release, validation) and the tests crate: every
  Ada compile command carries `-gnatwa -gnatw.X -gnatVa -gnatwe` (all warnings, warnings and style messages are
  errors). Fix a warning in the source; never add `pragma Warnings`, `pragma Unreferenced` or a suppression switch.
- Gate: `tools/gate.sh` must be green before a head is ready. It runs, in order:
  `gate-parts-tests` (`python3 -I tools/test_gate_parts.py`, the tests-run logic with a stand-in runner),
  `build-development` (`alr -n build --development`), `build-release` (`alr -n build --release`),
  `tests-build` (`alr -n build` in `tests/`), `tests-run` (`tools/gate_tests_run.sh`: `test_runner
  --list-parts N`, then N processes `test_runner --part I N` at the same time, N from `MPUADA_GATE_PARTS`,
  default 4, 1 runs the runner one time; verdict checks on each part, the line `tests-run total`, and the
  sum of the tests run must equal the listed routines; tests that run at the same time share no file),
  `status-tests` (`python3 -I tools/test_status.py`), `status-generate`
  (`python3 -I tools/status.py --output obj/STATUS.md`), `status-check`
  (`python3 -I tools/status.py --output obj/STATUS.md --check`), `bigint-coverage`
  (`python3 -I tools/check_bigint_coverage.py`, then the same with `--self-test`), `prove-tests`
  (`python3 -I tools/test_prove.py`), and `cover-tests` (`python3 -I tools/test_cover.py`). The gate checks a
  build copy; the factory regenerates the tracked `STATUS.md` after merge. `tools/prove.sh`, `tools/cover.sh`
  and `tools/docs.sh` are not gate steps: each joins the gate after its standalone run with the real tool is
  green (GNATprove, GNATcoverage and GNATdoc are not installed; each script exits 2 with `tool missing: <tool>`).
  Python steps set `PYTHONDONTWRITEBYTECODE=1`. Formatter and gnatcheck steps are not available offline on
  this host (see PLAN.md section 7). Keep `tools/gate.sh` and `.github/workflows/ci.yml` in step:
  same steps, same switches; CI invokes the gate directly.
- Workers may be offline: build and test must not fetch. Run `alr update` once on a connected host after an
  `alire.toml` change and commit `alire.lock`.
- Run local test runs and builds at `nice -n 10`.

## Code practices

- Every public subprogram has a spec comment (what, units, errors) and `Pre`/`Post` aspects where the contract is
  checkable. Preconditions raise `Constraint_Error`/`Assertion_Error` under `-gnata`; documented MPU `croak`
  cases raise the exceptions in `Math_Prime_Util.Errors`. No bare `when others =>` handlers; no `pragma Suppress`
  or `pragma Unreferenced` to hide a warning; no `Unchecked_Conversion` or `Unchecked_Deallocation` outside
  `Math_Prime_Util.Int` (and each one needs a comment and a test).
- Use strong types: `U64` / `U128` are modular types, indices and counts use constrained subtypes. Modular
  arithmetic overflow is intended only in the types declared modular; everything else must not overflow.
- Do not use `**` on a `Big_Integer` base that can be negative; use `Math_Prime_Util.Big.Arith.Big_Power`.
- Packages that do arithmetic on 64/128-bit values are written in the SPARK subset (`SPARK_Mode => On`) and
  proved with `gnatprove --level=2` with no unproved checks. Do not add `pragma Assume` without a comment and an
  owner-visible note in the PR text.
- Shared state (the sieve cache) is a protected object. No other package-level mutable state.
- Release builds drop checks (`-gnatp`) only after the checked build passes; tests never run with checks off.
- Take performance claims from `bench/` runs on the same host against the C build, not from reading code.

## Test practices (target: exceptionally good coverage)

1. Compat tests: one AUnit test unit per MPU `t/*.t` family, named `Compat_<Family>`, replaying
   `tests/fixtures/<family>.tsv` exactly. A new function ships with its fixture rows in the same PR.
2. Contracts run as assertions in every test build (`-gnata`).
3. Property tests (`Prop_<Family>`): seeded generator, seed printed on failure, laws listed in PLAN.md section 7.
4. Edge inputs for every integer function: 0, 1, 2, 2^32±1, 2^63±1, 2^64-1, 128-bit boundaries.
5. Coverage: GNATcoverage statement ≥ 95% and decision ≥ 90% per package. Add tests, not exemptions; an
   exemption needs a source comment with the reason.
6. Mutation checks on changed packages (`tools/mutate.py`) are nightly; log survivors in
   `docs/mutation-testing.md`, reasoning each as equivalent or killing it with a test.
7. A bug fix starts with a failing test that reproduces it.
8. Tests are deterministic and offline, finish in the gate's time budget, and write only under the build
   directory (`obj/`), never under `/tmp` or the source tree. A test asserts no limit on
   wall-clock time; a time limit in a test is a limit on the processor time of the test process,
   measured with `Test_Timing`, and it is `Test_Timing.Limit_Seconds`; a time budget of the design is
   a comment and a printed measure.

## Process

- STATUS.md ticks come from `tools/status.py` after a merge; do not edit the function lines by hand.
  The release/publishing checklist at the top of STATUS.md is edited by hand.
- Keep changes to the smallest edit that does the job; start work at once; no features beyond the task.
- Commit after each completed step with a message that says what and why. Do not commit `obj/`, `lib/`,
  `bin/`, `alire/`, `config/`, `.codegraph/`, or coverage output.
- Publishing to Alire is an owner-run step (PLAN.md section 3). Never run `alr publish`, push a release tag,
  or put a token in the repo or in a command line.
- Licence: `GPL-1.0-or-later OR Artistic-1.0-Perl`, with the NOTICE statement of changes. Keep `NOTICE` correct
  when third-party material is added.
