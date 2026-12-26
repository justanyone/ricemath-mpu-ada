# Proving

[Guide index](index.md) · [API reference](https://justanyone.github.io/ricemath-mpu-ada/)

Primality with a proof: `Is_Provable_Prime` returns a status, and `Is_Aks_Prime` runs the AKS test. The
program is `examples/src/proving.adb`.

## Subprograms

| Ada name | MPU name | Description |
| --- | --- | --- |
| [`Math_Prime_Util.Proving.Is_Provable_Prime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-proving.html#is_provable_prime) | [`is_provable_prime`](https://metacpan.org/pod/Math::Prime::Util#is_provable_prime) | Proof status: 2 proven prime, 0 composite. |
| [`Math_Prime_Util.Proving.Is_Aks_Prime`](https://justanyone.github.io/ricemath-mpu-ada/math_prime_util-proving.html#is_aks_prime) | [`is_aks_prime`](https://metacpan.org/pod/Math::Prime::Util#is_aks_prime) | Boolean result of the AKS test. |

## Summary

`Is_Provable_Prime` returns `Prime_Result`: 2 when primality is proven and 0 when N is composite. It is
slower than `Is_Prime`, so use it when a proof matters.

## Runnable examples

Program: `examples/src/proving.adb`

```ada
with Ada.Text_IO;
with Interfaces;
with Math_Prime_Util.Proving;

procedure Proving is
   use Ada.Text_IO;

begin
   Put_Line ("provable 97 code:"
             & Interfaces.Unsigned_8'Image (Math_Prime_Util.Proving.Is_Provable_Prime (97)));
   Put_Line ("provable 91 code:"
             & Interfaces.Unsigned_8'Image (Math_Prime_Util.Proving.Is_Provable_Prime (91)));
   Put_Line ("AKS 97: " & Boolean'Image (Math_Prime_Util.Proving.Is_Aks_Prime (97)));
   Put_Line ("AKS 1: " & Boolean'Image (Math_Prime_Util.Proving.Is_Aks_Prime (1)));
end Proving;
```

Expected output (`examples/expected/proving.txt`):

```text
provable 97 code: 2
provable 91 code: 0
AKS 97: TRUE
AKS 1: FALSE
```

## Edge cases

- Values below 2 are composite for the proof (`Is_Provable_Prime` is 0 for N < 2).
- 91 = 7 × 13 is composite, so no proof of primality exists.

## Exceptions

None for these inputs. The proof status, not an exception, reports a composite number.

## Links

- [Primality](primality.md) · [Random](random.md) · [Big integers](bigint.md)
- [API reference](https://justanyone.github.io/ricemath-mpu-ada/) · [Guide index](index.md)
