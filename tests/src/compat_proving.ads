with AUnit.Test_Suites;
package Compat_Proving is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Replay native Small/BLS5 certificates and classify verification results.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Proving;
