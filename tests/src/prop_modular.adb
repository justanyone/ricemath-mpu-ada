with AUnit.Test_Cases;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Prop_Support;

package body Prop_Modular is
   use AUnit.Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Int;
   use Math_Prime_Util.Modular;
   use Prop_Support;
   use type U64;
   type Property_Case is new Test_Case with null record;
   type Property_Case_Access is access all Property_Case;
   overriding function Name
     (Unused_T : Property_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Property_Case);
   overriding function Name
     (Unused_T : Property_Case) return AUnit.Message_String is
     (AUnit.Format ("Prop_Modular seed 20261020"));
   type Law_Kind is
     (Inverse, Square_Root, Root, Division, Powers, Residues, Orders,
      Periods, Factorials_Pascal);
   generic
      Law : Law_Kind;
   procedure Run_Law (Unused_T : in out Test_Case'Class);
   procedure Run_Law (Unused_T : in out Test_Case'Class) is
      Seed : U64 := Default_Seed;
      M, A, B, E, F, X, Y, Z, Expected : U64;
      R : Optional_U64;
      Good : Boolean;
      --  Exercise native boundaries only where no factorization is needed.
      Edges : constant array (Positive range <>) of U64 :=
        [1, 2, 2 ** 32 - 1, 2 ** 32 + 1, 2 ** 63 - 1,
         2 ** 63 + 1, U64'Last];
   begin
      for I in 1 .. Case_Count loop
         M := In_Range (Seed, 1, 97);
         if Law in Inverse | Powers and then I <= Edges'Length then
            M := Edges (I);
         end if;
         A := Below (Seed, M);
         B := In_Range (Seed, 1, M);
         E := Below (Seed, 10);
         F := Below (Seed, 10);
         Good := False;
         case Law is
            when Inverse | Division | Orders =>
               --  Walk to a unit: includes composite moduli and modulus one.
               while Gcd (B, M) /= 1 loop
                  B := B - 1;
               end loop;
               case Law is
                  when Inverse =>
                     R := Invmod (B, M);
                     Good := R.Defined and then
                       Mulmod (B, R.Value, M).Value = 1 mod M;
                  when Division =>
                     X := Mulmod (A, B, M).Value;
                     R := Divmod (Int.I128 (X), Int.I128 (B), M);
                     Good := R.Defined and then R.Value = A;
                  when Orders =>
                     R := Znorder (Int.I128 (B), M);
                     Good := R.Defined and then R.Value > 0 and then
                       Powmod (B, R.Value, M).Value = 1 mod M;
                  when others => null;
               end case;
            when Square_Root =>
               X := (A * A) mod M;
               R := Sqrtmod (Int.I128 (X), M);
               Good := R.Defined and then (R.Value * R.Value) mod M = X;
            when Root =>
               E := E mod 5 + 1;
               X := Powmod (A, E, M).Value;
               R := Rootmod (Int.I128 (X), Int.I128 (E), M);
               Good := R.Defined and then
                 Powmod (R.Value, E, M).Value = X;
            when Powers =>
               Good := Powmod (A, E + F, M).Value =
                 Mulmod (Powmod (A, E, M).Value,
                         Powmod (A, F, M).Value, M).Value;
            when Residues =>
               declare
                  --  Coprime moduli ensure every generated system is valid.
                  Pairs : constant Congruence_List :=
                    [(Int.I128 (A) - 97, 8), (Int.I128 (B), 9),
                     (Int.I128 (E), 5)];
                  C : constant Chinese_Result := Chinese2 (Pairs);
               begin
                  R := Chinese (Pairs);
                  Good := C.Defined and then R.Defined and then
                    C.Modulus = 360 and then R.Value = C.Remainder and then
                    (for all P of Pairs => R.Value mod P.Modulus =
                       U64 (P.Residue mod Int.I128 (P.Modulus)));
               end;
            when Periods =>
               --  Enumerate the first return, independent of Pisano_Period.
               X := 0;
               Y := 1 mod M;
               Expected := 0;
               for J in U64 range 1 .. 6 * M loop
                  Z := (X + Y) mod M;
                  X := Y;
                  Y := Z;
                  if X = 0 and then Y = 1 mod M then
                     Expected := J;
                     exit;
                  end if;
               end loop;
               R := Pisano_Period (M);
               Good := Expected > 0 and then R.Defined and then
                 R.Value = Expected;
            when Factorials_Pascal =>
               A := U64 ((I - 1) mod 21);
               Expected := 1;
               for J in U64 range 1 .. A loop
                  Expected := Expected * J;
               end loop;
               R := Factorialmod (A, M);
               Good := R.Defined and then R.Value = Expected mod M;
               --  All k include both boundaries and n=0, without subtraction.
               for K in U64 range 0 .. A loop
                  R := Binomialmod (Int.I128 (A), Int.I128 (K), M);
                  if K = 0 or else K = A then
                     Expected := 1 mod M;
                  else
                     Expected :=
                       (Binomialmod (Int.I128 (A - 1),
                                     Int.I128 (K - 1), M).Value +
                        Binomialmod (Int.I128 (A - 1),
                                     Int.I128 (K), M).Value) mod M;
                  end if;
                  Good := Good and then R.Defined and then
                    R.Value = Expected;
               end loop;
         end case;
         Check (Good, "Prop_Modular", Default_Seed, I, Law'Image);
      end loop;
   end Run_Law;
   procedure Inverse_Law is new Run_Law (Inverse);
   procedure Square_Root_Law is new Run_Law (Square_Root);
   procedure Root_Law is new Run_Law (Root);
   procedure Division_Law is new Run_Law (Division);
   procedure Powers_Law is new Run_Law (Powers);
   procedure Residues_Law is new Run_Law (Residues);
   procedure Orders_Law is new Run_Law (Orders);
   procedure Periods_Law is new Run_Law (Periods);
   procedure Factorials_Pascal_Law is new Run_Law (Factorials_Pascal);
   overriding procedure Register_Tests (T : in out Property_Case) is
   begin
      Registration.Register_Routine (T, Inverse_Law'Access,
                                     "inverse");
      Registration.Register_Routine (T, Square_Root_Law'Access,
                                     "square_root");
      Registration.Register_Routine (T, Root_Law'Access,
                                     "root");
      Registration.Register_Routine (T, Division_Law'Access,
                                     "division");
      Registration.Register_Routine (T, Powers_Law'Access,
                                     "powers");
      Registration.Register_Routine (T, Residues_Law'Access,
                                     "residues");
      Registration.Register_Routine (T, Orders_Law'Access,
                                     "orders");
      Registration.Register_Routine (T, Periods_Law'Access,
                                     "periods");
      Registration.Register_Routine (T, Factorials_Pascal_Law'Access,
                                     "factorials_pascal");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
      Item : constant Property_Case_Access := new Property_Case;
   begin
      Result.Add_Test (Item);
      return Result;
   end Suite;
end Prop_Modular;
