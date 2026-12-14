with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Factor.Classes;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Primality;
with Prop_Support;
package body Prop_Factor_Laws is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Factor;
   use Math_Prime_Util.Factor.Classes;
   use Math_Prime_Util.Int;
   use Prop_Support;
   use type U64;
   use type Math_Prime_Util.Primality.Prime_Result;
   type Law_Kind is
     (Trial, Fermat, Holf, Pbrent, Prho, Squfof, Ecm, Smooth_Rough,
      Kernel, Practical, Carmichael, Cyclic, Perfect);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format ("Prop_Factor_Laws seed 20261020 : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));
   function Is_Prime (N : U64) return Boolean is
     (Primality.Is_Prime (N) = 2);
   function Next_Prime (N : U64) return U64 is
      P : U64 := N;
   begin
      while not Is_Prime (P) loop
         P := P + 1;
      end loop;
      return P;
   end Next_Prime;
   function Product (L : Factor_List) return U64 is
      P : U64 := 1;
   begin
      for I in 1 .. L.Count loop
         P := P * L.Value (I);
      end loop;
      return P;
   end Product;
   function All_Prime (L : Factor_List) return Boolean is
     (for all I in 1 .. L.Count => Is_Prime (L.Value (I)));
   --  Korselt: squarefree composite whose every prime p has p-1 | n-1.
   function Korselt (N : U64) return Boolean is
      L : constant Factor_List := Math_Prime_Util.Factor.Factor (N);
   begin
      if N < 4 or else L.Count < 2 then
         return False;
      end if;
      for I in 1 .. L.Count loop
         if (I > 1 and then L.Value (I) = L.Value (I - 1))
           or else (N - 1) mod (L.Value (I) - 1) /= 0
         then
            return False;
         end if;
      end loop;
      return True;
   end Korselt;
   type Number_List is array (1 .. 64) of U64;
   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      P, Q, R, N, K : U64;
      L : Factor_List;
      Good : Boolean;
      Mersenne : U64;
      D : Arith.Optional_U64;
      --  Positive Carmichael examples, found by the definition.
      Carmichaels : Number_List := [others => 0];
      Carmichael_Count : Natural := 0;
   begin
      if Law = Carmichael then
         for X in U64 range 1 .. 300_000 loop
            if Korselt (X) then
               Carmichael_Count := Carmichael_Count + 1;
               Carmichaels (Carmichael_Count) := X;
            end if;
         end loop;
      end if;
      for I in 1 .. Case_Count loop
         --  Distinct odd primes below 10,000 and a cube of tiny primes.
         P := Small_Prime (Prime_Index (In_Range (Seed, 2, 1_229)));
         Q := Small_Prime (Prime_Index (In_Range (Seed, 2, 1_229)));
         if Q = P then
            Q := Small_Prime (Prime_Index (In_Range (Seed, 2, 1_229)));
         end if;
         R := Small_Prime (Prime_Index (In_Range (Seed, 1, 60)));
         Good := False;
         case Law is
            when Trial =>
               N := P * Q * R;
               L := Trial_Factor (N);
               Good := Product (L) = N and then All_Prime (L) and then
                 L = Math_Prime_Util.Factor.Factor (N);
            when Fermat .. Ecm =>
               if Q = P then
                  Q := 10_007;
               end if;
               N := P * Q;
               case Law is
                  when Fermat => L := Fermat_Factor (N);
                  when Holf => L := Holf_Factor (N);
                  when Pbrent => L := Pbrent_Factor (N);
                  when Prho => L := Prho_Factor (N);
                  when Squfof => L := Squfof_Factor (N);
                  when others =>
                     --  ECM needs a larger input than the other methods.
                     P := Next_Prime (In_Range (Seed, 100_000, 1_000_000));
                     Q := Next_Prime (In_Range (Seed, 1_000_003, 9_000_000));
                     N := P * Q;
                     L := Ecm_Factor (N);
               end case;
               --  Each method splits a two-prime product into its primes.
               Good := L.Count = 2 and then Product (L) = N and then
                 All_Prime (L);
            when Smooth_Rough =>
               N := In_Range (Seed, 1, 400);
               K := Below (Seed, 40);
               Good :=
                 Smooth_Count (N, K) - Smooth_Count (N - 1, K) =
                   (if Is_Smooth (N, K) then 1 else 0)
                 and then Rough_Count (N, K) - Rough_Count (N - 1, K) =
                   (if Is_Rough (N, K) then 1 else 0);
            when Kernel =>
               N := (if I <= 3 then U64'Last - U64 (I) else
                     In_Range (Seed, 1, 1_000_000_000));
               K := Families.Squarefree_Kernel (N);
               Good := Families.Squarefree_Kernel (K) = K and then
                 N mod K = 0 and then K <= N;
            when Practical =>
               --  Walk up to a practical number, then double it.
               N := In_Range (Seed, 1, 3_000);
               while not Is_Practical (N) loop
                  N := N + 1;
               end loop;
               Good := Is_Practical (2 * N) and then
                 (N = 1 or else N mod 2 = 0);
            when Carmichael =>
               --  A listed positive and a seeded draw (mostly negative).
               K := Carmichaels (I mod Carmichael_Count + 1);
               N := In_Range (Seed, 0, 300_000);
               Good := Is_Carmichael (K) and then Korselt (K) and then
                 Is_Carmichael (N) = Korselt (N) and then
                 not Is_Carmichael (K + 1);
            when Cyclic =>
               N := In_Range (Seed, 1, 100_000);
               Good := Is_Cyclic (N) =
                 (Gcd (N, Arith.Euler_Phi (I128 (N))) = 1)
                 and then Is_Cyclic (P)
                 and then not Is_Cyclic (P * P) and then not Is_Cyclic (0);
            when Perfect =>
               --  Even perfect numbers come from Mersenne primes 2**M-1.
               K := U64 (I mod 30 + 2);
               Mersenne := 2 ** Natural (K) - 1;
               N := Mersenne * 2 ** Natural (K - 1);
               D := Arith.Divisor_Sum (N);
               Good := Is_Perfect_Number (N) = Is_Prime (Mersenne)
                 and then Is_Perfect_Number (N) =
                   (D.Defined and then D.Value = 2 * N);
               N := In_Range (Seed, 1, 100_000);
               D := Arith.Divisor_Sum (N);
               Good := Good and then Is_Perfect_Number (N) =
                 (D.Defined and then D.Value = 2 * N);
         end case;
         Check (Good, "Prop_Factor_Laws", Default_Seed, I, Law'Image);
      end loop;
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
end Prop_Factor_Laws;
