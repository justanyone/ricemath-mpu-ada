with AUnit.Test_Suites;

--  Replay through the Big packages of the 560 rows of digits.tsv,
--  combinat.tsv, rational.tsv, real.tsv and sieve.tsv that the native
--  units skip because an argument or a result is outside 0 .. 2**64-1,
--  and the unit tests of Math_Prime_Util.Big.Arith.Powint.
package Compat_Big_Native_Wide is
   use type AUnit.Test_Suites.Access_Test_Suite;

   --  Fixture replay with row accounting, the two sieve_range rows, and the
   --  Powint rules against repeated multiplication.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Native_Wide;
