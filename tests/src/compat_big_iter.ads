with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_iter.tsv for the loops of
--  Math_Prime_Util.Big.Iter, with hand-made tests of the big prime loops.
package Compat_Big_Iter is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and the prime loop tests.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Iter;
