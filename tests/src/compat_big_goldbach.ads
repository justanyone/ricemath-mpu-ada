with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_goldbach.tsv for goldbach_pair_count and
--  goldbach_pairs of Math_Prime_Util.Big.Goldbach, with edge and contract
--  checks.
package Compat_Big_Goldbach is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Goldbach;
