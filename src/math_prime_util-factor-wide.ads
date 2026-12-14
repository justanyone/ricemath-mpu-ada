--  Wide factoring after factor128.c factorintp128 (MPU 0.75).
--  Inputs up to U64 use the native Factor.Factor; larger inputs use trial
--  division, Brent rho and the wide primality test from Math_Prime_Util.
package Math_Prime_Util.Factor.Wide is
   use type U128;
   --  An input below 2**128 has at most 127 prime factors with multiplicity.
   Max_Wide_Factors : constant := 127;
   type Wide_Factor_Values is array (1 .. Max_Wide_Factors) of U128;
   --  Value (1 .. Count) holds confirmed primes, ascending, with
   --  multiplicity. Cofactor is the product of the parts that were not
   --  split (composite) or 1. Complete is True exactly when Cofactor = 1.
   type Wide_Factor_Result is record
      Complete : Boolean := True;
      Count : Natural range 0 .. Max_Wide_Factors := 0;
      Value : Wide_Factor_Values := [others => 0];
      Cofactor : U128 := 1;
   end record;
   --  Default split budget: Brent rho steps for each polynomial constant.
   Default_Budget : constant := 2 ** 21;
   --  factor128.c: factorintp128. Prime factors of N, ascending, with
   --  multiplicity. Factor (0) is (0); Factor (1) is empty. Budget bounds
   --  the rho steps for each split; when no split is found the composite
   --  part is returned in Cofactor and Complete is False. Raises
   --  Errors.Lucas_Parameter_Exceeded only if the wide primality test does.
   function Factor
     (N : U128; Budget : Positive := Default_Budget)
      return Wide_Factor_Result
     with Post =>
       Factor'Result.Complete = (Factor'Result.Cofactor = 1)
       and then (if N = 0 then Factor'Result.Count = 1
                 elsif N = 1 then Factor'Result.Count = 0)
       and then (for all I in 2 .. Factor'Result.Count =>
                   Factor'Result.Value (I - 1) <= Factor'Result.Value (I));
end Math_Prime_Util.Factor.Wide;
