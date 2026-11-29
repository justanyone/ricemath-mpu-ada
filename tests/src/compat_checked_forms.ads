with AUnit.Test_Suites;

package Compat_Checked_Forms is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Checked forms of the Random_Primes procedures (undefined for a size
   --  out of the native range, generator state unchanged) and of
   --  Modular.Is_Primitive_Root (undefined for N = 0).
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_Checked_Forms;
