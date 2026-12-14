with AUnit.Test_Suites;
--  Checks of Part_Filter: for 240 names and 1, 2, 4 and 7 parts each name
--  is in exactly one part and no part is empty; the filters use the full
--  name of a test.
package Part_Filter_Tests is
   use type AUnit.Test_Suites.Access_Test_Suite;
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Part_Filter_Tests;
