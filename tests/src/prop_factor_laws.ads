with AUnit.Test_Suites;
package Prop_Factor_Laws is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build the laws; seed and case index accompany every failed assertion.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Factor_Laws;
