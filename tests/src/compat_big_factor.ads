with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_factor.tsv and the Cheb, Fermat and
--  Lehman rows of bigint_moretests.tsv for Math_Prime_Util.Big.Factor,
--  with seeded products of two 12-digit primes and 25-digit-prime cases.
package Compat_Big_Factor is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, seeded products, large prime
   --  factors and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Factor;
