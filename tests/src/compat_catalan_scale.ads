with AUnit.Test_Suites;

--  Scale checks of Primality.Is_Catalan_Pseudoprime: the square of a prime
--  near 10**5 and a semiprime near 2**64. Expected values come from the
--  fixture rows that tools/gen_fixtures.pl wrote into primality.tsv.
package Compat_Catalan_Scale is
   use type AUnit.Test_Suites.Access_Test_Suite;

   --  Build the scale suite of Is_Catalan_Pseudoprime.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Catalan_Scale;
