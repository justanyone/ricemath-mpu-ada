with AUnit.Test_Suites;
--  Replay of the almost prime rows of tests/fixtures/bigint_family_bounds.tsv
--  for the six operations of Math_Prime_Util.Big.Family_Bounds, with
--  boundary, ordering and contract checks.
package Compat_Big_Family_Bounds is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and boundary checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Family_Bounds;
