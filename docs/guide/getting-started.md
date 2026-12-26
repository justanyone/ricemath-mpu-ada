# Getting started

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

This page shows the first calls: a prime test, a prime list, and a factor list. The program is
`examples/src/getting_started.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Sieve.Primes`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-sieve.html#primes) | [`primes`](https://metacpan.org/pod/Math::Prime::Util#primes) | Primes from 2 up to a bound. |
| [`Math_Prime_Util.Primality.Is_Prime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-primality.html#is_prime) | [`is_prime`](https://metacpan.org/pod/Math::Prime::Util#is_prime) | Primality result for a 128-bit value. |
| [`Math_Prime_Util.Factor.Factor`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#factor) | [`factor`](https://metacpan.org/pod/Math::Prime::Util#factor) | Prime factors of a 64-bit value, with repeats. |

## Summary

`Primes` returns a vector, `Is_Prime` returns a Boolean for `U128`, and `Factor` returns a record with a
count and a fixed array of factors.

## Runnable examples

Program: `examples/src/getting_started.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

procedure Getting_Started is
   use Ada.Text_IO;

   Small_Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
     Math_Prime_Util.Sieve.Primes (30);
   Factors      : constant Math_Prime_Util.Factor.Factor_List :=
     Math_Prime_Util.Factor.Factor (360);
begin
   Put_Line ("primes up to 30:" & Natural'Image (Natural (Small_Primes.Length)));
   Put_Line ("97 is prime: "
             & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (Math_Prime_Util.U128 (97))));
   for I in 1 .. Factors.Count loop
      Put_Line ("factor of 360:" & Math_Prime_Util.U64'Image (Factors.Value (I)));
   end loop;
end Getting_Started;
```

Expected output (`examples/expected/getting_started.txt`):

```text
primes up to 30: 10
97 is prime: TRUE
factor of 360: 2
factor of 360: 2
factor of 360: 2
factor of 360: 3
factor of 360: 3
factor of 360: 5
```

## Edge cases

- `Primes (30)` includes 30's primes only up to 30; the count of primes up to 30 is 10.
- `Factor (360)` lists each prime with its multiplicity.

## Exceptions

The program raises no exception. Preconditions are checked in the development build (`-gnata`), which
raises `Constraint_Error` on a contract violation; see [Errors and contracts](errors-and-contracts.md).

## Links

- [Primality](primality.md), [Factoring](factoring.md), [Vectors and sets](vectors-and-sets.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
