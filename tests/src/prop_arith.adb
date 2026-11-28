with AUnit.Test_Cases;
with Math_Prime_Util.Arith.Totients;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Prop_Support;

package body Prop_Arith is
   use AUnit.Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Arith;
   use Math_Prime_Util.Int;
   use Prop_Support;
   use type U64;
   use type Int.I128;
   type Property_Case is new Test_Case with null record;
   type Property_Case_Access is access all Property_Case;
   overriding function Name
     (Unused_T : Property_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Property_Case);
   overriding function Name
     (Unused_T : Property_Case) return AUnit.Message_String is
     (AUnit.Format ("Prop_Arith seed 20261020"));
   type Law_Kind is
     (Sigma, Tau, Phi_Divisors, Moebius_Divisors, Jordan,
      Symbols, Valuations, Ramanujan, Totient_Slices);
   generic
      Law : Law_Kind;
   procedure Run_Law (Unused_T : in out Test_Case'Class);
   procedure Run_Law (Unused_T : in out Test_Case'Class) is
      Seed : U64 := Default_Seed;
      A, B, N, K, Total : U64;
      Mu : Integer;
      X, Y, Z : Int.I128;
      Good : Boolean;
   begin
      for I in 1 .. Case_Count loop
         A := In_Range (Seed, 1, 100);
         B := In_Range (Seed, 1, 100);
         N := In_Range (Seed, 1, 500);
         --  Include identity and prime boundaries even with small case counts.
         if I <= 2 then
            N := U64 (I);
            A := U64 (I);
            B := 1;
         end if;
         Good := False;
         case Law is
            when Sigma | Tau =>
               while Gcd (A, B) /= 1 loop
                  B := B - 1;
               end loop;
               K := (if Law = Sigma then 1 else 0);
               declare
                  L : constant Int.Optional_U64 := Divisor_Sum (A, K);
                  R : constant Int.Optional_U64 := Divisor_Sum (B, K);
                  P : constant Int.Optional_U64 := Divisor_Sum (A * B, K);
               begin
                  Good := L.Defined and then R.Defined and then P.Defined
                    and then P.Value = L.Value * R.Value;
               end;
            when Phi_Divisors | Moebius_Divisors =>
               Total := 0;
               Mu := 0;
               for D in U64 range 1 .. N loop
                  if N mod D = 0 then
                     Total := Total + Euler_Phi (Int.I128 (D));
                     Mu := Mu + Moebius (Int.I128 (D));
                  end if;
               end loop;
               Good := (if Law = Phi_Divisors then Total = N
                        else Mu = (if N = 1 then 1 else 0));
            when Jordan =>
               declare
                  R : constant Int.Optional_U64 := Jordan_Totient (1, N);
               begin
                  Good := R.Defined and then
                    R.Value = Euler_Phi (Int.I128 (N));
               end;
            when Symbols =>
               --  Signed inputs include zero and even denominators.
               X := Int.I128 (A) - 50;
               Y := Int.I128 (B) - 50;
               Z := Int.I128 (N) - 250;
               if I <= 2 then
                  X := Int.I128 (I - 1);
                  Y := -1;
                  Z := 0;
               end if;
               Good := Modular.Kronecker (X * Y, Z) =
                 Modular.Kronecker (X, Z) * Modular.Kronecker (Y, Z)
                 and then Modular.Kronecker (X, Y * Z) =
                 Modular.Kronecker (X, Y) * Modular.Kronecker (X, Z);
            when Valuations =>
               --  Additivity needs a prime base; composite bases do not obey it.
               K := Small_Prime (Prime_Index (In_Range (Seed, 1, 4)));
               A := A * K ** Natural (Below (Seed, 5));
               B := B * K ** Natural (Below (Seed, 5));
               Good := Valuation (Int.I128 (A * B), Int.I128 (K)).Value =
                 Valuation (Int.I128 (A), Int.I128 (K)).Value +
                 Valuation (Int.I128 (B), Int.I128 (K)).Value;
            when Ramanujan =>
               --  n and gcd(n,k) share the gcd, without vacuous equal inputs.
               Good := Totients.Ramanujan_Sum (N, A) =
                 Totients.Ramanujan_Sum (N, Gcd (N, A));
            when Totient_Slices =>
               if I = 1 then
                  A := 0;
               end if;
               B := A + Below (Seed, 20);
               declare
                  Values : constant U64_Vectors.Vector :=
                    Euler_Phi_Range (A, B);
               begin
                  Good := Natural (Values.Length) = Natural (B - A + 1);
                  for J in A .. B loop
                     Good := Good and then
                       Values.Element (Natural (J - A)) =
                         Euler_Phi (Int.I128 (J));
                  end loop;
               end;
         end case;
         Check (Good, "Prop_Arith", Default_Seed, I, Law'Image);
      end loop;
   end Run_Law;
   procedure Sigma_Law is new Run_Law (Sigma);
   procedure Tau_Law is new Run_Law (Tau);
   procedure Phi_Divisors_Law is new Run_Law (Phi_Divisors);
   procedure Moebius_Divisors_Law is new Run_Law (Moebius_Divisors);
   procedure Jordan_Law is new Run_Law (Jordan);
   procedure Symbols_Law is new Run_Law (Symbols);
   procedure Valuations_Law is new Run_Law (Valuations);
   procedure Ramanujan_Law is new Run_Law (Ramanujan);
   procedure Totient_Slices_Law is new Run_Law (Totient_Slices);
   overriding procedure Register_Tests (T : in out Property_Case) is
   begin
      Registration.Register_Routine (T, Sigma_Law'Access,
                                     "sigma");
      Registration.Register_Routine (T, Tau_Law'Access,
                                     "tau");
      Registration.Register_Routine (T, Phi_Divisors_Law'Access,
                                     "phi_divisors");
      Registration.Register_Routine (T, Moebius_Divisors_Law'Access,
                                     "moebius_divisors");
      Registration.Register_Routine (T, Jordan_Law'Access,
                                     "jordan");
      Registration.Register_Routine (T, Symbols_Law'Access,
                                     "symbols");
      Registration.Register_Routine (T, Valuations_Law'Access,
                                     "valuations");
      Registration.Register_Routine (T, Ramanujan_Law'Access,
                                     "ramanujan");
      Registration.Register_Routine (T, Totient_Slices_Law'Access,
                                     "totient_slices");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
      Item : constant Property_Case_Access := new Property_Case;
   begin
      Result.Add_Test (Item);
      return Result;
   end Suite;
end Prop_Arith;
