with AUnit.Test_Suites;

package Compat_Modular_Speed is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Run times of the native Modular roots, binomialmod and znlog on the
   --  inputs of tests/fixtures/modular_speed.tsv, with proofs of each value.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Modular_Speed;
