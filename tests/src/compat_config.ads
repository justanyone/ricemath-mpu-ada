with AUnit.Test_Suites;

package Compat_Config is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Build the fixture replay suite; no external oracle is called.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Config;
