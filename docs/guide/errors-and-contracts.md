# Errors and contracts

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Some results are undefined rather than wrong, some conversions check their range, and contracts are checked
in the development build. The program is `examples/src/errors_and_contracts.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Combinat.Factorial`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-combinat.html#factorial) | [`factorial`](https://metacpan.org/pod/Math::Prime::Util#factorial) | Overflow gives an undefined result. |
| [`Math_Prime_Util.Big.Fits_U64`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-big.html#fits_u64) | [`Math::BigInt`](https://metacpan.org/pod/Math::Prime::Util#Big-integers) | True when a big integer fits in 64 bits. |
| [`Math_Prime_Util.Big.To_U64`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-big.html#to_u64) | [`Math::BigInt`](https://metacpan.org/pod/Math::Prime::Util#Big-integers) | Conversion that rejects values outside 64 bits. |

## Summary

An undefined `Optional_U64` is a normal answer for an overflow. A conversion that does not fit violates
its precondition and raises `Ada.Assertions.Assertion_Error` with assertions enabled. Contracts (`Pre` and `Post`) are checked in the development build (`-gnata`).

## Runnable examples

Program: `examples/src/errors_and_contracts.adb`

```ada
with Ada.Assertions;
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Big;
with Math_Prime_Util.Combinat;

procedure Errors_And_Contracts is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Too_Big : constant Big.BI.Big_Integer := Big.Value ("18446744073709551616");
   Value   : U64;
begin
   Put_Line ("factorial(20) defined: "
             & Boolean'Image (Combinat.Factorial (20).Defined));
   Put_Line ("factorial(21) defined: "
             & Boolean'Image (Combinat.Factorial (21).Defined));
   Put_Line ("2^64 fits U64: " & Boolean'Image (Big.Fits_U64 (Too_Big)));
   begin
      Value := Big.To_U64 (Too_Big);
      Put_Line ("unexpected value:" & U64'Image (Value));
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("to_u64(2^64) raised Assertion_Error");
   end;
end Errors_And_Contracts;
```

Expected output (`examples/expected/errors_and_contracts.txt`):

```text
factorial(20) defined: TRUE
factorial(21) defined: FALSE
2^64 fits U64: FALSE
to_u64(2^64) raised Assertion_Error
```

## Edge cases

- 20! = 2432902008176640000 fits in 64 bits; 21! does not.
- 2^64 is one more than `U64'Last`, the smallest value that does not fit.

## Exceptions

- `Ada.Assertions.Assertion_Error`: narrowing a value that fails `Fits_U64` violates the conversion precondition with assertions enabled.
- `Constraint_Error`: reading `Value` of an undefined discriminated result.
- `Math_Prime_Util.Errors` exceptions are raised only for documented MPU `croak` cases; the programs in this
  guide do not trigger them.
- The program catches `Ada.Assertions.Assertion_Error` only in the block around the conversion. No `when others` handler is used.

## Links

- [Big integers](bigint.md) · [Combinatorics](combinatorics.md) · [Modular arithmetic](modular.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
