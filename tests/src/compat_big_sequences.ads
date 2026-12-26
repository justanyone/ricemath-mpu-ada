with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_sequences.tsv for Math_Prime_Util.Big.
--  Sequences and the existing Math_Prime_Util.Vec big forms vecsum,
--  vecprod and vecprefixsum, with edge and contract checks.
package Compat_Big_Sequences is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Sequences;
