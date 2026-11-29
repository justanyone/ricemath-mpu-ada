# Changelog
All notable changes to this crate are listed here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the crate follows [Semantic Versioning](https://semver.org/). No version has been released or tagged yet.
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
## [0.1.0] - not released
The first release is planned after phase 2 of PLAN.md; `alire.toml` carries `0.1.0-dev`. It holds the packages that
exist under `src/` today, each a port of the MPU 0.75 routines named in its spec:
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
