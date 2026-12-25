# ricemath-mpu-ada

[![Alire](https://img.shields.io/badge/alire-math__prime__util-blue)](https://alire.ada.dev/crates/math_prime_util.html)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](docs/LICENSE-MIT)
[![CI](https://github.com/justanyone/ricemath-mpu-ada/actions/workflows/ci.yml/badge.svg)](https://github.com/justanyone/ricemath-mpu-ada/actions/workflows/ci.yml)

An Ada port of Perl's [Math::Prime::Util](https://metacpan.org/pod/Math::Prime::Util) (MPU) 0.75: primality tests,
sieves and prime counts, integer factoring, and the number-theory toolbox around them. Sibling of the Rust port,
[justanyone/math-prime-util](https://github.com/justanyone/math-prime-util).

The crate is `math_prime_util`, version `1.0.0`. [STATUS.md](STATUS.md) lists every one of the 428 MPU functions
with its tick, and [CHANGELOG.md](CHANGELOG.md) lists what the release holds.

- **Same names and answers as MPU.** Function names are in Ada_Case; results are checked against the committed
  oracle fixtures recorded from MPU 0.75 (shared with the Rust port). The tests never call Perl.
- **Native tiers.** `U64` and `U128` (modular unsigned types) for the native functions; the unbounded tier uses
  Ada 2022 `Big_Integers` (package `Math_Prime_Util.Big`). Packages that do arithmetic are in the SPARK subset.
- **Checked by contracts.** Public subprograms carry `Pre` and `Post` aspects; the test builds run them as assertions.

## Installation

Add the crate with Alire:

```
alr with math_prime_util
```

or name it in the `alire.toml` of your crate:

```
[depends-on]
math_prime_util = "^1.0.0"
```

The library uses Ada 2022 syntax in its specs, so the crate that uses it must compile as Ada 2022. Add this to the
`alire.toml` of your crate:

```
[build-switches]
"*".ada_version = "Ada2022"
```

`alr build` then builds the library with your program.

### From a checkout

The crate is not yet published to the Alire index. Use a local checkout and `alr` with `--use=PATH`:

```
git clone https://github.com/justanyone/ricemath-mpu-ada
alr init --bin my_app && cd my_app
alr with math_prime_util --use=../ricemath-mpu-ada
```

This pin form was tried with `alr` 2.1.1, offline, in a throwaway crate; it builds and runs the example below.

### Manual installation

Build the checkout with `alr build --release` (or `alr build --development`), then point your GNAT project at
`math_prime_util.gpr` in the checkout. Keep the Ada 2022 switch above in your project, because the specs need it.

## Usage

The guide has one runnable program per topic: [docs/guide/index.md](docs/guide/index.md). The published API is at
[justanyone.github.io/ricemath-mpu-ada](https://justanyone.github.io/ricemath-mpu-ada/).

This program uses three packages. It prints four lines and is run by the test suite on every gate (the unit
`tests/src/readme_example.adb` holds the same lines as `Run`).

```ada
with Ada.Text_IO;
with Math_Prime_Util.Count;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;

procedure Run is
   use Ada.Text_IO;
   package Count renames Math_Prime_Util.Count;
   package Factor renames Math_Prime_Util.Factor;
   package Primality renames Math_Prime_Util.Primality;
   subtype U64 is Math_Prime_Util.U64;
   F : constant Factor.Factor_List := Factor.Factor (600_851_475_143);
begin
   Put_Line ("97 is prime: " & Boolean'Image (Primality.Is_Prime (97)));
   Put_Line ("primes up to a million:"
             & U64'Image (Count.Prime_Count (1_000_000)));
   Put_Line ("the 1000th prime:" & U64'Image (Count.Nth_Prime (1_000)));
   Put ("600851475143 =");
   for I in 1 .. F.Count loop
      Put (U64'Image (F.Value (I)));
   end loop;
   New_Line;
end Run;

-- Expected output (the program prints these four lines):
--   97 is prime: TRUE
--   primes up to a million: 78498
--   the 1000th prime: 7919
--   600851475143 = 71 839 1471 6857
```

Output:

```
97 is prime: TRUE
primes up to a million: 78498
the 1000th prime: 7919
600851475143 = 71 839 1471 6857
```

## Features

Each table lists one area of the library: the Ada function, what it does, and its complexity. A `—` in the
complexity column means the spec does not state a complexity for that routine. Each row names the MPU routine
it ports in the spec comments.

### Primality

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Primality.Is_Prime` (`U64`) | Three-valued result for a 64-bit value: 0 composite, 2 prime. | — |
| `Math_Prime_Util.Primality.Is_Prime` (`U128`) | Boolean primality of a 128-bit value. | — |
| `Math_Prime_Util.Big.Primality.Is_Prime` | Primality result for a big integer (2 prime, 0 composite). | — |

### Sieves and prime counts

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Sieve.Primes` | Vector of primes up to a bound. | — |
| `Math_Prime_Util.Sieve.Next_Prime` | Strict successor prime, as an optional value. | — |
| `Math_Prime_Util.Sieve.Sum_Primes` | Sum of primes in a range, as an optional value. | — |
| `Math_Prime_Util.Count.Prime_Count` | Number of primes up to a bound. | — |
| `Math_Prime_Util.Count.Nth_Prime` | The Nth prime. | — |

### Factoring

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Factor.Factor` | Prime factors with repeats. | — |
| `Math_Prime_Util.Factor.Prime_Omega` | Number of distinct prime factors. | — |
| `Math_Prime_Util.Factor.Prime_Bigomega` | Number of prime factors counted with multiplicity. | — |
| `Math_Prime_Util.Factor.Is_Square_Free` | True when no prime appears twice. | — |
| `Math_Prime_Util.Factor.Is_Semiprime` | True for a product of two primes. | — |
| `Math_Prime_Util.Factor.Divisors` | Divisors of N in ascending order, as a vector. | — |

### Arithmetic functions

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Arith.Euler_Phi` | Euler totient of a signed input. | — |
| `Math_Prime_Util.Arith.Moebius` | Moebius function: -1, 0, or 1. | — |
| `Math_Prime_Util.Arith.Mertens` | Running sum of the Moebius function. | — |
| `Math_Prime_Util.Arith.Divisor_Sum` | Sum of divisors, as an optional value. | — |

### Modular arithmetic

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Modular.Znorder` | Multiplicative order of a unit modulo n, optional. | — |
| `Math_Prime_Util.Modular.Divmod` | Division modulo n, optional (undefined when no inverse exists). | — |
| `Math_Prime_Util.Modular.Sqrtmod` | A square root modulo n, optional. | — |
| `Math_Prime_Util.Modular.Is_Qr` | True when a is a square modulo n. | — |

### Combinatorics

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Combinat.Factorial` | N!, optional. | — |
| `Math_Prime_Util.Combinat.Binomial` | N choose K, optional. | — |
| `Math_Prime_Util.Combinat.Catalan_Number` | The Nth Catalan number, optional. | — |
| `Math_Prime_Util.Combinat.Partitions` | Number of integer partitions of N, optional. | — |

### Families

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Powers.Prime_Power_Count` | Count of prime powers up to N. | — |
| `Math_Prime_Util.Powers.Is_Prime_Power` | Nonzero when N is a prime power. | — |
| `Math_Prime_Util.Powers.Is_Perfect_Power` | True when N = m^k for some m and k at least 2. | — |

### Iterators

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Iter.Prime_Iterator` | Cursor positioned at the first prime at or after Start. | — |
| `Math_Prime_Util.Iter.Next` | Returns the current prime and advances the cursor. | — |

### Random

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Random.Srand` | Seeds a generator with a 64-bit value. | — |
| `Math_Prime_Util.Random.Urandomr` | Uniform value in a closed range. | — |

### Proving

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Proving.Is_Provable_Prime` | Proof status: 2 proven prime, 0 composite. | — |
| `Math_Prime_Util.Proving.Is_Aks_Prime` | Boolean result of the AKS test. | — |

### Big integers

| Function | Purpose | Complexity |
| --- | --- | --- |
| `Math_Prime_Util.Big.Value` | Parse a decimal string into a big integer. | — |
| `Math_Prime_Util.Big.Image` | Decimal text of a big integer. | — |
| `Math_Prime_Util.Big.Fits_U64` | True when a big integer fits in 64 bits. | — |
| `Math_Prime_Util.Big.To_U64` | Conversion that rejects values outside 64 bits. | — |

### Errors and contracts

Overflow gives an undefined result (for example `Math_Prime_Util.Combinat.Factorial`). Documented MPU `croak`
cases raise the exceptions of `Math_Prime_Util.Errors`. Contracts are assertions in the development and test
builds and are off in the release profile.

### Package map

One line per package under `src/`, taken from its spec. `Math_Prime_Util` is the root package (types `U64`,
`U128`, `Version`). Five packages are `private` (internal): `Big.Fixed`, `Big.Proving.EC_Affine`, `Count.Lmo`, `Intmont` and
`Wide_Primality`.

| Package (`Math_Prime_Util.` ...) | What it holds |
| --- | --- |
| `Arith` | totients, Moebius, divisor sums and related arithmetic |
| `Arith.Totients` | the remaining totient functions (Carmichael lambda, Dedekind psi, ...) |
| `Big` | unbounded integer tier on Ada 2022 `Big_Integers` (shared parsing and conversion) |
| `Big.Arith` | unbounded counterparts of the integer arithmetic |
| `Big.Combinat` | unbounded combinatorics (Bell, Catalan, Stirling, partitions, factorial forms, ...) |
| `Big.Counts` | unbounded prime counts, bounds and estimates, the nth prime, polygonal numbers |
| `Big.Factor` | unbounded factoring, divisor and arithmetic-function operations |
| `Big.Families` | unbounded prime and number families over intervals (twin primes, semiprimes, cluster sieves, ...) |
| `Big.Family_Bounds` | unbounded counts and nth values of the K-almost primes as estimates and bounds |
| `Big.Family_Counts` | unbounded family counts, sums and nth values (almost primes, powerful numbers, Mertens, ...) |
| `Big.Family_Nth` | unbounded nth values of the almost prime, omega prime and powerful families |
| `Big.Functions` | unbounded arithmetic functions (totients, Moebius, divisor sums, ...) |
| `Big.Goldbach` | unbounded Goldbach partitions |
| `Big.Iter` | callback iterators over unbounded bounds |
| `Big.Modular` | unbounded modular arithmetic, Chinese remainder, Lucas residues, combinatorial residues |
| `Big.Predicates` | unbounded integer predicates (almost prime, powerful, Carmichael, ...) |
| `Big.Primality` | unbounded Lucas and modular pseudoprime tests |
| `Big.Proving` | unbounded primality proving (BLS75 n-1, AKS, verification of MPU 1.0 certificates) |
| `Big.Random` | seeded random integers and primes of any size |
| `Big.Rational` | unbounded rational functions and continued fractions |
| `Big.Sequences` | unbounded integer sequences (Lucas U and V, Fibonacci, primorials, power sums, Frobenius number) |
| `Bit_Positions` | native 64-bit operations by zero-based bit position |
| `Bits` | native 64-bit bitwise logic |
| `Combinat` | native combinatorics (factorial, subfactorial, ...) |
| `Config` | `Prime_Get_Config` and `Prime_Set_Config`, and the platform constants |
| `Count` | prime counting, `Nth_Prime`, and the count bounds and estimates |
| `Digit_Operations` | digit conversion and checked integer operations |
| `Digit_Operations.Bigints` | the unbounded versions of the digit operations |
| `Errors` | the exceptions for documented MPU `croak` cases |
| `Factor` | integer factoring |
| `Factor.Classes` | factor classes (Carmichael, quasi-Carmichael, ...) |
| `Factor.Wide` | factoring of inputs up to 128 bits (trial division, Brent rho, wide primality) |
| `Families` | number-family sieves and estimates (Chen primes, Gaussian primes, lucky numbers, ...) |
| `Goldbach` | Goldbach partitions |
| `Int` | integer helpers (gcd, powers, roots, logs, valuations, modular arithmetic on `U64`) |
| `Int.Wide` | 128-bit arithmetic used by the wide factoring paths |
| `Iter` | callback iterators for the MPU `for*` routines |
| `Iter.Ranges` | filtered ranges for the iterators |
| `Lucas` | Lucas sequences |
| `Modular` | modular helpers (roots, Cornacchia, discrete log, factorial and binomial mod) |
| `Powers` | prime powers and perfect powers |
| `Primality` | primality predicates (`Is_Prime` and the tests behind it) |
| `Proving` | primality proofs (AKS and the native proof shortcut) |
| `Random` | seeded random byte generator |
| `Random_Primes` | random primes and random selections |
| `Rational` | rational arithmetic, continued fractions, convergents |
| `Real` | real functions (Ei, Li, Riemann zeta, ...) |
| `Sieve` | the mod-30 sieve, `Next_Prime` and prime ranges |
| `Vec` | vector and set operations |
| `Vec.Folds` | callback folds over native vectors |

The comments in each spec say which C or Perl routine of MPU a subprogram ports.

## Verification

### Package proof levels

Packages that do arithmetic carry `SPARK_Mode => On`; the candidates for proof are the packages with that aspect.
**No proof was measured.** GNATprove is not installed on the development host, so there is no proved-check count,
no unproved-check count and no list of packages in proof. The proof command is:

```
sh tools/prove.sh
```

It exits 0 when every check is proved, 1 for an unproved check or a tool failure, and 2 when GNATprove is missing.
`tools/prove.sh` is tested with stand-in tools only; see [docs/verification.md](docs/verification.md).

### Coverage

**No coverage was measured.** GNATcoverage is not installed; `tools/cover.sh` is tested with stand-in tools only.
See [docs/verification.md](docs/verification.md).

### Measured numbers

Every number below is the output of the named command, run on the final tree of this release.

| What | Value | Command |
| --- | ---: | --- |
| Tests run and passed | 710 | `tools/gate.sh` (the line `tests-run total` of the tests-run step, the sum over its parts) |
| Fixture files | 45 | `ls tests/fixtures/*.tsv \| wc -l` |
| Fixture rows | 286980 | `grep -vh '^#' tests/fixtures/*.tsv \| grep -c .` |
| STATUS.md functions done | 427 of 428 (1 `[-]`, not applicable: `is_higgs_prime`) | `python3 -I tools/status.py --check` (exit 0) |
| SPARK proof | not measured | GNATprove is not installed; see [docs/verification.md](docs/verification.md) |
| Statement and decision coverage | not measured | GNATcoverage is not installed; see [docs/verification.md](docs/verification.md) |

### Benchmarks

Benchmark, one manual run on a shared host (trillian, GNAT 16.1.0, release profile, 2026-11-28; Perl is MPU 0.75
XS). The ratio is Ada seconds divided by Perl seconds; above 1 means Ada was slower. These are single observations
from a loaded host, not guarantees; the table is copied from [docs/performance.md](docs/performance.md), which
holds the commands and the host.

| Workload | Ada seconds | Perl seconds | Ada/Perl |
| --- | ---: | ---: | ---: |
| is_prime | 0.541383022 | 0.809909280 | 0.668 |
| bpsw | 0.152676330 | 0.122482685 | 1.247 |
| next_prime | 4.512025693 | 0.343788493 | 13.124 |
| prime_count_1e10 | 0.046746757 | 0.006445639 | 7.252 |
| prime_count_1e12 | 0.526662383 | 0.101196995 | 5.204 |
| nth_prime | 0.078267417 | 0.011462225 | 6.828 |
| factor_semiprime | 16.553533868 | 10.978746398 | 1.508 |
| factor_small | 0.029619948 | 0.025009623 | 1.184 |

The performance goal is within 1.5x of the C; the table shows where it is not met yet.

### API documentation

The published API is at [justanyone.github.io/ricemath-mpu-ada](https://justanyone.github.io/ricemath-mpu-ada/).
`tools/docs.sh` runs GNATdoc; GNATdoc is not installed on the development host, so the generated pages are built
elsewhere (see PLAN.md section 2).

### Other verification documents

[docs/mutation-testing.md](docs/mutation-testing.md), [docs/upstream-findings.md](docs/upstream-findings.md) and
[docs/bigint-coverage.md](docs/bigint-coverage.md) hold the mutation, upstream and big-integer coverage records.

## Running tests

Run the whole gate from the checkout:

```
sh tools/gate.sh
```

The gate builds the development library (style checks and contracts on), the release library and the tests, runs
the test runner in parallel parts (`MPUADA_GATE_PARTS`, default 4), checks the function checklist, runs the guide
examples and compares each output with `examples/expected/<name>.txt`, runs the offline link check
(`python3 -I tools/check_links.py`), and runs the pytest-bdd scenarios in `tests/`. The gate uses no network.
The pytest-bdd step prints one line and does not run when `pytest` or `pytest_bdd` cannot be imported.

To run only the Alire test action, use `alr test` (it runs `tools/test.sh`).

## Contributing

Read [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md) for the gate, the fixtures and how to add a function, and
[docs/migrating-from-perl.md](docs/migrating-from-perl.md) for the naming rules and the undef and croak mappings.
The working rules are in [AGENTS.md](AGENTS.md), the design in [PLAN.md](PLAN.md), and the sibling implementation
is the Rust port at [github.com/justanyone/math-prime-util](https://github.com/justanyone/math-prime-util).

### Branches

`main` holds releases. Work lands on `dev-mpuada-NNN` branches through pull requests. Tags and the publishing steps
are in [docs/releasing.md](docs/releasing.md).

## License

MIT. See [LICENSE-MIT](docs/LICENSE-MIT) and [NOTICE](NOTICE).

This port derives from Math::Prime::Util by Dana Jacobsen, with MIT licensing
permitted by its author (asked 2026-10-21, given 2026-11-02); see the [permission record](docs/licence-permission.md).
The upstream reference copy retains its own licence.
