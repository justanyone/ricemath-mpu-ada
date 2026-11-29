with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_primality.tsv for the Lucas and
--  modular pseudoprime functions and the classification and navigation
--  functions of Math_Prime_Util.Big.Primality.
package Compat_Big_Primality is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Primality;
