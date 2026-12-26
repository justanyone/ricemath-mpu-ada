with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_functions.tsv for the sixteen operations
--  of Math_Prime_Util.Big.Functions, with edge and contract checks.
package Compat_Big_Functions is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Functions;
