with Ada.Assertions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Predicates;
with Test_Timing;
package body Compat_Big_Predicates is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Pd renames Math_Prime_Util.Big.Predicates;
   --  Data rows of bigint_predicates.tsv, all replayed, none skipped.
   Expected_Rows : constant := 2_679;
   type Predicates_Case is new Test_Case with null record;
   overriding function Name (T : Predicates_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Predicates_Case);
   function Nat_Image (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function Bool_Image (B : Boolean) return String is
     (if B then "1" else "0");
   --  Compute one fixture row; contract and parse errors map to ERROR.
   --  MPU passes the index first for the almost and omega primes.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      Has_2 : constant Boolean := Natural (C.Args.Length) >= 2;
   begin
      if F = "is_almost_prime" then
         return Bool_Image (Pd.Is_Almost_Prime (A, Big_Arg (C, 2)));
      elsif F = "is_cyclic" then
         return Bool_Image (Pd.Is_Cyclic (A));
      elsif F = "is_fundamental" then
         return Bool_Image (Pd.Is_Fundamental (A));
      elsif F = "is_omega_prime" then
         return Bool_Image (Pd.Is_Omega_Prime (A, Big_Arg (C, 2)));
      elsif F = "is_perfect_number" then
         return Bool_Image (Pd.Is_Perfect_Number (A));
      elsif F = "is_perfect_power" then
         return Bool_Image (Pd.Is_Perfect_Power (A));
      elsif F = "is_powerfree" then
         return Bool_Image
           (if Has_2 then Pd.Is_Powerfree (A, Big_Arg (C, 2))
            else Pd.Is_Powerfree (A));
      elsif F = "is_powerful" then
         return Bool_Image
           (if Has_2 then Pd.Is_Powerful (A, Big_Arg (C, 2))
            else Pd.Is_Powerful (A));
      elsif F = "is_practical" then
         return Bool_Image (Pd.Is_Practical (A));
      elsif F = "is_prime_power" then
         return Nat_Image (Pd.Is_Prime_Power (A));
      elsif F = "is_rough" then
         return Bool_Image (Pd.Is_Rough (A, Big_Arg (C, 2)));
      elsif F = "is_semiprime" then
         return Bool_Image (Pd.Is_Semiprime (A));
      elsif F = "is_smooth" then
         return Bool_Image (Pd.Is_Smooth (A, Big_Arg (C, 2)));
      elsif F = "is_sum_of_squares" then
         return Bool_Image
           (if Has_2 then Pd.Is_Sum_Of_Squares (A, Big_Arg (C, 2))
            else Pd.Is_Sum_Of_Squares (A));
      elsif F = "is_totient" then
         return Bool_Image (Pd.Is_Totient (A));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 2,679 rows is replayed
   --  and compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_predicates");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named predicates replay");
      for C of Rows loop
         Check_Row ("bigint_predicates.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_predicates.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_predicates", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  Values outside the fixtures: signs, boundaries, larger numbers.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      Odd_Huge : constant BI.Big_Integer := 10 ** 1900 + 1;
   begin
      Assert (T.Name /= null, "named predicates edges");
      --  Perfect numbers, the Mersenne one above 64 bits, and near misses.
      Assert (Pd.Is_Perfect_Number (V ("6")), "6 is perfect");
      Assert (Pd.Is_Perfect_Number (V ("8128")), "8128 is perfect");
      Assert (Pd.Is_Perfect_Number
                (V ("191561942608236107294793378084303638130997321548169216")),
              "2**88 * (2**89 - 1) is perfect");
      Assert (not Pd.Is_Perfect_Number (V ("12")), "12 is not perfect");
      Assert (not Pd.Is_Perfect_Number (V ("-6")), "negative is not perfect");
      Assert (not Pd.Is_Perfect_Number (Odd_Huge), "huge odd is screened");
      Assert (not Pd.Is_Perfect_Number (V ("945")), "odd 945 is abundant");
      --  Perfect powers with negative arguments.
      Assert (Pd.Is_Perfect_Power (V ("-1")), "-1 is a power");
      Assert (Pd.Is_Perfect_Power (V ("-8")), "-8 is a cube");
      Assert (Pd.Is_Perfect_Power (V ("-64")), "-64 is a cube");
      Assert (not Pd.Is_Perfect_Power (V ("-4")), "-4 is no power");
      Assert (not Pd.Is_Perfect_Power (V ("-16")), "-16 is no power");
      Assert (not Pd.Is_Perfect_Power (V ("-7")), "-7 is no power");
      Assert (Pd.Is_Perfect_Power (V ("1000000")), "10**6 is a power");
      Assert (not Pd.Is_Perfect_Power (V ("1000001")), "10**6+1 is not");
      --  Prime powers give the exponent.
      Assert (Pd.Is_Prime_Power (V ("-8")) = 0, "negative gives zero");
      Assert (Pd.Is_Prime_Power (V ("36")) = 0, "36 is not a prime power");
      Assert (Pd.Is_Prime_Power (V ("3486784401")) = 20, "3**20");
      Assert (Pd.Is_Prime_Power (V ("1000003")) = 1, "a prime");
      --  Fundamental discriminants of both signs.
      Assert (Pd.Is_Fundamental (V ("-3")), "-3");
      Assert (Pd.Is_Fundamental (V ("-4")), "-4");
      Assert (Pd.Is_Fundamental (V ("8")), "8");
      Assert (Pd.Is_Fundamental (V ("-8")), "-8");
      Assert (Pd.Is_Fundamental (V ("12")), "12");
      Assert (not Pd.Is_Fundamental (V ("-12")), "-12");
      Assert (not Pd.Is_Fundamental (V ("-16")), "-16");
      Assert (not Pd.Is_Fundamental (V ("-5")), "-5");
      Assert (not Pd.Is_Fundamental (V ("9")), "9");
      Assert (not Pd.Is_Fundamental (V ("4")), "4");
      Assert (not Pd.Is_Fundamental (V ("0")), "0");
      --  Cyclic, practical, totient, semiprime.
      Assert (not Pd.Is_Cyclic (V ("-5")), "negative is not cyclic");
      Assert (not Pd.Is_Cyclic (V ("8")), "8 is not cyclic");
      Assert (not Pd.Is_Cyclic (V ("63")), "63 is not cyclic");
      Assert (Pd.Is_Cyclic (V ("15")), "15 is cyclic");
      Assert (Pd.Is_Practical (V ("12")), "12 is practical");
      Assert (not Pd.Is_Practical (V ("-12")), "-12 is not practical");
      Assert (not Pd.Is_Practical (V ("15")), "15 is not practical");
      Assert (not Pd.Is_Practical (V ("10")), "10 is not practical");
      Assert (Pd.Is_Totient (V ("4")), "phi (5) = 4");
      Assert (Pd.Is_Totient (V ("72")), "phi (91) = 72");
      Assert (not Pd.Is_Totient (V ("14")), "14 is no totient");
      Assert (not Pd.Is_Totient (V ("-4")), "negative is no totient");
      Assert (Pd.Is_Semiprime (V ("15")), "15");
      Assert (Pd.Is_Semiprime (V ("14")), "14");
      Assert (Pd.Is_Semiprime (V ("10")), "10");
      Assert (not Pd.Is_Semiprime (V ("8")), "8");
      Assert (not Pd.Is_Semiprime (V ("30")), "30");
      Assert (not Pd.Is_Semiprime (V ("-6")), "-6");
      Assert (Pd.Is_Semiprime (V ("1000006000009")), "1000003**2");
      --  Index functions: zero index, huge index, many factors.
      Assert (Pd.Is_Almost_Prime (V ("0"), V ("1")), "k = 0, n = 1");
      Assert (not Pd.Is_Almost_Prime (V ("100"), V ("1000")), "k too big");
      Assert (Pd.Is_Almost_Prime (V ("6"), V ("96")), "96 = 2**5 * 3");
      Assert (not Pd.Is_Almost_Prime (V ("2"), V ("-6")), "negative n");
      Assert (Pd.Is_Omega_Prime (V ("3"), V ("30")), "30 has 3 primes");
      Assert (Pd.Is_Omega_Prime (V ("0"), V ("1")), "k = 0, n = 1");
      Assert (not Pd.Is_Omega_Prime (V ("100"), V ("30")), "omega k big");
      Assert (not Pd.Is_Omega_Prime (V ("1"), V ("0")), "omega of zero");
      --  Smooth, rough, powerful, powerfree, sums of squares.
      Assert (Pd.Is_Smooth (V ("-12"), V ("3")), "magnitude 12");
      Assert (not Pd.Is_Smooth (V ("14"), V ("1")), "k = 1 not smooth");
      Assert (Pd.Is_Smooth (V ("7"), V ("7")), "n <= k");
      Assert (Pd.Is_Rough (V ("-35"), V ("5")), "magnitude 35");
      Assert (not Pd.Is_Rough (V ("0"), V ("1")), "0 is not 1-rough");
      Assert (Pd.Is_Rough (V ("0"), V ("0")), "0 is 0-rough");
      Assert (not Pd.Is_Rough (V ("6"), V ("20")), "k above n");
      Assert (Pd.Is_Rough (V ("9"), V ("2")), "every n is 2-rough");
      Assert (Pd.Is_Powerful (V ("72")), "72 is powerful");
      Assert (not Pd.Is_Powerful (V ("-8")), "negative is not powerful");
      Assert (Pd.Is_Powerful (V ("12"), V ("1")), "k = 1");
      Assert (Pd.Is_Powerful (V ("72"), V ("2")), "72 with k = 2");
      Assert (not Pd.Is_Powerful (V ("72"), V ("3")), "72 with k = 3");
      Assert (Pd.Is_Powerfree (V ("-30")), "-30 is squarefree");
      Assert (not Pd.Is_Powerfree (V ("-12")), "-12 has a square");
      Assert (Pd.Is_Powerfree (V ("12"), V ("3")), "12 is cube free");
      Assert (Pd.Is_Powerfree (V ("1"), V ("0")), "k = 0 and one");
      Assert (not Pd.Is_Powerfree (V ("2"), V ("0")), "k = 0 and two");
      Assert (Pd.Is_Powerfree (V ("1"), V ("1")), "k = 1 and one");
      Assert (Pd.Is_Powerfree (V ("2"), V ("1000")), "k above the bits");
      Assert (Pd.Is_Sum_Of_Squares (V ("25")), "25 = 9 + 16");
      Assert (not Pd.Is_Sum_Of_Squares (V ("21")), "21 has 3 mod 4");
      Assert (not Pd.Is_Sum_Of_Squares (V ("3")), "3 is no sum of two");
      Assert (Pd.Is_Sum_Of_Squares (V ("-50")), "magnitude 50");
      Assert (Pd.Is_Sum_Of_Squares (V ("9"), V ("1")), "square");
      Assert (not Pd.Is_Sum_Of_Squares (V ("8"), V ("1")), "not a square");
      Assert (not Pd.Is_Sum_Of_Squares (V ("7"), V ("3")), "7 needs four");
      Assert (not Pd.Is_Sum_Of_Squares (V ("28"), V ("3")), "28 needs four");
      Assert (Pd.Is_Sum_Of_Squares (V ("14"), V ("3")), "14 = 9 + 4 + 1");
      Assert (Pd.Is_Sum_Of_Squares (V ("2"), V ("3")), "2 = 1 + 1");
      Assert (Pd.Is_Sum_Of_Squares (V ("7"), V ("4")), "four squares");
      Assert (Pd.Is_Sum_Of_Squares (V ("0"), V ("0")), "zero squares");
      Assert (not Pd.Is_Sum_Of_Squares (V ("5"), V ("0")), "0 squares");
   end Edges;
   overriding function Name (T : Predicates_Case)
      return AUnit.Message_String
   is (AUnit.Format ("Big predicates"));
   overriding procedure Register_Tests (T : in out Predicates_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Predicates_Case));
      return Result;
   end Suite;
end Compat_Big_Predicates;
