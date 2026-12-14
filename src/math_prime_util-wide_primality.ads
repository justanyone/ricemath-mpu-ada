--  Internal translations of factor128.c primality helpers (MPU 0.75).
private package Math_Prime_Util.Wide_Primality with SPARK_Mode => On is
   use type U128;
   --  miller_rabin128 with native base-reduction conventions; no errors.
   function Strong_Test (N, Base : U128) return Boolean
     with Pre => Base >= 2,
          Post => (if N < 2 then not Strong_Test'Result);
   --  is_bpsw128: base two followed by the full extra-strong Lucas test.
   --  Raises Errors.Lucas_Parameter_Exceeded if parameter search exhausts.
   function Is_Bpsw (N : U128) return Boolean
     with Pre => N > U128 (U64'Last);
end Math_Prime_Util.Wide_Primality;
