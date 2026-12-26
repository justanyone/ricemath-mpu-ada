with AUnit.Test_Suites;
package Prop_Count_Lmo is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build the suite that checks Count.Prime_Count in a task with a small
   --  stack.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Prop_Count_Lmo;
