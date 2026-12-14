with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Int;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;
with Math_Prime_Util.Vec;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Primality. Each law compares two
--  independent computations; the inputs of every law but the native one
--  are above 2**64 (Prop_Support.Big_Above).
package body Prop_Big_Primality is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   use type Math_Prime_Util.Primality.Prime_Result;
   package A renames Math_Prime_Util.Big.Arith;
   package P renames Math_Prime_Util.Big.Primality;
   Suite_Name : constant String := "Prop_Big_Primality";
   --  A prime search above 2**64 costs more per case than a native call.
   Heavy_Cases : constant Positive := 40;
   type Law_Kind is (Next_Prev_Inverse, Composites, Prime_Tests, Native_Form);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format (Suite_Name & " seed" & Default_Seed'Image & " : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : constant Positive :=
        (if Law = Native_Form then Case_Count
         else Positive'Min (Case_Count, Heavy_Cases));
      N, X, Y, B : BI.Big_Integer;
      R : Optional_Big;
      Good : Boolean;
   begin
      for I in 1 .. Cases loop
         case Law is
            when Next_Prev_Inverse =>
               --  Next_Prime and Prev_Prime invert each other on primes,
               --  and neither skips a prime of the other.
               N := Big_Above (Seed);
               X := P.Next_Prime (N);
               R := P.Prev_Prime (X);
               Good := P.Is_Prime (X) /= 0 and then R.Defined
                 and then R.Value <= N
                 and then P.Next_Prime (R.Value) = X
                 and then P.Prev_Prime (X + 1).Value = X
                 and then P.Prev_Prime (P.Next_Prime (X)).Value = X
                 and then P.Next_Prime (X - 1) = X;
            when Composites =>
               --  A product of two primes above 2**32 is composite.
               X := P.Next_Prime (To_Big (In_Range (Seed, 2 ** 32, 2 ** 62)));
               Y := P.Next_Prime (Big_Above (Seed));
               N := X * Y;
               Good := P.Is_Prime (N) = 0 and then P.Is_BPSW_Prime (N) = 0
                 and then P.Is_Prime (X * X) = 0
                 and then not P.Is_Safe_Prime (N);
            when Prime_Tests =>
               --  Every probable-prime test accepts a prime, and Fermat's
               --  little theorem holds for the drawn base.
               N := P.Next_Prime (Big_Above (Seed));
               B := 2 + Big_Below (Seed, N - 3);
               declare
                  Bases : constant Int_Vector :=
                    Math_Prime_Util.Vec.Int_Vectors.To_Vector (B, 1);
               begin
                  Good := A.Powmod (B, N - 1, N).Value = 1
                    and then P.Is_Pseudoprime (N, Bases)
                    and then P.Is_Strong_Pseudoprime (N, Bases)
                    and then P.Is_Euler_Pseudoprime (N, Bases)
                    and then P.Is_Lucas_Pseudoprime (N)
                    and then P.Is_Strong_Lucas_Pseudoprime (N)
                    and then P.Is_Extra_Strong_Lucas_Pseudoprime (N)
                    and then P.Is_BPSW_Prime (N) = P.Is_Prime (N)
                    and then P.Is_Prob_Prime (N) = P.Is_Prime (N);
               end;
            when Native_Form =>
               declare
                  V : constant U64 := Next_U64 (Seed);
                  Up : constant Int.Optional_U64 := Sieve.Next_Prime (V);
                  Down : constant Int.Optional_U64 := Sieve.Prev_Prime (V);
               begin
                  R := P.Prev_Prime (To_Big (V));
                  Good := P.Is_Prime (To_Big (V)) =
                      Math_Prime_Util.Primality.Is_Prime (V)
                    and then (if Up.Defined then
                                P.Next_Prime (To_Big (V)) =
                                  To_Big (Up.Value))
                    and then R.Defined = Down.Defined
                    and then (if R.Defined then
                                R.Value = To_Big (Down.Value));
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
end Prop_Big_Primality;
