with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Count;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Counts. Each law compares two
--  independent computations: the native prime count of an nth prime, the
--  Next_Prime chain above 2**64, the order of the bounds and estimates for
--  arguments above 2**64, and the quadratic form of polygonal numbers.
package body Prop_Big_Counts is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   use type Math_Prime_Util.Big.Primality.Prime_Result;
   package A renames Math_Prime_Util.Big.Arith;
   package C renames Math_Prime_Util.Big.Counts;
   package P renames Math_Prime_Util.Big.Primality;
   Suite_Name : constant String := "Prop_Big_Counts";
   --  The chain and the bounds above 2**64 cost more per case.
   Heavy_Cases : constant Positive := 20;
   --  Largest index of the chain law past the native nth-prime limit.
   Chain_Steps : constant U64 := 100;
   type Law_Kind is
     (Count_Inverse, Chain_Above_U64, Bounds, Polygonal, Native_Form);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format (Suite_Name & " seed" & Default_Seed'Image & " : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));

   --  N is the r-th K-gonal number for an integer r >= 0 exactly when
   --  D = 8 (K - 2) N + (K - 4)**2 is a square and sqrt (D) + K - 4 is a
   --  multiple of 2 (K - 2); stated for N >= 1.
   function Quadratic_Polygonal (N, K : BI.Big_Integer) return Boolean;
   function Quadratic_Polygonal (N, K : BI.Big_Integer) return Boolean is
      D : constant BI.Big_Integer := 8 * (K - 2) * N + (K - 4) ** 2;
   begin
      return A.Is_Square (D) and then
        (A.Sqrtint (D) + K - 4) mod (2 * (K - 2)) = 0;
   end Quadratic_Polygonal;

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Limit : constant BI.Big_Integer := To_Big (Count.Nth_Prime_Limit);
      Cases : constant Positive :=
        (if Law in Chain_Above_U64 | Bounds
         then Positive'Min (Case_Count, Heavy_Cases) else Case_Count);
      N, X, Y, K : BI.Big_Integer;
      Good : Boolean;
   begin
      for I in 1 .. Cases loop
         case Law is
            when Count_Inverse =>
               --  Prime_Count (Nth_Prime (K)) = K, with the native count.
               declare
                  Index : constant U64 := In_Range (Seed, 1, 2_000_000);
               begin
                  X := C.Nth_Prime (To_Big (Index)).Value;
                  Good := Count.Prime_Count (To_U64 (X)) = Index
                    and then Count.Prime_Count (To_U64 (X) - 1) = Index - 1
                    and then P.Is_Prime (X) /= 0;
               end;
            when Chain_Above_U64 =>
               --  Past the native limit the nth prime is the Next_Prime
               --  chain from the first prime above 2**64.
               K := Limit + To_Big (In_Range (Seed, 1, Chain_Steps));
               X := C.Nth_Prime (K).Value;
               Y := C.Nth_Prime (K + 1).Value;
               Good := X > To_Big (U64'Last)
                 and then Y = P.Next_Prime (X)
                 and then P.Prev_Prime (Y).Value = X
                 and then C.Nth_Prime_Lower (K).Value <= X
                 and then X <= C.Nth_Prime_Upper (K).Value;
               if I = 1 then
                  Good := Good and then C.Nth_Prime (Limit + 1).Value =
                    P.Next_Prime (To_Big (U64'Last));
               end if;
            when Bounds =>
               --  Lower bound <= estimate <= upper bound above 2**64.
               X := Big_Above (Seed);
               K := Big_Above (Seed);
               Good := C.Prime_Count_Lower (X) <= C.Prime_Count_Approx (X)
                 and then C.Prime_Count_Approx (X) <= C.Prime_Count_Upper (X)
                 and then C.Nth_Prime_Lower (K).Value <=
                   C.Nth_Prime_Approx (K).Value
                 and then C.Nth_Prime_Approx (K).Value <=
                   C.Nth_Prime_Upper (K).Value;
            when Polygonal =>
               --  The r-th K-gonal number is polygonal, and a drawn N is
               --  polygonal exactly when the quadratic form says so.
               K := BI.To_Big_Integer (3 + Integer (Below (Seed, 28)));
               X := Big_Above (Seed);
               N := ((K - 2) * X * X - (K - 4) * X) / 2;
               Y := Big_Above (Seed);
               Good := C.Is_Polygonal (N, K)
                 and then Quadratic_Polygonal (N, K)
                 and then C.Is_Polygonal (Y, K) = Quadratic_Polygonal (Y, K)
                 and then C.Is_Polygonal (N + 1, K) =
                   Quadratic_Polygonal (N + 1, K);
            when Native_Form =>
               declare
                  V : constant U64 := Next_U64 (Seed);
                  Index : constant U64 :=
                    In_Range (Seed, 1, Count.Nth_Prime_Limit);
               begin
                  Good := C.Prime_Count_Lower (To_Big (V)) =
                      To_Big (Count.Prime_Count_Lower (V))
                    and then C.Prime_Count_Upper (To_Big (V)) =
                      To_Big (Count.Prime_Count_Upper (V))
                    and then C.Prime_Count_Approx (To_Big (V)) =
                      To_Big (Count.Prime_Count_Approx (V))
                    and then C.Nth_Prime_Lower (To_Big (Index)).Value =
                      To_Big (Count.Nth_Prime_Lower (Index))
                    and then C.Nth_Prime_Upper (To_Big (Index)).Value =
                      To_Big (Count.Nth_Prime_Upper (Index))
                    and then C.Nth_Prime_Approx (To_Big (Index)).Value =
                      To_Big (Count.Nth_Prime_Approx (Index));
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
end Prop_Big_Counts;
