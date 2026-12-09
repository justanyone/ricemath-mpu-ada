# Migrating from Perl

This page is for programs that call Perl's [Math::Prime::Util](https://metacpan.org/pod/Math::Prime::Util)
(MPU) and want the same answers from Ada. The guide index, [guide/index.md](guide/index.md), has the
runnable examples for each area.

## Naming rules

- **Same name, Ada spelling.** Each MPU function name becomes an Ada_Case name: each part separated by an
  underscore starts with a capital letter. `is_prime` becomes `Is_Prime` and `prime_count` becomes
  `Prime_Count`.
- **Packages group the functions.** The subprogram lives in the package for its area under
  `Math_Prime_Util.`, for example `Math_Prime_Util.Primality.Is_Prime` or
  `Math_Prime_Util.Count.Prime_Count`. The API overview in [../README.md](../README.md) lists the packages.
- **Big and native tiers.** A native call takes `U64` or `U128`. The same name in the `Big` packages takes
  an unbounded integer, for example `Math_Prime_Util.Big.Counts`.
- **Numbers.** Write Perl's `1_000_000` the same way in Ada; the underscore is allowed.

## undef and croak

| Perl | Ada |
| --- | --- |
| A function returns `undef` for an overflow or an undefined answer | The result is an `Optional` type with no value. Reading its `Value` on an undefined result raises `Constraint_Error`. See [guide/errors-and-contracts.md](guide/errors-and-contracts.md). |
| A documented `croak` | The exception in `Math_Prime_Util.Errors` for that case. Only the documented `croak` cases raise it. |
| A conversion that does not fit | A violated contract, checked at run time in the development profile. |

## Side by side

The same two answers, first in Perl and then in Ada (the Ada program prints `97 is prime: TRUE` and
`primes up to a million: 78498`):

```perl
use strict;
use warnings;
use Math::Prime::Util qw(is_prime prime_count);

my $p = is_prime(97) ? "TRUE" : "FALSE";
print "97 is prime: $p\n";
my $n = prime_count(1_000_000);
print "primes up to a million: $n\n";

exit 0;
```

```ada
with Ada.Text_IO;
with Math_Prime_Util.Count;
with Math_Prime_Util.Primality;

procedure Run is
   use Ada.Text_IO;
begin
   Put_Line ("97 is prime: " & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (97)));
   Put_Line ("primes up to a million:" & Math_Prime_Util.U64'Image (Math_Prime_Util.Count.Prime_Count (1_000_000)));
end Run;
```

The Ada program needs the Ada 2022 switch in its `alire.toml`; see the installation section of the
[README](../README.md).
