with AUnit.Test_Suites;

package Compat_Farey_Full is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Farey_Rank and Farey_Nth at orders above the earlier bounds
   --  (rank 20_000_000, nth 1_000_000), up to 2**32 - 1.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Farey_Full;
