# math_prime_util guide

This guide shows how to use the Ada port of Math::Prime::Util (MPU) 0.75 with small, runnable programs.
Each content page quotes one program from the `examples/` crate and lists its expected output. The gate
(`tools/gate.sh`) builds every program and compares its output with `examples/expected/<name>.txt`.

API reference: [https://justanyone.github.io/ricemath-mpu-ada/](https://justanyone.github.io/ricemath-mpu-ada/)
MPU reference (Perl): [https://metacpan.org/pod/Math::Prime::Util](https://metacpan.org/pod/Math::Prime::Util)

## Pages

- [Getting started](getting-started.md): first program, primes, factoring, and reading results.
- [Primality](primality.md): deciding whether one number is prime.
- [Sieve and counts](sieve-and-counts.md): prime lists, next prime, and prime sums.
- [Factoring](factoring.md): prime factors and factor predicates.
- [Arithmetic functions](arithmetic-functions.md): totient, Moebius, Mertens, and divisor sums.
- [Modular arithmetic](modular.md): multiplicative orders, division mod n, and residues.
- [Combinatorics](combinatorics.md): factorials, binomials, Catalan numbers, and partitions.
- [Families](families.md): prime powers and perfect powers.
- [Iterators](iterators.md): walking through primes with a cursor.
- [Vectors and sets](vectors-and-sets.md): results returned as vectors.
- [Random](random.md): seeded generators and bounded values.
- [Proving](proving.md): primality proofs and the AKS test.
- [Big integers](bigint.md): values beyond 128 bits.
- [Errors and contracts](errors-and-contracts.md): undefined results and checked conversions.

## Contributors and migration

- [Migrating from Perl](../migrating-from-perl.md): Perl-to-Ada naming, undef and croak mappings, and a side-by-side example.
- [Contributing](../CONTRIBUTING.md): the gate, the fixtures and how to add a function.

## Examples crate

The programs live in `examples/src/`, the crate is `examples/alire.toml`, and the expected outputs are in
`examples/expected/`. Build and run them with `tools/gate.sh`; no network access is needed.
