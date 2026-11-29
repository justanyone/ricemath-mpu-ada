with Ada.Assertions;
with Ada.Calendar;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Family_Bounds;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
package body Compat_Big_Family_Bounds is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   use type Math_Prime_Util.U64;
   package Fb renames Math_Prime_Util.Big.Family_Bounds;
   package Bc renames Math_Prime_Util.Big.Counts;
   package Nf renames Math_Prime_Util.Families;
   --  Rows of the six almost prime functions in bigint_family_bounds.tsv
   --  (the file holds 718 data rows; the other functions belong to later
   --  rows of the port). Every one of them is replayed and compared with
   --  its oracle; a row that could not be would be skipped and named.
   Expected_Rows : constant := 387;
   --  The bound only guards against a hang and is no performance claim;
   --  the measured time is printed on every run.
   Time_Limit : constant := 60.0;
   Fixture_Path : constant String := "tests/fixtures/bigint_family_bounds.tsv";
   type Bounds_Case is new Test_Case with null record;
   overriding function Name (T : Bounds_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Bounds_Case);
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   function Seconds_Since (Start : Ada.Calendar.Time) return Duration is
     (Ada.Calendar."-" (Ada.Calendar.Clock, Start));
   function Trim (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function V (Text : String) return BI.Big_Integer renames Value;
   function Selected (F : String) return Boolean is
     (F = "almost_prime_count_approx" or else F = "almost_prime_count_lower"
      or else F = "almost_prime_count_upper"
      or else F = "nth_almost_prime_approx"
      or else F = "nth_almost_prime_lower"
      or else F = "nth_almost_prime_upper");
   --  Compute one fixture row; contract and documented errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      K : constant BI.Big_Integer := Big_Arg (C, 1);
      N : constant BI.Big_Integer := Big_Arg (C, 2);
      function Approx return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Approx (K, N));
      function Lower return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Lower (K, N));
      function Upper return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Upper (K, N));
   begin
      if F = "almost_prime_count_approx" then
         return Error_Or_Image (Approx'Access);
      elsif F = "almost_prime_count_lower" then
         return Error_Or_Image (Lower'Access);
      elsif F = "almost_prime_count_upper" then
         return Error_Or_Image (Upper'Access);
      elsif F = "nth_almost_prime_approx" then
         return Optional_Image (Fb.Nth_Almost_Prime_Approx (K, N));
      elsif F = "nth_almost_prime_lower" then
         return Optional_Image (Fb.Nth_Almost_Prime_Lower (K, N));
      elsif F = "nth_almost_prime_upper" then
         return Optional_Image (Fb.Nth_Almost_Prime_Upper (K, N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  All 387 almost prime rows are replayed and compared with the oracle.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_family_bounds");
      Considered : Natural := 0;
      Replayed : Natural := 0;
      Skipped : constant Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named family bounds replay");
      for I in 1 .. Natural (Rows.Length) loop
         declare
            C : constant Fixture_Support.Case_Record := Rows.Element (I);
            Row_Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
         begin
            if Selected (To_String (C.Func)) then
               Considered := Considered + 1;
               Check_Row ("bigint_family_bounds.tsv", C, Compute (C));
               Replayed := Replayed + 1;
               if Seconds_Since (Row_Start) > 2.0 then
                  Ada.Text_IO.Put_Line
                    ("timing row " & Fixture_Path & ":"
                     & Trim (C.Line_Number) & " seconds="
                     & Duration'Image (Seconds_Since (Row_Start)));
               end if;
            end if;
         end;
      end loop;
      Seconds := Seconds_Since (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Considered = Expected_Rows,
              "all almost prime rows of bigint_family_bounds.tsv selected");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
      Report ("compat_big_family_bounds", Replayed, Skipped, Expected_Rows);
   end Replay;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean is
   begin
      return Call.all;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return True;
   end Raises_Contract;
   function Small (N : Natural) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   --  Orders of the bounds and estimates, the native dispatch and the
   --  reductions by powers of two.
   procedure Cross_Checks (T : in out Test_Case'Class);
   procedure Cross_Checks (T : in out Test_Case'Class) is
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Two : constant BI.Big_Integer := Small (2);
      Ks : constant array (1 .. 7) of Natural := [3, 4, 5, 6, 8, 13, 20];
      Ns : constant array (1 .. 4) of BI.Big_Integer :=
        [Two ** 64, Two ** 64 + 1, V ("10000000000000000000000000"),
         Two ** 100];
      Kn : BI.Big_Integer;
      Lo, Ap, Hi : BI.Big_Integer;
      Nlo, Nap, Nhi : Optional_Big;
   begin
      Assert (T.Name /= null, "named family bounds cross checks");
      --  Count estimates lie between the count bounds.
      for I in Ks'Range loop
         Kn := Small (Ks (I));
         for J in Ns'Range loop
            Lo := Fb.Almost_Prime_Count_Lower (Kn, Ns (J));
            Ap := Fb.Almost_Prime_Count_Approx (Kn, Ns (J));
            Hi := Fb.Almost_Prime_Count_Upper (Kn, Ns (J));
            Assert (Lo > 0 and then Lo <= Ap and then Ap <= Hi,
                    "count lower <= approx <= upper");
            Assert (Fb.Almost_Prime_Count_Lower (Kn, 2 * Ns (J)) >= Lo,
                    "the count lower bound grows with N");
         end loop;
      end loop;
      --  Nth estimates lie between the nth bounds, and bound the counts.
      for I in 6 .. 7 loop
         Kn := Small (Ks (I));
         for J in Ns'Range loop
            Nlo := Fb.Nth_Almost_Prime_Lower (Kn, Ns (J));
            Nap := Fb.Nth_Almost_Prime_Approx (Kn, Ns (J));
            Nhi := Fb.Nth_Almost_Prime_Upper (Kn, Ns (J));
            Assert (Nlo.Defined and then Nap.Defined and then Nhi.Defined,
                    "nth values defined");
            Assert (Nlo.Value <= Nap.Value and then Nap.Value <= Nhi.Value,
                    "nth lower <= approx <= upper");
            Assert (Fb.Almost_Prime_Count_Upper (Kn, Nlo.Value) >= Ns (J)
                    and then Fb.Almost_Prime_Count_Upper (Kn, Nlo.Value - 1)
                             < Ns (J),
                    "nth lower is the least value of the count upper bound");
            Assert (Fb.Almost_Prime_Count_Lower (Kn, Nhi.Value) >= Ns (J),
                    "nth upper reaches the count lower bound");
         end loop;
      end loop;
      --  The native range is the C form of the native package.
      for K in 2 .. 8 loop
         for E in 20 .. 63 loop
            declare
               N : constant Math_Prime_Util.U64 := 2 ** E + 12_345;
               Nb : constant BI.Big_Integer := To_Big (N);
               Kb : constant BI.Big_Integer := Small (K);
               R : constant Math_Prime_Util.Int.Optional_U64 :=
                 Nf.Nth_Almost_Prime_Lower (K, N / 1_000);
            begin
               Assert (Fb.Almost_Prime_Count_Lower (Kb, Nb)
                       = To_Big (Nf.Almost_Prime_Count_Lower (K, N))
                       and then Fb.Almost_Prime_Count_Upper (Kb, Nb)
                                = To_Big (Nf.Almost_Prime_Count_Upper (K, N))
                       and then Fb.Almost_Prime_Count_Approx (Kb, Nb)
                                = To_Big (Nf.Almost_Prime_Count_Approx (K, N)),
                       "native counts below 2**64");
               if R.Defined and then R.Value /= 0 then
                  Assert (Fb.Nth_Almost_Prime_Lower (Kb, Nb / 1_000).Value
                          = To_Big (R.Value), "native nth below the maximum");
               end if;
            end;
         end loop;
      end loop;
      --  The reductions of K and N by powers of two.
      Assert (Fb.Almost_Prime_Count_Lower (Small (45), Two ** 70)
              = Fb.Almost_Prime_Count_Lower (Small (44), Two ** 69),
              "count reduction by a power of two");
      Assert (Fb.Almost_Prime_Count_Upper (Small (45), Two ** 70)
              = Fb.Almost_Prime_Count_Upper (Small (44), Two ** 69),
              "count upper reduction by a power of two");
      Assert (Fb.Nth_Almost_Prime_Upper (Small (70), Small (1000)).Value
              = Fb.Nth_Almost_Prime_Upper (Small (13), Small (1000)).Value
                * Two ** 57, "nth reduction by a power of two");
      Assert (Fb.Nth_Almost_Prime_Approx (Small (70), Small (1000)).Value
              = Fb.Nth_Almost_Prime_Approx (Small (13), Small (1000)).Value
                * Two ** 57, "nth estimate reduction by a power of two");
      Ada.Text_IO.Put_Line
        ("timing cross checks seconds="
         & Duration'Image (Seconds_Since (Start)));
      Assert (Seconds_Since (Start) < Time_Limit,
              "the cross checks stay under one minute");
   end Cross_Checks;
   procedure Edges (T : in out Test_Case'Class);
   procedure Edges (T : in out Test_Case'Class) is
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      Two_70 : constant BI.Big_Integer := V ("1180591620717411303424");
      function Negative_K return Boolean is
        (Fb.Almost_Prime_Count_Lower (V ("-1"), V ("10")) > 0);
      function Negative_N return Boolean is
        (Fb.Almost_Prime_Count_Approx (V ("3"), V ("-10")) > 0);
      function Negative_Index return Boolean is
        (Fb.Nth_Almost_Prime_Upper (V ("3"), V ("-1")).Defined);
      function Huge_K return Boolean is
        (Fb.Nth_Almost_Prime_Lower (V ("100001"), V ("5")).Defined);
      function Step_Above_64 return Boolean is
        (Fb.Nth_Almost_Prime_Upper (V ("3"), Two_70).Defined);
      function Estimate_Above_64 return Boolean is
        (Fb.Nth_Almost_Prime_Approx (V ("8"), Two_64).Defined);
   begin
      Assert (T.Name /= null, "named family bounds edges");
      --  Undefined results and K of zero.
      for K in 0 .. 3 loop
         Assert (not Fb.Nth_Almost_Prime_Approx (Small (K), 0).Defined
                 and then not Fb.Nth_Almost_Prime_Lower (Small (K), 0).Defined
                 and then not Fb.Nth_Almost_Prime_Upper (Small (K), 0)
                                .Defined, "index 0 is undefined");
      end loop;
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (0, 1)) = "1",
              "k=0 index 1");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Upper (0, 2)) = "undef",
              "k=0 index 2 in the native range");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Approx (0, Two_64))
              = "undef", "k=0 estimate above U64");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (0, Two_64)) = "0",
              "k=0 bound above U64 is zero as in PP.pm");
      Assert (Image (Fb.Almost_Prime_Count_Approx (0, Two_64)) = "1",
              "k=0 count");
      Assert (Image (Fb.Almost_Prime_Count_Lower (0, 0)) = "0",
              "k=0 count of zero");
      --  First values and small indices.
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Approx (5, 1)) = "32",
              "index 1 is 2**K");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (2, 7)) = "21",
              "seventh semiprime");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Upper (70, 3))
              = Image (18 * Small (2) ** 67),
              "small index of K above 63");
      --  Counts below 2**K and K of one and two above U64.
      Assert (Image (Fb.Almost_Prime_Count_Lower (5, 31)) = "0",
              "below 2**K in the native range");
      Assert (Image (Fb.Almost_Prime_Count_Upper (70, Two_70 - 1)) = "0",
              "below 2**K above U64");
      Assert (Fb.Almost_Prime_Count_Approx (1, Two_70)
              = Bc.Prime_Count_Approx (Two_70), "K of one is prime_count");
      Assert (Fb.Almost_Prime_Count_Lower (1, Two_70)
              = Bc.Prime_Count_Lower (Two_70), "K of one lower");
      Assert (Fb.Almost_Prime_Count_Upper (1, Two_70)
              = Bc.Prime_Count_Upper (Two_70), "K of one upper");
      Assert (Fb.Nth_Almost_Prime_Lower (1, Two_70)
              = Bc.Nth_Prime_Lower (Two_70), "K of one nth lower");
      Assert (Fb.Almost_Prime_Count_Approx (2, Two_70) > 0
              and then Fb.Almost_Prime_Count_Approx (2, Two_70)
                       < Fb.Almost_Prime_Count_Approx (2, 2 * Two_70),
              "K of two estimate above U64");
      Assert (Fb.Nth_Almost_Prime_Approx (2, Two_70).Value > Two_70,
              "K of two nth estimate above U64");
      --  Contract failures and the deaths of PP.pm.
      Assert (Raises_Contract (Negative_K'Access), "negative K");
      Assert (Raises_Contract (Negative_N'Access), "negative N");
      Assert (Raises_Contract (Negative_Index'Access), "negative index");
      Assert (Raises_Contract (Huge_K'Access), "K above K_Limit");
      Assert (Raises_Contract (Step_Above_64'Access),
              "search step above 2**64");
      Assert (Raises_Contract (Estimate_Above_64'Access),
              "estimate between bounds that die");
      Ada.Text_IO.Put_Line
        ("timing edges seconds=" & Duration'Image (Seconds_Since (Start)));
      Assert (Seconds_Since (Start) < Time_Limit,
              "the edge checks stay under one minute");
   end Edges;
   overriding function Name (T : Bounds_Case) return AUnit.Message_String
   is (AUnit.Format ("Big family bounds"));
   overriding procedure Register_Tests (T : in out Bounds_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Cross_Checks'Access, "cross checks");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Bounds_Case));
      return Result;
   end Suite;
end Compat_Big_Family_Bounds;
