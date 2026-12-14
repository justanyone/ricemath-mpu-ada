with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_family_nth.tsv for the four operations
--  of Math_Prime_Util.Big.Family_Nth, with boundary and contract checks.
package Compat_Big_Family_Nth is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and boundary checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Family_Nth;
