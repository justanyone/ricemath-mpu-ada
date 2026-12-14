with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Sequences;
with Math_Prime_Util.Count;
with Math_Prime_Util.Lucas;
with Math_Prime_Util.Primality;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Sequences. Each law compares two
--  independent computations: Lucas index identities with parameters above
--  2**64, Fibonacci and Lucas addition rules with terms above 2**64,
--  product recurrences, closed sums, and the native terms where they fit.
package body Prop_Big_Sequences is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   use type Math_Prime_Util.Lucas.I64;
   use type Math_Prime_Util.Primality.Prime_Result;
   package A renames Math_Prime_Util.Big.Arith;
   package S renames Math_Prime_Util.Big.Sequences;
   Suite_Name : constant String := "Prop_Big_Sequences";
   type Law_Kind is
     (Lucas_Doubling, Lucas_Shift, Fibonacci_Addition, Products, Sums,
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

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      P, Q, X, Y, K, M : BI.Big_Integer;
      Good : Boolean;
   begin
      for I in 1 .. Case_Count loop
         case Law is
            when Lucas_Doubling | Lucas_Shift =>
               P := Big_Above (Seed);
               Q := Big_Above (Seed);
               if I mod 2 = 0 then
                  Q := -Q;
               end if;
               if I mod 3 = 0 then
                  P := -P;
               end if;
               K := BI.To_Big_Integer (1 + Integer (Below (Seed, 20)));
               if Law = Lucas_Doubling then
                  --  U(2k) = U(k) V(k), V(2k) = V(k)**2 - 2 Q**k. Q**k
                  --  comes from Big.Arith.Powint: the Big_Integers "**" of
                  --  the compiler runtime drops the sign of a negative base
                  --  for the exponent one (s-genbig.adb, X ** 1 is X.D).
                  Good := S.Lucasu (P, Q, 2 * K) =
                      S.Lucasu (P, Q, K) * S.Lucasv (P, Q, K)
                    and then S.Lucasv (P, Q, 2 * K) =
                      S.Lucasv (P, Q, K) * S.Lucasv (P, Q, K) -
                      2 * A.Powint (Q, K).Value;
               else
                  --  V(k) = U(k+1) - Q U(k-1) = P U(k) - 2 Q U(k-1).
                  declare
                     Pair : constant S.Uv_Pair := S.Lucasuv (P, Q, K);
                  begin
                     Good := Pair.V = S.Lucasu (P, Q, K + 1) -
                         Q * S.Lucasu (P, Q, K - 1)
                       and then Pair.V = P * S.Lucasu (P, Q, K) -
                         2 * Q * S.Lucasu (P, Q, K - 1)
                       and then Pair.U = S.Lucasu (P, Q, K)
                       and then Pair.V = S.Lucasv (P, Q, K);
                  end;
               end if;
            when Fibonacci_Addition =>
               --  F(m+n) = F(m) F(n+1) + F(m-1) F(n), L(k) = F(k-1) +
               --  F(k+1), and both are the Lucas sequences of (1, -1).
               --  Every index is at least 94, so F is above 2**64.
               K := BI.To_Big_Integer (94 + Integer (Below (Seed, 1_900)));
               M := BI.To_Big_Integer (94 + Integer (Below (Seed, 1_900)));
               Good := S.Fibonacci (M + K) =
                   S.Fibonacci (M) * S.Fibonacci (K + 1) +
                   S.Fibonacci (M - 1) * S.Fibonacci (K)
                 and then S.Lucas_Number (K) =
                   S.Fibonacci (K - 1) + S.Fibonacci (K + 1)
                 and then S.Fibonacci (K) = S.Lucasu (1, -1, K)
                 and then S.Lucas_Number (K) = S.Lucasv (1, -1, K)
                 and then S.Fibonacci (K) > To_Big (U64'Last);
            when Products =>
               --  Primorial, Pn_Primorial and Consecutive_Integer_Lcm
               --  against their one-step recurrences; N >= 100 gives
               --  values above 2**64.
               declare
                  N : constant U64 := In_Range (Seed, 100, 2_000);
                  Index : constant U64 := In_Range (Seed, 30, 300);
               begin
                  X := To_Big (N);
                  Good := S.Primorial (X) = S.Primorial (X - 1) *
                      (if Math_Prime_Util.Primality.Is_Prime (N) /= 0
                       then X else 1)
                    and then S.Consecutive_Integer_Lcm (X) =
                      A.Lcm (S.Consecutive_Integer_Lcm (X - 1), X)
                    and then S.Pn_Primorial (To_Big (Index)) =
                      S.Primorial (To_Big (Count.Nth_Prime (Index)))
                    and then S.Primorial (X) > To_Big (U64'Last);
               end;
            when Sums =>
               --  Powersum differences are powers, Floor_Sum is the direct
               --  sum, and two coprime generators give a b - a - b.
               X := Big_Above (Seed);
               K := BI.To_Big_Integer (Integer (Below (Seed, 9)));
               Good := S.Powersum (X, K) - S.Powersum (X - 1, K) =
                 X ** Natural (BI.To_Integer (K));
               declare
                  N : constant Natural := Natural (Below (Seed, 60));
                  Total : BI.Big_Integer := 0;
               begin
                  M := Big_Above (Seed);
                  P := Big_Above (Seed);
                  Q := Big_Above (Seed);
                  for J in 0 .. N - 1 loop
                     Total := Total + (P * BI.To_Big_Integer (J) + Q) / M;
                  end loop;
                  Good := Good and then
                    S.Floor_Sum (BI.To_Big_Integer (N), M, P, Q) = Total;
               end;
               X := To_Big (In_Range (Seed, 2 ** 32, 2 ** 40));
               Y := Big_Above (Seed);
               while A.Gcd (X, Y) /= 1 loop
                  Y := Y + 1;
               end loop;
               declare
                  Items : Int_Vector;
                  R : Optional_Big;
               begin
                  Items.Append (X);
                  Items.Append (Y);
                  R := S.Frobenius_Number (Items);
                  Good := Good and then R.Defined and then
                    R.Value = X * Y - X - Y;
               end;
            when Native_Form =>
               declare
                  NP : constant Lucas.I64 :=
                    Lucas.I64 (Below (Seed, 101)) - 50;
                  NQ : constant Lucas.I64 :=
                    Lucas.I64 (Below (Seed, 101)) - 50;
                  NK : constant U64 := Below (Seed, 31);
                  U : constant Lucas.Optional_Integer :=
                    Lucas.Lucasu (NP, NQ, NK);
                  V : constant Lucas.Optional_Integer :=
                    Lucas.Lucasv (NP, NQ, NK);
                  NF : constant Lucas.I64 := Lucas.I64 (Below (Seed, 94));
                  F : constant Lucas.Optional_Integer := Lucas.Fibonacci (NF);
               begin
                  P := To_Big (I128 (NP));
                  Q := To_Big (I128 (NQ));
                  K := To_Big (NK);
                  Good := (if U.Defined then
                             S.Lucasu (P, Q, K) = To_Big (U.Value))
                    and then (if V.Defined then
                                S.Lucasv (P, Q, K) = To_Big (V.Value))
                    and then F.Defined
                    and then S.Fibonacci (To_Big (I128 (NF))) =
                      To_Big (F.Value);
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
end Prop_Big_Sequences;
