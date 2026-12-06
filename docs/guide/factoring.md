# Factoring

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

`Factor` returns the prime factors with repeats. The predicates `Prime_Omega`, `Prime_Bigomega`,
`Is_Square_Free`, and `Is_Semiprime` count or test those factors. The program is
`examples/src/factoring.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Factor.Factor`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#factor) | [`factor`](https://metacpan.org/pod/Math::Prime::Util#factor) | Prime factors with repeats. |
| [`Math_Prime_Util.Factor.Prime_Omega`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#prime_omega) | [`prime_omega`](https://metacpan.org/pod/Math::Prime::Util#prime_omega) | Number of distinct prime factors. |
| [`Math_Prime_Util.Factor.Prime_Bigomega`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#prime_bigomega) | [`prime_bigomega`](https://metacpan.org/pod/Math::Prime::Util#prime_bigomega) | Number of prime factors counted with multiplicity. |
| [`Math_Prime_Util.Factor.Is_Square_Free`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#is_square_free) | [`is_square_free`](https://metacpan.org/pod/Math::Prime::Util#is_square_free) | True when no prime appears twice. |
| [`Math_Prime_Util.Factor.Is_Semiprime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-factor.html#is_semiprime) | [`is_semiprime`](https://metacpan.org/pod/Math::Prime::Util#is_semiprime) | True for a product of two primes. |

## Summary

`Factor (N)` returns a `Factor_List` with `Count` and `Value (1 .. Count)`. Factor 1 gives an empty list.

## Runnable examples

Program: `examples/src/factoring.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;

procedure Factoring is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Factors_360 : constant Factor.Factor_List := Factor.Factor (360);
   Factors_1   : constant Factor.Factor_List := Factor.Factor (1);
begin
   Put ("360 =");
   for I in 1 .. Factors_360.Count loop
      Put (" " & U64'Image (Factors_360.Value (I)));
   end loop;
   New_Line;
   Put_Line ("factor count of 1:" & Natural'Image (Factors_1.Count));
   Put_Line ("Omega(360):" & Factor.Factor_Count'Image (Factor.Prime_Omega (360)));
   Put_Line ("Bigomega(360):" & Factor.Factor_Count'Image (Factor.Prime_Bigomega (360)));
   Put_Line ("360 is square-free: " & Boolean'Image (Factor.Is_Square_Free (360)));
   Put_Line ("15 is semiprime: " & Boolean'Image (Factor.Is_Semiprime (15)));
end Factoring;
```

Expected output (`examples/expected/factoring.txt`):

```text
360 = 2 2 2 3 3 5
factor count of 1: 0
Omega(360): 3
Bigomega(360): 6
360 is square-free: FALSE
15 is semiprime: TRUE
```

## Edge cases

- `Factor (1)` has `Count = 0`.
- 360 = 2^3 × 3^2 × 5 has 3 distinct primes and 6 prime factors with multiplicity.
- 360 is not square-free because 2 appears three times.

## Exceptions

`Factor` raises no exception for a 64-bit input in this example. Inputs beyond 64 bits use
[Big integers](bigint.md).

## Links

- [Primality](primality.md) · [Arithmetic functions](arithmetic-functions.md) · [Families](families.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
