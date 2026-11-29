with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_counts.tsv for the eight operations of
--  Math_Prime_Util.Big.Counts, with boundary and contract checks.
package Compat_Big_Counts is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and boundary checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Counts;
