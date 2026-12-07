with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_random.tsv and bigint_random_proven.tsv
--  for the eighteen functions of Math_Prime_Util.Big.Random, with property
--  checks of the generators.
package Compat_Big_Random is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Seeded fixture replay with row accounting, and property checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Random;
