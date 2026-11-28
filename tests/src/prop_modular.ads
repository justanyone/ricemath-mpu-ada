with AUnit.Test_Suites;

--  Seeded modular identities over valid native domains.
package Prop_Modular is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build the laws; seed and case index accompany every failed assertion.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Modular;
