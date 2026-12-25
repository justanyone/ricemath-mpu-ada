# Changelog
All notable changes to this crate are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the crate follows [Semantic Versioning](https://semver.org/). A version is released only when its tag is pushed;
`tools/tag_release.sh` (see [docs/releasing.md](docs/releasing.md)) sets the date of the section it tags.
## [Unreleased]
### Added
- `tools/docs.sh`: runs GNATdoc and prints the number of undocumented public subprograms. GNATdoc is not installed on
  the development host, so the script exits 2 with `tool missing: gnatdoc` and is not a gate step yet.
- `tools/prove.sh` and `tools/cover.sh` (GNATprove and GNATcoverage runs; not measured, the tools are not installed),
  `tools/mutate.py` (mutation testing), the benchmark harness in `bench/` and the records in `docs/`.
- A README with install, a usage example that the test suite runs (`tests/src/readme_example.adb`), the package
  overview and the measured numbers.
- This changelog.
### Changed
- AGENTS.md lists the steps of `tools/gate.sh` as they are; PLAN.md holds the answers to its verified items.
## [1.0.0] - UNRELEASED
### Added
- The first Alire release of `math_prime_util`, a port of Math::Prime::Util (MPU) 0.75. It holds 427 of the 428 MPU 0.75
  functions, by area: primality (`Is_Prime`, BPSW), sieves and prime counts, factoring (`Factor`, `Factor.Wide`),
  arithmetic functions (totients, Moebius, divisor sums), modular arithmetic, combinatorics, families, iterators,
  random primes, proving, and errors and contracts. `is_higgs_prime` is marked not applicable: it is not in the
  MPU 0.75 exports. [STATUS.md](STATUS.md) lists each function with its tick.
- The bigint tier: `Math_Prime_Util.Big` and `Math_Prime_Util.Big.Arith`, unbounded integers for the functions that
  need them.
- Verification records in `docs/verification.md`: the fixture replay, the test counts and the benchmark rows. No SPARK
  proof count and no statement or decision coverage number is claimed: GNATprove and GNATcoverage were not run
  (`not measured`).
- The release tooling: `tools/tag_release.sh` (tags only a checked release commit) and `tools/release_check.sh`
  (offline metadata, tag, worktree, build and archive checks).
### Notes
- Licence: MIT, see [LICENSE-MIT](docs/LICENSE-MIT) and [NOTICE](NOTICE). The port derives from Math::Prime::Util by
  Dana Jacobsen, which is permitted by its author (asked 2026-10-21, given 2026-11-02; permission record in `docs/licence-permission.md`).
## [0.1.0] - not released
The first release was planned after phase 2 of PLAN.md; it was not published, and version 1.0.0 is the first release.
It holds the packages that exist under `src/` today, each a port of the MPU 0.75 routines named in its spec:
- `Math_Prime_Util` (root: `U64`, `U128`, `Version`) and `Errors`, `Config`.
- Primes and factoring: `Sieve`, `Primality`, `Proving`, `Lucas`, `Count`, `Factor`, `Factor.Classes`, `Factor.Wide`, `Families`,
  `Goldbach`, `Powers`.
- Integer and number theory: `Int`, `Int.Wide`, `Arith`, `Arith.Totients`, `Modular`, `Combinat`, `Rational`, `Real`,
  `Bits`, `Bit_Positions`.
- Digits and vectors: `Digit_Operations`, `Digit_Operations.Bigints`, `Vec`, `Vec.Folds`.
- Iteration and randomness: `Iter`, `Iter.Ranges`, `Random`, `Random_Primes`.
- Unbounded tier: `Big`, `Big.Arith`.
- Internal (private) packages: `Count.Lmo`, `Intmont`, `Wide_Primality`.

[STATUS.md](STATUS.md) lists which of the 428 MPU functions are ticked; the others are not in this release.

[Unreleased]: https://github.com/justanyone/ricemath-mpu-ada/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/justanyone/ricemath-mpu-ada/releases/tag/v1.0.0
