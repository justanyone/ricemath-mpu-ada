with AUnit.Test_Suites;
package Compat_Wide is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Shared wide-tier fixture replay and boundary checks; no output files.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Wide;
