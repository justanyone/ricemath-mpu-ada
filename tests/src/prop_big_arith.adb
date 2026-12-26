with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Int;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Arith. Each law compares two
--  independent computations; the operands of every law but the native one
--  are drawn above 2**64 (Prop_Support.Big_Above).
package body Prop_Big_Arith is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   package A renames Math_Prime_Util.Big.Arith;
   Suite_Name : constant String := "Prop_Big_Arith";
   type Law_Kind is
     (Powmod_Mulmod, Powmod_Exponents, Inverse, Bezout, Roots, Logarithms,
      Native_Form);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format (Suite_Name & " seed" & Default_Seed'Image & " : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));

   --  Base**K modulo |N| as K successive Mulmod products, independent of
   --  the square-and-multiply ladder of Powmod.
   function Repeated_Mulmod
     (Base : BI.Big_Integer; K : Natural; N : BI.Big_Integer)
      return BI.Big_Integer;
   function Repeated_Mulmod
     (Base : BI.Big_Integer; K : Natural; N : BI.Big_Integer)
      return BI.Big_Integer
   is
      R : BI.Big_Integer := 1 mod abs N;
      Done : Natural := 0;
   begin
      while Done < K loop
         R := A.Mulmod (R, Base, N).Value;
         Done := Done + 1;
      end loop;
      return R;
   end Repeated_Mulmod;

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      N, X, Y, Z, C : BI.Big_Integer;
      R : Optional_Big;
      K : Natural;
      Words : Positive;
      Good : Boolean;
   begin
      for I in 1 .. Case_Count loop
         Words := 1 + Natural (Below (Seed, 2));
         N := Big_Above (Seed, Words);
         Words := 1 + Natural (Below (Seed, 2));
         X := Big_Above (Seed, Words);
         Y := Big_Above (Seed);
         case Law is
            when Powmod_Mulmod =>
               K := Natural (Below (Seed, 40));
               R := A.Powmod (X, BI.To_Big_Integer (K), N);
               Good := R.Defined and then
                 R.Value = Repeated_Mulmod (X, K, N);
            when Powmod_Exponents =>
               --  X**(Y+Z) = X**Y * X**Z, and a negative exponent inverts.
               Z := Big_Above (Seed);
               R := A.Powmod (X, Y + Z, N);
               Good := R.Defined and then R.Value =
                 A.Mulmod (A.Powmod (X, Y, N).Value,
                           A.Powmod (X, Z, N).Value, N).Value;
               R := A.Powmod (X, -Y, N);
               Good := Good and then
                 R.Defined = (A.Gcd (X, N) = 1) and then
                 (if R.Defined then
                    A.Mulmod (R.Value, A.Powmod (X, Y, N).Value, N).Value
                      = 1 mod N);
            when Inverse =>
               --  Every fourth case shares the factor Y with the modulus.
               if I mod 4 = 0 then
                  X := X * Y;
                  N := N * Y;
               end if;
               R := A.Invmod (X, N);
               Good := R.Defined = (A.Gcd (X, N) = 1) and then
                 (if R.Defined then
                    A.Mulmod (X, R.Value, N).Value = 1 mod N
                    and then A.Divmod (1, X, N).Value = R.Value);
            when Bezout =>
               --  Signed operands with a common factor Y.
               if I mod 2 = 0 then
                  X := -X;
               end if;
               X := X * Y;
               Z := N * Y;
               declare
                  E : constant A.Bezout_Result := A.Gcdext (X, Z);
               begin
                  Good := X * E.X + Z * E.Y = E.D and then
                    E.D = A.Gcd (X, Z) and then E.D mod Y = 0 and then
                    X mod E.D = 0 and then Z mod E.D = 0 and then
                    A.Gcd (X / E.D, Z / E.D) = 1 and then
                    A.Lcm (X, Z) * E.D = abs (X * Z);
               end;
            when Roots =>
               K := 2 + Natural (Below (Seed, 4));
               C := X ** K;
               Good := A.Sqrtint (X * X) = X and then
                 A.Sqrtint (X * X - 1) = X - 1 and then
                 A.Is_Square (X * X) and then not A.Is_Square (X * X + 1)
                 and then A.Rootint (C, BI.To_Big_Integer (K)) = X
                 and then A.Rootint (C - 1, BI.To_Big_Integer (K)) = X - 1
                 and then A.Is_Power (C, BI.To_Big_Integer (K))
                 and then A.Powint (X, BI.To_Big_Integer (K)).Value = C;
            when Logarithms =>
               --  B**E is above 2**64 for every drawn E.
               C := BI.To_Big_Integer (2 + Integer (Below (Seed, 99)));
               K := 64 + Natural (Below (Seed, 64));
               Z := C ** K;
               Good := A.Logint (Z, C) = K and then
                 A.Logint (Z - 1, C) = K - 1 and then
                 A.Logint (Z * C - 1, C) = K and then
                 A.Valuation (Z * (C * Y + 1), C).Value =
                   BI.To_Big_Integer (K);
            when Native_Form =>
               declare
                  P : constant U64 := Next_U64 (Seed);
                  Q : constant U64 := Next_U64 (Seed);
                  M : constant U64 := In_Range (Seed, 2, U64'Last);
                  E : constant U64 := Next_U64 (Seed);
                  Inv : constant Int.Optional_U64 := Int.Invmod (P, M);
               begin
                  R := A.Invmod (To_Big (P), To_Big (M));
                  Good := A.Powmod (To_Big (P), To_Big (E), To_Big (M)).Value
                      = To_Big (Int.Powmod (P, E, M).Value)
                    and then A.Mulmod (To_Big (P), To_Big (Q),
                                       To_Big (M)).Value
                      = To_Big (Int.Mulmod (P, Q, M).Value)
                    and then A.Addmod (To_Big (P), To_Big (Q),
                                       To_Big (M)).Value
                      = To_Big (Int.Addmod (P, Q, M).Value)
                    and then A.Gcd (To_Big (P), To_Big (Q))
                      = To_Big (Int.Gcd (P, Q))
                    and then A.Sqrtint (To_Big (P))
                      = To_Big (Int.Sqrtint (P))
                    and then R.Defined = Inv.Defined
                    and then (if R.Defined then
                                R.Value = To_Big (Inv.Value));
               end;
         end case;
         Check (Good, Suite_Name, Default_Seed, I, Law'Image);
      end loop;
      Report_Time (Suite_Name, Law'Image, Start);
   end Run_Test;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      for Law in Law_Kind loop
         Result.Add_Test
           (Property_Case_Access'(new Property_Case'(Test_Case with Law)));
      end loop;
      return Result;
   end Suite;
end Prop_Big_Arith;
