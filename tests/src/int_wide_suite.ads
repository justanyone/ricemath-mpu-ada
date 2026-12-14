with AUnit.Test_Suites;

--  Deterministic boundary tests of Math_Prime_Util.Int.Wide, the
--  factor128.c arithmetic foundation (formerly tests/src/wide_runner.adb).
package Int_Wide_Suite is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  One test case with every boundary check.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Int_Wide_Suite;
