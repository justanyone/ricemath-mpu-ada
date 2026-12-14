with AUnit.Test_Suites;

--  Replay of tests/fixtures/bigint_rational.tsv (44 rows) for the eleven
--  rational operations of Math_Prime_Util.Big.Rational, the farey_rank rows
--  of tests/fixtures/bigint_oneint.tsv, and edge and contract checks.
package Compat_Big_Rational is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Rational;
