with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_proving.tsv through
--  Math_Prime_Util.Big.Proving: the n-1 proofs and their certificates, the
--  verification of certificates of every kind of the fixture, and the AKS
--  rows, with row accounting, the measured time and a check against the
--  native tier for small numbers.
package Compat_Big_Proving is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, status checks and timing.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Proving;
