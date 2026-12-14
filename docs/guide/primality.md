# Primality

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Use `Is_Prime` to ask whether one value is prime. The program is `examples/src/primality.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Primality.Is_Prime` (`U128`)](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-primality.html#is_prime) | [`is_prime`](https://metacpan.org/pod/Math::Prime::Util#is_prime) | Boolean primality of a 128-bit value. |
| [`Math_Prime_Util.Primality.Is_Prime` (`U64`)](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-primality.html#is_prime) | [`is_prime`](https://metacpan.org/pod/Math::Prime::Util#is_prime) | Three-valued result for a 64-bit value: 0 composite, 2 prime. |

## Summary

The `U128` overload returns a Boolean. The `U64` overload returns `Prime_Result`, a subtype of
`Unsigned_8` that holds 0 for composite and 2 for prime. The program prints the raw codes.

## Runnable examples

Program: `examples/src/primality.adb`

```ada
with Ada.Text_IO;
with Interfaces;
with Math_Prime_Util;
with Math_Prime_Util.Primality;

procedure Primality is
   use Ada.Text_IO;
   use Math_Prime_Util;
   use type U128;

   Mersenne_61 : constant U128 := 2 ** 61 - 1;
begin
   Put_Line ("is_prime(2): "
             & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (U128 (2))));
   Put_Line ("is_prime(1): "
             & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (U128 (1))));
   Put_Line ("is_prime(2^61-1): "
             & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (Mersenne_61)));
   Put_Line ("is_prime(2^61+1) code:"
             & Interfaces.Unsigned_8'Image
                 (Math_Prime_Util.Primality.Is_Prime (U64 (2 ** 61 + 1))));
   Put_Line ("is_prime(91) code:"
             & Interfaces.Unsigned_8'Image (Math_Prime_Util.Primality.Is_Prime (U64 (91))));
end Primality;
```

Expected output (`examples/expected/primality.txt`):

```text
is_prime(2): TRUE
is_prime(1): FALSE
is_prime(2^61-1): TRUE
is_prime(2^61+1) code: 0
is_prime(91) code: 0
```

## Edge cases

- 0 and 1 are not prime (`is_prime(1)` is FALSE).
- 2^61 - 1 is a Mersenne prime; 2^61 + 1 is divisible by 3 and is composite.
- 91 = 7 × 13 is composite.

## Exceptions

None for these inputs. Values are unsigned, so there is no negative input to reject.

## Links

- [Sieve and counts](sieve-and-counts.md) for lists of primes · [Proving](proving.md) for proofs
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
