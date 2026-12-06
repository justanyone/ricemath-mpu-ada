# Arithmetic functions

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Totient, Moebius, Mertens, and divisor sums. The program is `examples/src/arithmetic_functions.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Arith.Euler_Phi`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-arith.html#euler_phi) | [`euler_phi`](https://metacpan.org/pod/Math::Prime::Util#euler_phi) | Euler totient of a signed input. |
| [`Math_Prime_Util.Arith.Moebius`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-arith.html#moebius) | [`moebius`](https://metacpan.org/pod/Math::Prime::Util#moebius) | Moebius function: -1, 0, or 1. |
| [`Math_Prime_Util.Arith.Mertens`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-arith.html#mertens) | [`mertens`](https://metacpan.org/pod/Math::Prime::Util#mertens) | Running sum of the Moebius function. |
| [`Math_Prime_Util.Arith.Divisor_Sum`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-arith.html#divisor_sum) | [`divisor_sum`](https://metacpan.org/pod/Math::Prime::Util#divisor_sum) | Sum of divisors, as an optional value. |

## Summary

`Euler_Phi` and `Moebius` take `Signed_Input`, a signed 128-bit subtype limited to the 64-bit range.
`Divisor_Sum (N)` with the default `K = 1` is sigma(N).

## Runnable examples

Program: `examples/src/arithmetic_functions.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Arith;

procedure Arithmetic_Functions is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Sigma_12 : constant Arith.Optional_U64 := Arith.Divisor_Sum (12);
begin
   Put_Line ("euler_phi(10):" & U64'Image (Arith.Euler_Phi (10)));
   Put_Line ("moebius(6):" & Integer'Image (Arith.Moebius (6)));
   Put_Line ("moebius(12):" & Integer'Image (Arith.Moebius (12)));
   Put_Line ("mertens(10):" & Arith.I128'Image (Arith.Mertens (10)));
   if Sigma_12.Defined then
      Put_Line ("sigma(12):" & U64'Image (Sigma_12.Value));
   end if;
end Arithmetic_Functions;
```

Expected output (`examples/expected/arithmetic_functions.txt`):

```text
euler_phi(10): 4
moebius(6): 1
moebius(12): 0
mertens(10):-1
sigma(12): 28
```

## Edge cases

- Moebius is 0 when a square divides N: `moebius(12)` is 0 because 4 divides 12.
- Mertens is negative for N = 10 (the sum is -1).
- `Euler_Phi (1)` is 1.

## Exceptions

Inputs outside the `Signed_Input` range are rejected by the subtype constraint (`Constraint_Error`).

## Links

- [Factoring](factoring.md) · [Modular arithmetic](modular.md) · [Sieve and counts](sieve-and-counts.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
