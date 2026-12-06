# Random

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

A seeded generator gives repeatable values; `Urandomr` draws a value in a closed range. The program is
`examples/src/random_demo.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Random.Srand`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-random.html#srand) | [`srand`](https://metacpan.org/pod/Math::Prime::Util#srand) | Seeds a generator with a 64-bit value. |
| [`Math_Prime_Util.Random.Urandomr`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-random.html#urandomr) | [`urandomr`](https://metacpan.org/pod/Math::Prime::Util#urandomr) | Uniform value in a closed range. |

## Summary

Seed a `Generator` before drawing values. The program checks that each roll falls between 1 and 6, so its
output does not depend on the particular values drawn.

## Runnable examples

Program: `examples/src/random_demo.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Random;

procedure Random_Demo is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Gen   : Random.Generator;
   Value : U64;
begin
   Random.Srand (Gen, 42, Value);
   Random.Urandomr (Gen, 0, 0, Value);
   Put_Line ("singleton range:" & U64'Image (Value));
   for Roll in 1 .. 3 loop
      Random.Urandomr (Gen, 1, 6, Value);
      Put_Line ("die roll" & Natural'Image (Roll) & " is between 1 and 6: "
                & Boolean'Image (Value in 1 .. 6));
   end loop;
end Random_Demo;
```

Expected output (`examples/expected/random_demo.txt`):

```text
singleton range: 0
die roll 1 is between 1 and 6: TRUE
die roll 2 is between 1 and 6: TRUE
die roll 3 is between 1 and 6: TRUE
```

## Edge cases

- `Urandomr (G, Low, High)` with `Low = High` always returns that value.
- Reusing the same seed reproduces the same sequence.

## Exceptions

Using a generator that has not been seeded is a contract violation (`Is_Seeded` is False).

## Links

- [Vectors and sets](vectors-and-sets.md) · [Proving](proving.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
