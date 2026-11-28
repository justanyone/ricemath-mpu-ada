with AUnit.Test_Suites;

--  Foundation helpers for the future unbounded arithmetic fixture replay.
package Compat_Big_Arith is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Strict decimal, native boundary, and shared fixture helper checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Arith;
