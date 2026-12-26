with AUnit.Test_Suites;

--  Scale checks of the Math_Prime_Util.Vec list and set operations:
--  inputs of a million integers, and Is_Sumfree_Set of 2000 values.
--  Each result is proved inside the test by its known length and order,
--  and a seeded comparison with direct quadratic computations keeps
--  every small result the same.
package Compat_Vec_Scale is
   use type AUnit.Test_Suites.Access_Test_Suite;

   --  Build the scale suite of the vector and set operations.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Vec_Scale;
