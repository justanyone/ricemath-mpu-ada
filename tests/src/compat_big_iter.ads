with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_iter.tsv for the six iterators of
--  Math_Prime_Util.Big.Iter, with edge, Lastfor, error and big-span checks.
package Compat_Big_Iter is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and boundary checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Iter;
