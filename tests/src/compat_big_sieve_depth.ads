with AUnit.Test_Suites;
--  Checks of Math_Prime_Util.Big.Families.Sieve_Range at sieving depths
--  above 2**24. Each result is proved inside the test by an independent
--  computation of the defining property with Big_Integer arithmetic.
package Compat_Big_Sieve_Depth is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Depth 2**25, depth 16_000_000, the largest 64-bit depth, with timing.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Sieve_Depth;
