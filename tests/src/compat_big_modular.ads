with AUnit.Test_Suites;
--  Replay of the foundational rows of tests/fixtures/bigint_modular.tsv and
--  bigint_modhelpers.tsv through Math_Prime_Util.Big.Modular, and of the
--  wide rows of tests/fixtures/modular.tsv through its owning packages,
--  with edge and contract checks. Later tasks extend this unit.
package Compat_Big_Modular is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and contract edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Modular;
