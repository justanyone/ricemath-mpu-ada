# Migrating from Perl

This page is for a programmer who knows Math::Prime::Util (MPU) in Perl and wants the same answers
in Ada. The Ada port is MPU 0.75 in Ada; the results and the names follow MPU, with the changes below.
The guide's programs are in [guide/index.md](guide/index.md).

## Naming rules

- A Perl routine `snake_case` becomes the Ada name in Ada_Case: `is_prime` is `Is_Prime`,
  `prime_count` is `Prime_Count`, `nth_prime` is `Nth_Prime`. Each word keeps its own capital letter.
- Every Ada name lives in an area package under `Math_Prime_Util`. Primality tests are in
  `Primality`, prime counts and `Nth_Prime` are in `Count`, factoring is in `Factor`, and the other
  areas are listed in the README. There is no single flat namespace as in Perl's import list.
- Ada calls are qualified or renamed: `package Count renames Math_Prime_Util.Count;` then
  `Count.Prime_Count (1_000_000)`.
- Native results are `U64` (and `U128` for the wide tier). Unbounded results are `Math_Prime_Util.Big`
  values with the `Big.` package for each area, for example `Big.Counts`.
- The comment in each Ada spec names the MPU or C routine it ports, so you can find the Perl source.

## undef and croak

- **undef** in Perl means "no defined result". The Ada function returns an optional value with a
  `Defined` component; a `Checked` variant returns it, for example `Integer_Complexity_Checked`. Test
  `Defined` before you read the value.
- **croak** in Perl stops with a message for a documented bad input. The Ada port raises the exception
  declared in `Math_Prime_Util.Errors` for the same documented case. Catch it where the Perl code used
  `eval`.
- Contracts (`Pre` and `Post`) are checked in development builds. A violated contract is a bug in the
  caller, not an expected result.

## Side by side

Perl:

```perl
use strict;
use warnings;
use Math::Prime::Util qw(is_prime prime_count nth_prime);

print "97 is prime: ", (is_prime(97) ? "TRUE" : "FALSE"), "\n";
print "primes up to a million: ", prime_count(1_000_000), "\n";
print "the 1000th prime: ", nth_prime(1_000), "\n";

# Perl numbers need no declarations; a missing result is undef.
print "done\n";
```

Ada:

```ada
with Ada.Text_IO;
with Math_Prime_Util.Count;
with Math_Prime_Util.Primality;
procedure Run is
begin
   Ada.Text_IO.Put_Line ("97 is prime: " & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (97)));
   Ada.Text_IO.Put_Line ("primes up to a million:" & Math_Prime_Util.U64'Image (Math_Prime_Util.Count.Prime_Count (1_000_000)));
   Ada.Text_IO.Put_Line ("the 1000th prime:" & Math_Prime_Util.U64'Image (Math_Prime_Util.Count.Nth_Prime (1_000)));
   Ada.Text_IO.Put_Line ("done");
end Run;
```

The first three lines print the same values in both languages. The Ada `Put_Line` writes the
`U64'Image` value with a leading space, as the guide's getting-started program shows.
