# Iterators

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

A prime cursor walks the primes in order without building a list. The program is
`examples/src/iterators.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Iter.Prime_Iterator`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-iter.html#prime_iterator) | [`prime_iterator`](https://metacpan.org/pod/Math::Prime::Util#prime_iterator) | Cursor positioned at the first prime at or after Start. |
| [`Math_Prime_Util.Iter.Value`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-iter.html#value) | [`prime_iterator`](https://metacpan.org/pod/Math::Prime::Util#prime_iterator) | Current prime under the cursor, optional. |
| [`Math_Prime_Util.Iter.Next`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-iter.html#next) | [`prime_iterator`](https://metacpan.org/pod/Math::Prime::Util#prime_iterator) | Moves the cursor to the next prime. |

## Summary

`Prime_Iterator (2)` starts at 2. Each `Next` moves to the following prime, and `Value` reads the current
one. The cursor holds no list, so memory use does not grow with the range.

## Runnable examples

Program: `examples/src/iterators.adb`

```ada
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Iter;

procedure Iterators is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Cursor : Iter.Prime_Cursor := Iter.Prime_Iterator (2);
   Current : Int.Optional_U64;
begin
   for Step in 1 .. 5 loop
      Current := Iter.Value (Cursor);
      Put_Line ("prime #" & Natural'Image (Step) & ":" & U64'Image (Current.Value));
      Iter.Next (Cursor);
   end loop;
   Put_Line ("sixth prime:" & U64'Image (Iter.Value (Cursor).Value));
end Iterators;
```

Expected output (`examples/expected/iterators.txt`):

```text
prime # 1: 2
prime # 2: 3
prime # 3: 5
prime # 4: 7
prime # 5: 11
sixth prime: 13
```

## Edge cases

- Starting at 2 returns 2 first; starting at 3 skips 2.
- Reading `Value` of a cursor past the last representable prime gives an undefined result.

## Exceptions

Reading `Value` of an undefined result is a contract violation (`Constraint_Error` in the development
build). Check `Defined` first in long loops.

## Links

- [Sieve and counts](sieve-and-counts.md) · [Vectors and sets](vectors-and-sets.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
