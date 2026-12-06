# Big integers

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Values beyond 128 bits use `Math_Prime_Util.Big`. Create them from text with `Value`, print them with
`Image`, and test them with `Math_Prime_Util.Big.Primality.Is_Prime`. The program is
`examples/src/bigint.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Big.Value`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-big.html#value) | [`Math::BigInt`](https://metacpan.org/pod/Math::Prime::Util#Big-integers) | Parse a decimal string into a big integer. |
| [`Math_Prime_Util.Big.Image`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-big.html#image) | [`Math::BigInt`](https://metacpan.org/pod/Math::Prime::Util#Big-integers) | Decimal text of a big integer. |
| [`Math_Prime_Util.Big.Primality.Is_Prime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-big-primality.html#is_prime) | [`is_prime`](https://metacpan.org/pod/Math::Prime::Util#is_prime) | Primality result for a big integer (2 prime, 0 composite). |

## Summary

`Big.Value` accepts decimal text. `Big.Primality.Is_Prime` returns 0 for composite,
2 for prime below 2^64, and 1 for a probable prime above that boundary. The program
checks for a nonzero result for 2^89 - 1; that test does not produce a proof.

## Runnable examples

Program: `examples/src/bigint.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Primality;

procedure Bigint is
   use Ada.Text_IO;
   use type Math_Prime_Util.Big.Primality.Prime_Result;

   Mersenne_89 : constant Math_Prime_Util.Big.BI.Big_Integer :=
     Math_Prime_Util.Big.Value ("618970019642690137449562111");
   Ten_Pow_20  : constant Math_Prime_Util.Big.BI.Big_Integer :=
     Math_Prime_Util.Big.Value ("100000000000000000000");
begin
   Put_Line ("value: " & Math_Prime_Util.Big.Image (Mersenne_89));
   Put_Line ("2^89-1 is probable prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime (Mersenne_89) /= 0));
   Put_Line ("10^20 is prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime (Ten_Pow_20) = 2));
   Put_Line ("10^20 + 1 is prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime
                 (Math_Prime_Util.Big.Value ("100000000000000000001")) = 2));
end Bigint;
```

Expected output (`examples/expected/bigint.txt`):

```text
value: 618970019642690137449562111
2^89-1 is probable prime: TRUE
10^20 is prime: FALSE
10^20 + 1 is prime: FALSE
```

## Edge cases

- 2^89 - 1 has 27 decimal digits and is a Mersenne prime.
- 10^20 + 1 is divisible by 10^4 + 1 = 10001, so it is composite.
- Do not use `**` on a negative `Big_Integer` base; use `Math_Prime_Util.Big.Arith.Big_Power` (AGENTS.md).

## Exceptions

`Value` raises `Constraint_Error` for text that is not a decimal integer (not shown in these programs).

## Links

- [Errors and contracts](errors-and-contracts.md) · [Proving](proving.md) · [Primality](primality.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
