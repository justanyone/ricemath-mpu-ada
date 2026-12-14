with AUnit.Test_Suites;

package Compat_Range_Helpers is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build fixture and boundary tests for the range and root helpers.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Range_Helpers;
