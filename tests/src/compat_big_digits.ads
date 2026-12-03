with AUnit.Test_Suites;
--  Replay of tests/fixtures/bigint_digits.tsv (844 rows) and
--  tests/fixtures/bigint_oneint.tsv (133 rows). The eleven digit functions
--  run through Math_Prime_Util.Digit_Operations.Bigints, is_happy and the
--  seven one-integer functions through Math_Prime_Util.Big.Combinat, and
--  farey_rank through Math_Prime_Util.Big.Rational. Edge and contract
--  checks of the new Big.Combinat functions follow the replay.
package Compat_Big_Digits is
   use type AUnit.Test_Suites.Access_Test_Suite;
   --  Fixture replay with row accounting, timing and edge checks.
   function Suite return AUnit.Test_Suites.Access_Test_Suite
     with Post => Suite'Result /= null;
end Compat_Big_Digits;
