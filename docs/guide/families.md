# Families

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Prime powers (p^k with k at least 1) and perfect powers. The program is `examples/src/families.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Powers.Prime_Power_Count`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-powers.html#prime_power_count) | [`prime_power_count`](https://metacpan.org/pod/Math::Prime::Util#prime_power_count) | Count of prime powers up to N. |
| [`Math_Prime_Util.Powers.Is_Prime_Power`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-powers.html#is_prime_power) | [`is_prime_power`](https://metacpan.org/pod/Math::Prime::Util#is_prime_power) | Nonzero when N is a prime power. |
| [`Math_Prime_Util.Powers.Is_Perfect_Power`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-powers.html#is_perfect_power) | [`is_perfect_power`](https://metacpan.org/pod/Math::Prime::Util#is_perfect_power) | True when N = m^k for some m and k at least 2. |

## Summary

Prime powers include the primes themselves (p^1). `Is_Prime_Power` returns a `Natural`; comparing it with
0 gives the Boolean answer used in the program.

## Runnable examples

Program: `examples/src/families.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Powers;

procedure Families is
   use Ada.Text_IO;
   use Math_Prime_Util;

begin
   Put_Line ("prime powers up to 100:" & U64'Image (Powers.Prime_Power_Count (100)));
   Put_Line ("prime powers up to 10:" & U64'Image (Powers.Prime_Power_Count (10)));
   Put_Line ("8 is a prime power: " & Boolean'Image (Powers.Is_Prime_Power (8) /= 0));
   Put_Line ("6 is a prime power: " & Boolean'Image (Powers.Is_Prime_Power (6) /= 0));
   Put_Line ("27 is a perfect power: " & Boolean'Image (Powers.Is_Perfect_Power (27)));
end Families;
```

Expected output (`examples/expected/families.txt`):

```text
prime powers up to 100: 35
prime powers up to 10: 7
8 is a prime power: TRUE
6 is a prime power: FALSE
27 is a perfect power: TRUE
```

## Edge cases

- 1 is not a prime power; 4, 8, and 9 are prime powers below 10 along with the primes 2, 3, 5, 7.
- 27 = 3^3 is a perfect power but 6 is neither a prime power nor a perfect power.

## Exceptions

None for these inputs.

## Links

- [Primality](primality.md) · [Factoring](factoring.md) · [Sieve and counts](sieve-and-counts.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
