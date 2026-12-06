# Combinatorics

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Factorials, binomial coefficients, Catalan numbers, and partitions, each returned as an optional
64-bit value. The program is `examples/src/combinatorics.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Combinat.Factorial`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-combinat.html#factorial) | [`factorial`](https://metacpan.org/pod/Math::Prime::Util#factorial) | N!, optional. |
| [`Math_Prime_Util.Combinat.Binomial`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-combinat.html#binomial) | [`binomial`](https://metacpan.org/pod/Math::Prime::Util#binomial) | N choose K, optional. |
| [`Math_Prime_Util.Combinat.Catalan_Number`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-combinat.html#catalan_number) | [`catalan_number`](https://metacpan.org/pod/Math::Prime::Util#catalan_number) | The Nth Catalan number, optional. |
| [`Math_Prime_Util.Combinat.Partitions`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-combinat.html#partitions) | [`partitions`](https://metacpan.org/pod/Math::Prime::Util#partitions) | Number of integer partitions of N, optional. |

## Summary

Each function returns `Int.Optional_U64`. When the true value does not fit in 64 bits, the result is
undefined (`Defined = False`).

## Runnable examples

Program: `examples/src/combinatorics.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Int;

procedure Combinatorics is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Fact_30 : constant Int.Optional_U64 := Combinat.Factorial (30);
begin
   Put_Line ("factorial(5):" & U64'Image (Combinat.Factorial (5).Value));
   Put_Line ("binomial(10, 3):" & U64'Image (Combinat.Binomial (10, 3).Value));
   Put_Line ("catalan(5):" & U64'Image (Combinat.Catalan_Number (5).Value));
   Put_Line ("partitions(5):" & U64'Image (Combinat.Partitions (5).Value));
   Put_Line ("factorial(30) defined: " & Boolean'Image (Fact_30.Defined));
end Combinatorics;
```

Expected output (`examples/expected/combinatorics.txt`):

```text
factorial(5): 120
binomial(10, 3): 120
catalan(5): 42
partitions(5): 7
factorial(30) defined: FALSE
```

## Edge cases

- `Factorial (0)` and `Factorial (1)` are both 1.
- 30! is larger than 2^64, so the result is undefined. The program reads `Defined`, not `Value`.
- `Binomial (N, K)` with K greater than N is 0.

## Exceptions

An overflow is reported as an undefined result, not an exception. Reading `Value` of an undefined result
is a contract violation (`Constraint_Error` in the development build).

## Links

- [Errors and contracts](errors-and-contracts.md) · [Families](families.md) · [Vectors and sets](vectors-and-sets.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
