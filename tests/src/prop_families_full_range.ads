with AUnit.Test_Suites;

package Prop_Families_Full_Range is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build the suite of the full-range semiprime and Ramanujan checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Families_Full_Range;
