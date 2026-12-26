with Test_Timing;
with Ada.Containers;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Sieve;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Factor. Each N above 2**64 is built
--  as a product of drawn primes, so the factor list, the exponents and the
--  multiplicative functions are checked against that construction; the
--  native law compares the Big and native factor lists below 2**64.
package body Prop_Big_Factor is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   use type Ada.Containers.Count_Type;
   use type Math_Prime_Util.Big.Primality.Prime_Result;
   package A renames Math_Prime_Util.Big.Arith;
   package F renames Math_Prime_Util.Big.Factor;
   package P renames Math_Prime_Util.Big.Primality;
   Suite_Name : constant String := "Prop_Big_Factor";
   --  Factoring above 2**64 costs more per case than a native call.
   Heavy_Cases : constant Positive := 40;
   type Law_Kind is (Factor_List, Exponents, Functions, Divisor_List,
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

   --  Multiply drawn primes until the product passes 2**64: each below
   --  2**36, except that every third case has one prime above 2**64 and
   --  the others below 2**20. Primes receives them in ascending order,
   --  with multiplicity.
   procedure Draw (Seed : in out U64; I : Positive; N : out BI.Big_Integer;
                   Primes : out Int_Vector);
   procedure Draw (Seed : in out U64; I : Positive; N : out BI.Big_Integer;
                   Primes : out Int_Vector)
   is
      Limits : constant array (0 .. 2) of U64 := [2 ** 8, 2 ** 20, 2 ** 36];
      Q : BI.Big_Integer;
      J : Natural;
      Limit : U64;
      Spread : constant U64 := (if I mod 3 = 0 then 2 else 3);
   begin
      N := 1;
      Primes.Clear;
      if I mod 3 = 0 then
         Q := P.Next_Prime (Big_Above (Seed));
         N := Q;
         Primes.Append (Q);
      end if;
      while N <= To_Big (U64'Last) or else Primes.Length < 2 loop
         Limit := Limits (Natural (Below (Seed, Spread)));
         Q := To_Big (Sieve.Next_Prime (In_Range (Seed, 1, Limit)).Value);
         N := N * Q;
         --  Insert in order (insertion sort keeps duplicates together).
         J := Natural (Primes.Length);
         Primes.Append (Q);
         while J >= 1 and then Primes.Element (J) > Q loop
            Primes.Replace_Element (J + 1, Primes.Element (J));
            Primes.Replace_Element (J, Q);
            J := J - 1;
         end loop;
      end loop;
   end Draw;

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : constant Positive :=
        (if Law = Native_Form then Case_Count
         else Positive'Min (Case_Count, Heavy_Cases));
      N, Q : BI.Big_Integer;
      Primes : Int_Vector;
      Good : Boolean;
   begin
      for I in 1 .. Cases loop
         if Law /= Native_Form then
            Draw (Seed, I, N, Primes);
         end if;
         case Law is
            when Factor_List =>
               --  The list multiplies back to N, each entry is prime, and
               --  it equals the drawn primes.
               declare
                  L : constant Int_Vector := F.Factor (N);
               begin
                  Good := F.Product (L) = N and then
                    L.Length = Primes.Length;
                  for J in 1 .. Natural (L.Length) loop
                     Good := Good and then P.Is_Prime (L.Element (J)) /= 0
                       and then J <= Natural (Primes.Length)
                       and then L.Element (J) = Primes.Element (J);
                  end loop;
               end;
            when Exponents =>
               --  Factor_Exp is the run-length form of the drawn primes.
               declare
                  E : constant F.Prime_Power_Vector := F.Factor_Exp (N);
                  K : Positive := 1;
                  Run : Positive;
               begin
                  Good := True;
                  for J in 1 .. Natural (E.Length) loop
                     Run := 1;
                     while K + Run <= Natural (Primes.Length) and then
                       Primes.Element (K + Run) = Primes.Element (K)
                     loop
                        Run := Run + 1;
                     end loop;
                     Good := Good and then K <= Natural (Primes.Length)
                       and then E.Element (J).Prime = Primes.Element (K)
                       and then E.Element (J).Exponent = Run;
                     K := K + Run;
                  end loop;
                  Good := Good and then K = Natural (Primes.Length) + 1;
               end;
            when Functions =>
               --  Multiplicative functions from the drawn prime powers.
               declare
                  Tau, Sigma, Phi : BI.Big_Integer := 1;
                  Lambda : BI.Big_Integer := 1;
                  Omega, Distinct, Run : Natural := 0;
                  Square_Free : Boolean := True;
                  Power, Part : BI.Big_Integer;
                  K : Positive := 1;
               begin
                  while K <= Natural (Primes.Length) loop
                     Q := Primes.Element (K);
                     Run := 1;
                     while K + Run <= Natural (Primes.Length) and then
                       Primes.Element (K + Run) = Q
                     loop
                        Run := Run + 1;
                     end loop;
                     Power := Q ** Run;
                     Tau := Tau * BI.To_Big_Integer (Run + 1);
                     Sigma := Sigma * ((Power * Q - 1) / (Q - 1));
                     Part := Power / Q * (Q - 1);
                     if Q = 2 and then Run >= 3 then
                        Part := Part / 2;
                     end if;
                     Phi := Phi * (Power / Q * (Q - 1));
                     Lambda := A.Lcm (Lambda, Part);
                     Omega := Omega + Run;
                     Distinct := Distinct + 1;
                     Square_Free := Square_Free and then Run = 1;
                     K := K + Run;
                  end loop;
                  Good := F.Divisor_Sum (N, 0) = Tau
                    and then F.Divisor_Sum (N, 1) = Sigma
                    and then F.Euler_Phi (N) = Phi
                    and then F.Carmichael_Lambda (N) = Lambda
                    and then F.Prime_Bigomega (N) = Omega
                    and then F.Prime_Omega (N) = Distinct
                    and then F.Is_Square_Free (N) = Square_Free
                    and then F.Moebius (N) =
                      (if not Square_Free then 0
                       elsif Distinct mod 2 = 0 then 1 else -1);
               end;
            when Divisor_List =>
               --  Every divisor divides N; count and sum agree with sigma.
               declare
                  D : constant Int_Vector := F.Divisors (N);
                  Sum : BI.Big_Integer := 0;
               begin
                  Good := BI.To_Big_Integer (Natural (D.Length)) =
                    F.Divisor_Sum (N, 0);
                  for J in 1 .. Natural (D.Length) loop
                     Good := Good and then N mod D.Element (J) = 0
                       and then (J = 1 or else
                                 D.Element (J - 1) < D.Element (J));
                     Sum := Sum + D.Element (J);
                  end loop;
                  Good := Good and then Sum = F.Divisor_Sum (N, 1);
               end;
            when Native_Form =>
               declare
                  V : constant U64 := Next_U64 (Seed);
                  Native : constant Math_Prime_Util.Factor.Factor_List :=
                    Math_Prime_Util.Factor.Factor (V);
                  L : constant Int_Vector := F.Factor (To_Big (V));
               begin
                  Good := Natural (L.Length) = Native.Count;
                  for J in 1 .. Native.Count loop
                     Good := Good and then J <= Natural (L.Length)
                       and then L.Element (J) = To_Big (Native.Value (J));
                  end loop;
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
end Prop_Big_Factor;
