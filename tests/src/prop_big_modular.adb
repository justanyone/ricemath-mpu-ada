with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Modular;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Math_Prime_Util.Sieve;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Modular. Each law compares two
--  independent computations; the moduli of every law but the native one
--  are above 2**64 (Prop_Support.Big_Above).
package body Prop_Big_Modular is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   package A renames Math_Prime_Util.Big.Arith;
   package M renames Math_Prime_Util.Big.Modular;
   package P renames Math_Prime_Util.Big.Primality;
   Suite_Name : constant String := "Prop_Big_Modular";
   --  The factoring and order laws cost more per case than the others.
   Heavy_Cases : constant Positive := 40;
   type Law_Kind is
     (Square_Roots, Chinese, Residue_Arithmetic, Orders, Native_Form);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format (Suite_Name & " seed" & Default_Seed'Image & " : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));

   --  A native prime in 2**32 .. 2**40, so that a product of two of them
   --  lies above 2**64 and still factors quickly.
   function Medium_Prime (Seed : in out U64) return BI.Big_Integer;
   function Medium_Prime (Seed : in out U64) return BI.Big_Integer is
     (To_Big (Sieve.Next_Prime (In_Range (Seed, 2 ** 32, 2 ** 40)).Value));

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : constant Positive :=
        (if Law in Square_Roots | Orders
         then Positive'Min (Case_Count, Heavy_Cases) else Case_Count);
      N, X, Y, Z : BI.Big_Integer;
      R : Optional_Big;
      Words : Positive;
      Good : Boolean;
   begin
      for I in 1 .. Cases loop
         case Law is
            when Square_Roots =>
               --  A prime, a squarefree product and a prime square.
               case I mod 3 is
                  when 0 => N := P.Next_Prime (Big_Above (Seed));
                  when 1 =>
                     Z := Medium_Prime (Seed);
                     N := Z * Medium_Prime (Seed);
                  when others => N := Medium_Prime (Seed) ** 2;
               end case;
               X := Big_Below (Seed, N);
               Y := X * X mod N;
               R := M.Sqrtmod (Y, N);
               Good := R.Defined and then R.Value * R.Value mod N = Y
                 and then M.Is_Qr (Y, N);
               declare
                  Roots : constant Int_Vector := M.Allsqrtmod (Y, N);
                  Has_X, Has_R : Boolean := False;
                  Ascending : Boolean := True;
               begin
                  for J in 1 .. Natural (Roots.Length) loop
                     Good := Good and then
                       Roots.Element (J) * Roots.Element (J) mod N = Y;
                     Has_X := Has_X or else Roots.Element (J) = X;
                     Has_R := Has_R or else
                       (R.Defined and then Roots.Element (J) = R.Value);
                     if J > 1 then
                        Ascending := Ascending and then
                          Roots.Element (J - 1) < Roots.Element (J);
                     end if;
                  end loop;
                  Good := Good and then Has_X and then Has_R
                    and then Ascending;
               end;
            when Chinese =>
               declare
                  Pairs : M.Congruence_List (1 .. 3);
                  C : M.Chinese_Result;
               begin
                  for J in Pairs'Range loop
                     Pairs (J).Modulus := P.Next_Prime (Big_Above (Seed));
                     Pairs (J).Residue := Big_Above (Seed);
                  end loop;
                  C := M.Chinese2 (Pairs);
                  Good := C.Defined and then
                    C.Modulus = A.Lcm (A.Lcm (Pairs (1).Modulus,
                                              Pairs (2).Modulus),
                                       Pairs (3).Modulus)
                    and then C.Remainder < C.Modulus;
                  for J in Pairs'Range loop
                     Good := Good and then C.Defined and then
                       C.Remainder mod Pairs (J).Modulus =
                         Pairs (J).Residue mod Pairs (J).Modulus;
                  end loop;
                  R := M.Chinese (Pairs);
                  Good := Good and then R.Defined and then C.Defined
                    and then R.Value = C.Remainder;
                  --  Two residues one apart modulo one modulus conflict.
                  Pairs (2) := (Pairs (1).Residue + 1, Pairs (1).Modulus);
                  Good := Good and then not M.Chinese2 (Pairs).Defined;
               end;
            when Residue_Arithmetic =>
               Words := 1 + Natural (Below (Seed, 2));
               N := Big_Above (Seed, Words);
               X := Big_Above (Seed);
               Y := Big_Above (Seed);
               Z := Big_Above (Seed);
               Good := M.Submod (X, Y, N).Value =
                   A.Addmod (X, M.Negmod (Y, N).Value, N).Value
                 and then M.Muladdmod (X, Y, Z, N).Value =
                   A.Addmod (A.Mulmod (X, Y, N).Value, Z, N).Value
                 and then M.Mulsubmod (X, Y, Z, N).Value =
                   M.Submod (A.Mulmod (X, Y, N).Value, Z, N).Value
                 and then A.Addmod (M.Negmod (X, N).Value, X, N).Value = 0;
            when Orders =>
               --  The order of X modulo a prime N divides N - 1 and no
               --  proper divisor N - 1 / q of the order works.
               N := P.Next_Prime (Big_Above (Seed));
               X := 2 + Big_Below (Seed, N - 3);
               R := M.Znorder (X, N);
               Good := R.Defined and then (N - 1) mod R.Value = 0
                 and then A.Powmod (X, R.Value, N).Value = 1;
               if R.Defined then
                  declare
                     Q : constant Int_Vector :=
                       Math_Prime_Util.Big.Factor.Factor (R.Value);
                  begin
                     for J in 1 .. Natural (Q.Length) loop
                        Good := Good and then
                          A.Powmod (X, R.Value / Q.Element (J), N).Value
                            /= 1;
                     end loop;
                  end;
               end if;
               Good := Good and then
                 M.Is_Primitive_Root (X, N) = (R.Defined and then
                                               R.Value = N - 1);
            when Native_Form =>
               declare
                  B : constant U64 := Next_U64 (Seed);
                  C : constant U64 := Next_U64 (Seed);
                  D : constant U64 := In_Range (Seed, 2, 2 ** 40);
                  O : constant Int.Optional_U64 :=
                    Math_Prime_Util.Modular.Znorder (Int.I128 (B), D);
               begin
                  R := M.Znorder (To_Big (B), To_Big (D));
                  Good := R.Defined = O.Defined
                    and then (if R.Defined then R.Value = To_Big (O.Value))
                    and then M.Submod (To_Big (B), To_Big (C),
                                       To_Big (D)).Value
                      = To_Big (Int.Submod (B, C, D).Value)
                    and then M.Muladdmod (To_Big (B), To_Big (C),
                                          To_Big (B), To_Big (D)).Value
                      = To_Big (Int.Muladdmod (B, C, B, D).Value);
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
end Prop_Big_Modular;
