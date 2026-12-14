with AUnit.Test_Suites;
package Compat_None_Shapes is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Replays the nth_prime family, calkin_wilf_n, stern_brocot_n,
   --  integer_complexity, permtonum and urandomr rows of count.tsv,
   --  rational.tsv, combinat.tsv and random.tsv against the _Checked forms.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Pre => True, Post => Suite'Result /= null;
end Compat_None_Shapes;
