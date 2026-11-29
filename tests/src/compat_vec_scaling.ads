with AUnit.Test_Suites;

package Compat_Vec_Scaling is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Large-input regressions with independently derived results.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Vec_Scaling;
