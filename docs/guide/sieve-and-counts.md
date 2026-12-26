# Sieve and counts

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Build a list of primes with `Primes`, find the next prime with `Next_Prime`, and sum primes with
`Sum_Primes`. The program is `examples/src/sieve_and_counts.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Sieve.Primes`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-sieve.html#primes) | [`primes`](https://metacpan.org/pod/Math::Prime::Util#primes) | Vector of primes up to a bound. |
| [`Math_Prime_Util.Sieve.Next_Prime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-sieve.html#next_prime) | [`next_prime`](https://metacpan.org/pod/Math::Prime::Util#next_prime) | Strict successor prime, as an optional value. |
| [`Math_Prime_Util.Sieve.Sum_Primes`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-sieve.html#sum_primes) | [`sum_primes`](https://metacpan.org/pod/Math::Prime::Util#sum_primes) | Sum of primes in a range, as an optional value. |

## Summary

`Primes` and `Next_Prime` use the sieve. `Next_Prime` and `Sum_Primes` return `Int.Optional_U64`: test
`Defined` before reading `Value`.

## Runnable examples

Program: `examples/src/sieve_and_counts.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;

procedure Sieve_And_Counts is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Primes_To_10 : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (10);
   Next_After_10 : constant Int.Optional_U64 := Sieve.Next_Prime (10);
   Sum_To_100    : constant Int.Optional_U64 := Sieve.Sum_Primes (2, 100);
begin
   Put_Line ("count of primes up to 10:" & Natural'Image (Natural (Primes_To_10.Length)));
   for I in Primes_To_10.First_Index .. Primes_To_10.Last_Index loop
      Put_Line ("prime:" & U64'Image (Primes_To_10.Element (I)));
   end loop;
   if Next_After_10.Defined then
      Put_Line ("next prime after 10:" & U64'Image (Next_After_10.Value));
   end if;
   if Sum_To_100.Defined then
      Put_Line ("sum of primes up to 100:" & U64'Image (Sum_To_100.Value));
   end if;
end Sieve_And_Counts;
```

Expected output (`examples/expected/sieve_and_counts.txt`):

```text
count of primes up to 10: 4
prime: 2
prime: 3
prime: 5
prime: 7
next prime after 10: 11
sum of primes up to 100: 1060
```

## Edge cases

- `Primes (High)` with `High` below 2 returns an empty vector.
- `Next_Prime` is a strict successor: `Next_Prime (10)` is 11, not 10.

## Exceptions

`Primes` may propagate `Storage_Error` for very large ranges (see the `Sieve` spec comment).

## Links

- [Primality](primality.md) · [Vectors and sets](vectors-and-sets.md) · [Iterators](iterators.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
