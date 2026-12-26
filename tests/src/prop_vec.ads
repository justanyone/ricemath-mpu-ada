with AUnit.Test_Suites;

package Prop_Vec is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build seeded vector laws, with support self-checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Vec;
