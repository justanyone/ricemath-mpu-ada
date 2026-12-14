# Vectors and sets

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

List results come back as Ada containers. The program is `examples/src/vectors_and_sets.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Sieve.Primes`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-sieve.html#primes) | [`primes`](https://metacpan.org/pod/Math::Prime::Util#primes) | Primes in a closed range, as a vector. |
| [`Math_Prime_Util.Factor.Divisors`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#divisors) | [`divisors`](https://metacpan.org/pod/Math::Prime::Util#divisors) | Divisors of N in ascending order, as a vector. |

## Summary

Both functions return a vector that you loop over with `for X of V loop`. Use `Length` for the count.

## Runnable examples

Program: `examples/src/vectors_and_sets.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Sieve;

procedure Vectors_And_Sets is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Divisors_12 : constant Factor.U64_Vectors.Vector := Factor.Divisors (12);
   Primes_10_20 : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (10, 20);
begin
   Put ("divisors of 12:");
   for I in Divisors_12.First_Index .. Divisors_12.Last_Index loop
      Put (U64'Image (Divisors_12.Element (I)));
   end loop;
   New_Line;
   Put ("primes from 10 to 20:");
   for I in Primes_10_20.First_Index .. Primes_10_20.Last_Index loop
      Put (U64'Image (Primes_10_20.Element (I)));
   end loop;
   New_Line;
   Put_Line ("number of primes from 10 to 20:"
             & Natural'Image (Natural (Primes_10_20.Length)));
end Vectors_And_Sets;
```

Expected output (`examples/expected/vectors_and_sets.txt`):

```text
divisors of 12: 1 2 3 4 6 12
primes from 10 to 20: 11 13 17 19
number of primes from 10 to 20: 4
```

## Edge cases

- `Primes (20, 10)` with reversed bounds returns an empty vector.
- The bounds of `Primes (Low, High)` are inclusive: 11 and 19 are both listed.
- `Divisors (1)` is the single element 1.

## Exceptions

`Storage_Error` can propagate when a large result does not fit in memory (see the `Sieve` spec).

## Links

- [Sieve and counts](sieve-and-counts.md) · [Factoring](factoring.md) · [Iterators](iterators.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
