# Modular arithmetic

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Multiplicative order, division modulo n, and quadratic residues. The program is
`examples/src/modular.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Modular.Znorder`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-modular.html#znorder) | [`znorder`](https://metacpan.org/pod/Math::Prime::Util#znorder) | Multiplicative order of a unit modulo n, optional. |
| [`Math_Prime_Util.Modular.Divmod`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-modular.html#divmod) | [`divmod`](https://metacpan.org/pod/Math::Prime::Util#divmod) | Division modulo n, optional (undefined when no inverse exists). |
| [`Math_Prime_Util.Modular.Sqrtmod`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-modular.html#sqrtmod) | [`sqrtmod`](https://metacpan.org/pod/Math::Prime::Util#sqrtmod) | A square root modulo n, optional. |
| [`Math_Prime_Util.Modular.Is_Qr`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-modular.html#is_qr) | [`is_qr`](https://metacpan.org/pod/Math::Prime::Util#is_qr) | True when a is a square modulo n. |

## Summary

`Znorder`, `Divmod`, and `Sqrtmod` return `Int.Optional_U64`. An undefined result means that no answer
exists, not an error.

## Runnable examples

Program: `examples/src/modular.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;

procedure Modular is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Order_Of_2  : constant Int.Optional_U64 := Math_Prime_Util.Modular.Znorder (2, 7);
   Order_Of_3  : constant Int.Optional_U64 := Math_Prime_Util.Modular.Znorder (3, 7);
   Quotient    : constant Int.Optional_U64 := Math_Prime_Util.Modular.Divmod (6, 2, 7);
   No_Quotient : constant Int.Optional_U64 := Math_Prime_Util.Modular.Divmod (1, 2, 4);
begin
   if Order_Of_2.Defined then
      Put_Line ("znorder(2, 7):" & U64'Image (Order_Of_2.Value));
   end if;
   if Order_Of_3.Defined then
      Put_Line ("znorder(3, 7):" & U64'Image (Order_Of_3.Value));
   end if;
   if Quotient.Defined then
      Put_Line ("6/2 mod 7:" & U64'Image (Quotient.Value));
   end if;
   Put_Line ("1/2 mod 4 defined: " & Boolean'Image (No_Quotient.Defined));
   Put_Line ("2 is a quadratic residue mod 7: "
             & Boolean'Image (Math_Prime_Util.Modular.Is_Qr (2, 7)));
end Modular;
```

Expected output (`examples/expected/modular.txt`):

```text
znorder(2, 7): 3
znorder(3, 7): 6
6/2 mod 7: 3
1/2 mod 4 defined: FALSE
2 is a quadratic residue mod 7: TRUE
```

## Edge cases

- 2 has order 3 modulo 7 (2^3 = 8 = 1 mod 7); 3 is a primitive root modulo 7, so its order is 6.
- `Divmod (1, 2, 4)` is undefined because 2 has no inverse modulo 4.

## Exceptions

An undefined `Optional_U64` is a normal result. Checking `Defined` before reading `Value` avoids the
precondition failure on an undefined value.

## Links

- [Arithmetic functions](arithmetic-functions.md) · [Errors and contracts](errors-and-contracts.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
