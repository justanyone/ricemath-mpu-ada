with Ada.Containers;
with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Goldbach;
with Test_Timing;
package body Compat_Big_Goldbach is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   use type Ada.Containers.Count_Type;
   package Gb renames Math_Prime_Util.Big.Goldbach;
   --  Data rows of bigint_goldbach.tsv: 39 of each function, all replayed,
   --  none skipped, so no row needs a skip comment.
   Expected_Rows : constant := 78;
   type Goldbach_Case is new Test_Case with null record;
   overriding function Name (T : Goldbach_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Goldbach_Case);
   --  Space separated pairs, or undef for the empty list (MPU undef).
   function Pairs_Image (N : BI.Big_Integer) return String is
      V : constant Int_Vector := Gb.Goldbach_Pairs (N);
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in V.First_Index .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, " ");
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end Pairs_Image;
   --  Compute one fixture row; contract errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "goldbach_pair_count" then
         return Image (Gb.Goldbach_Pair_Count (A));
      elsif F = "goldbach_pairs" then
         return Pairs_Image (A);
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 78 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_goldbach");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named goldbach replay");
      for C of Rows loop
         Check_Row ("bigint_goldbach.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_goldbach.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_goldbach", Replayed, Skipped, Expected_Rows);
   end Replay;

   --  True when the count of the text raises the Pre contract error.
   function Count_Violates (Text : String) return Boolean is
   begin
      return Gb.Goldbach_Pair_Count (Value (Text)) < 0;
   exception
      when Ada.Assertions.Assertion_Error =>
         return True;
   end Count_Violates;

   --  True when the pairs of the text raise the Pre contract error.
   function Pairs_Violate (Text : String) return Boolean is
   begin
      return Gb.Goldbach_Pairs (Value (Text)).Length > 1_000_000;
   exception
      when Ada.Assertions.Assertion_Error =>
         return True;
   end Pairs_Violate;

   --  Values outside the fixtures: small even N, the odd rule, contracts.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
   begin
      Assert (T.Name /= null, "named goldbach edges");
      --  Small N, even and odd, against the 2 + (N - 2) rule.
      Assert (Gb.Goldbach_Pair_Count (V ("4")) = 1, "4 = 2 + 2");
      Assert (Pairs_Image (V ("4")) = "2", "pair of 4");
      Assert (Gb.Goldbach_Pair_Count (V ("7")) = 1, "7 = 2 + 5");
      Assert (Gb.Goldbach_Pair_Count (V ("9")) = 1, "9 = 2 + 7");
      Assert (Pairs_Image (V ("9")) = "2", "pair of 9");
      Assert (Gb.Goldbach_Pair_Count (V ("11")) = 0, "9 is not prime");
      Assert (Gb.Goldbach_Pair_Count (V ("3")) = 0, "3 is below four");
      Assert (Gb.Goldbach_Pairs (V ("3")).Is_Empty, "no pair below four");
      Assert (Pairs_Image (V ("0")) = "undef", "zero has no pair");
      Assert (Gb.Goldbach_Pair_Count (V ("6")) = 1, "6 = 3 + 3");
      Assert (Pairs_Image (V ("6")) = "3", "pair of 6");
      Assert (Gb.Goldbach_Pair_Count (V ("98")) = 3, "98 has three pairs");
      Assert (Pairs_Image (V ("98")) = "19 31 37", "pairs of 98");
      --  The pairs list agrees with the count for every N below 200.
      for K in 0 .. 199 loop
         declare
            N : constant BI.Big_Integer := BI.To_Big_Integer (K);
         begin
            Assert
              (BI.To_Big_Integer (Integer (Gb.Goldbach_Pairs (N).Length))
                 = Gb.Goldbach_Pair_Count (N),
               "count equals the number of pairs");
         end;
      end loop;
      --  An odd N above 64 bits needs one primality test only.
      Assert (Gb.Goldbach_Pair_Count (V ("1267650600228229401496703205655"))
                = 1, "2**100 + 279 is two plus a prime");
      Assert (Gb.Supported (V ("1267650600228229401496703205377")),
              "odd N above 64 bits is supported");
      --  Contracts: negative N, and even N above 64 bits.
      Assert (not Gb.Supported (V ("-4")), "negative is not supported");
      Assert (not Gb.Supported (V ("18446744073709551616")),
              "even 2**64 is not supported");
      Assert (Gb.Supported (V ("18446744073709551614")),
              "even 2**64 - 2 is supported");
      Assert (Count_Violates ("-4"), "negative N violates Pre");
      Assert (Count_Violates ("36893488147419103232"),
              "even N above 64 bits violates Pre");
      Assert (Pairs_Violate ("-2"), "negative N violates Pre for the pairs");
   end Edges;

   overriding function Name (T : Goldbach_Case) return AUnit.Message_String
   is (AUnit.Format ("Big goldbach"));

   overriding procedure Register_Tests (T : in out Goldbach_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Goldbach_Case));
      return Result;
   end Suite;
end Compat_Big_Goldbach;
