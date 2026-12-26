with AUnit.Test_Suites;

--  Native range audit and fixture accounting, extended by family.
package Compat_Ranges is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Replay native family rows and check expanded contract boundaries.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Ranges;
