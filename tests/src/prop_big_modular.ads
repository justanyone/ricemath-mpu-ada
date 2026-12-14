with AUnit.Test_Suites;

--  Seeded property laws of Math_Prime_Util.Big.Modular; the seed is in every
--  test name and in every failed assertion.
package Prop_Big_Modular is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  One test case per law.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Big_Modular;
