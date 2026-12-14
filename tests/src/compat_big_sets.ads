with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_sets.tsv through Math_Prime_Util.Vec,
--  whose integer elements are unbounded, with edge and contract checks.
package Compat_Big_Sets is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Sets;
