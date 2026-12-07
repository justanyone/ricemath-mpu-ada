with AUnit.Test_Suites;
--  Checks of Test_Timing: a sleep adds no processor time, and the work of
--  a second task counts in the processor time of the process.
package Test_Timing_Tests is
   use type AUnit.Test_Suites.Access_Test_Suite;
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Test_Timing_Tests;
