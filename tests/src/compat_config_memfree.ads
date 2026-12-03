with AUnit.Test_Suites;
package Compat_Config_Memfree is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Configuration replay with assertions ignored, secure mode and the
   --  memory guard. No external oracle is called.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Config_Memfree;
