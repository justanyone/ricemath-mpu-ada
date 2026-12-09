# ricemath-mpu-ada
An Ada port of Perl's [Math::Prime::Util](https://metacpan.org/pod/Math::Prime::Util) (MPU) 0.75: primality tests,
sieves and prime counts, integer factoring, and the number-theory toolbox around them. Sibling of the Rust port,
[justanyone/math-prime-util](https://github.com/justanyone/math-prime-util).
The crate is `math_prime_util`, version `0.1.0-dev` (not released). It is a work in progress: [STATUS.md](STATUS.md)
lists every one of the 428 MPU functions with its tick, and [CHANGELOG.md](CHANGELOG.md) lists what a release holds.
## What it is
- **Same names and answers as MPU.** Function names are in Ada_Case; results are checked against the committed
  oracle fixtures recorded from MPU 0.75 (shared with the Rust port). The tests never call Perl.
- **Native tiers.** `U64` and `U128` (modular unsigned types) for the native functions; the unbounded tier uses
  Ada 2022 `Big_Integers` (package `Math_Prime_Util.Big`). Packages that do arithmetic are in the SPARK subset.
- **Checked by contracts.** Public subprograms carry `Pre` and `Post` aspects; the test builds run them as assertions.
## Install
The crate is not yet published to the Alire index. Use a local checkout and `alr` with `--use=PATH`:
```
git clone https://github.com/justanyone/ricemath-mpu-ada
alr init --bin my_app && cd my_app
alr with math_prime_util --use=../ricemath-mpu-ada
```
The library uses Ada 2022 syntax in its specs, so the crate that uses it must compile as Ada 2022. Add this to the
`alire.toml` of `my_app`:
```
[build-switches]
"*".ada_version = "Ada2022"
```
`alr build` then builds the library with your program. This pin form was tried with `alr` 2.1.1, offline, in a
throwaway crate; it builds and runs the example below.
## Usage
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
```
Output:
```
97 is prime: TRUE
primes up to a million: 78498
the 1000th prime: 7919
600851475143 = 71 839 1471 6857
```
## API overview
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
## Measured numbers
Every number below is the output of the named command, run on the final tree of this release candidate.

| What | Value | Command |
| --- | ---: | --- |
| Tests run and passed | 710 | `tools/gate.sh` (the line `tests-run total` of the tests-run step, the sum over its parts) |
| Fixture files | 45 | `ls tests/fixtures/*.tsv \| wc -l` |
| Fixture rows | 286980 | `grep -vh '^#' tests/fixtures/*.tsv \| grep -c .` |
| STATUS.md functions done | 427 of 428 (1 `[-]`, not applicable: `is_higgs_prime`) | `python3 -I tools/status.py --check` (exit 0) |
| SPARK proof | not measured | GNATprove is not installed; see [docs/verification.md](docs/verification.md) |
| Statement and decision coverage | not measured | GNATcoverage is not installed; see [docs/verification.md](docs/verification.md) |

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
## Documentation
- [STATUS.md](STATUS.md): the 428-function checklist and the Alire publishing checklist.
- [PLAN.md](PLAN.md): design, phases and the open items.
- [CHANGELOG.md](CHANGELOG.md): what each release holds.
- [AGENTS.md](AGENTS.md): the working rules, the gate and the test practices.
- [docs/guide/index.md](docs/guide/index.md): the runnable guide, the entry point for the documentation pages.
- [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md) and [docs/migrating-from-perl.md](docs/migrating-from-perl.md): contributing, and moving from Perl's Math::Prime::Util.
- [docs/](docs/): [verification.md](docs/verification.md), [performance.md](docs/performance.md),
  [mutation-testing.md](docs/mutation-testing.md), [upstream-findings.md](docs/upstream-findings.md).
- API docs: `tools/docs.sh` runs GNATdoc; GNATdoc is not installed on the development host, so no generated API
  docs exist yet (see PLAN.md section 2).
## Branches
`main` holds releases. Work lands on `dev-mpuada-NNN` branches through pull requests.
## License
MIT. See [LICENSE-MIT](docs/LICENSE-MIT) and [NOTICE](NOTICE).
This port derives from Math::Prime::Util by Dana Jacobsen, with MIT licensing
permitted by its author on 2026-11-22; see the [permission record](docs/licence-permission.md).
The upstream reference copy retains its own licence.
