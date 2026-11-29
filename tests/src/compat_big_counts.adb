with Ada.Assertions;
with Ada.Strings;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Count;
with Test_Timing;
package body Compat_Big_Counts is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Cn renames Math_Prime_Util.Big.Counts;
   --  Data rows of bigint_counts.tsv, all replayed, none skipped: the
   --  Math::BigFloat 40-digit noise and the 15-digit double of PP.pm are
   --  reproduced by the private fixed-point and double code.
   Expected_Rows : constant := 251;
   --  The prime_count_approx rows with X of 100 digits and more (10**99 up
   --  to 10**300), where the working scale grows past 100 decimal places.
   Expected_Wide_Rows : constant := 12;
   type Counts_Case is new Test_Case with null record;
   overriding function Name (T : Counts_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Counts_Case);
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "is_polygonal" then
         declare
            K : constant BI.Big_Integer := Big_Arg (C, 2);
            Root : BI.Big_Integer;
            Found : constant Boolean := Cn.Is_Polygonal (A, K, Root);
         begin
            Assert (Found = Cn.Is_Polygonal (A, K), "root Boolean");
            Assert (not Found or else
                    ((K - 2) * Root * Root - (K - 4) * Root) / 2 = A,
                    "polygonal root reconstructs N");
         end;
         return (if Cn.Is_Polygonal (A, Big_Arg (C, 2)) then "1" else "0");
      elsif F = "nth_prime" then
         return Optional_Image (Cn.Nth_Prime (A));
      elsif F = "nth_prime_approx" then
         return Optional_Image (Cn.Nth_Prime_Approx (A));
      elsif F = "nth_prime_lower" then
         return Optional_Image (Cn.Nth_Prime_Lower (A));
      elsif F = "nth_prime_upper" then
         return Optional_Image (Cn.Nth_Prime_Upper (A));
      elsif F = "prime_count_approx" then
         return Image (Cn.Prime_Count_Approx (A));
      elsif F = "prime_count_lower" then
         return Image (Cn.Prime_Count_Lower (A));
      elsif F = "prime_count_upper" then
         return Image (Cn.Prime_Count_Upper (A));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 251 rows is replayed and
   --  compared with its oracle, and the whole replay is timed. Each
   --  prime_count_approx row from 10**99 up (100 digits) is timed alone: the
   --  design budget is 10 seconds a call (a comment and a printed measure);
   --  the assertion is only the 60-second guard against a hang.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_counts");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Wide : Natural := 0;
      Wide_Bounds : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named counts replay");
      for I in Rows.First_Index .. Rows.Last_Index loop
         declare
            C : constant Fixture_Support.Case_Record := Rows.Element (I);
            Digit_Total : constant Natural := Length (C.Args.Element (1));
            Call_Start : Test_Timing.Stopwatch;
            Call_Seconds : Duration;
            Actual : Unbounded_String;
         begin
            if To_String (C.Func) = "prime_count_approx"
              and then Digit_Total >= 100
            then
               Call_Start := Test_Timing.Start_Watch;
               Actual := To_Unbounded_String (Compute (C));
               Call_Seconds := Test_Timing.Wall_Seconds (Call_Start);
               Ada.Text_IO.Put_Line
                  ("timing prime_count_approx digits="
                  & Natural'Image (Digit_Total)
                  & " seconds=" & Duration'Image (Call_Seconds));
               Check_Row ("bigint_counts.tsv", C, To_String (Actual));
               Ada.Text_IO.Put_Line
                 ("processor seconds="
                  & Duration'Image
                      (Test_Timing.Processor_Seconds (Call_Start)));
               Assert (Test_Timing.Processor_Seconds (Call_Start)
                       < Test_Timing.Limit_Seconds,
                       "one wide approx call stays under a minute");
               Wide := Wide + 1;
            elsif Digit_Total >= 100 and then
              (To_String (C.Func) = "prime_count_lower" or else
               To_String (C.Func) = "prime_count_upper")
            then
               Call_Start := Test_Timing.Start_Watch;
               Actual := To_Unbounded_String (Compute (C));
               Call_Seconds := Test_Timing.Wall_Seconds (Call_Start);
               Check_Row ("bigint_counts.tsv", C, To_String (Actual));
               Ada.Text_IO.Put_Line
                 ("timing " & To_String (C.Func) & " digits="
                  & Natural'Image (Digit_Total)
                  & " seconds=" & Duration'Image (Call_Seconds));
               Ada.Text_IO.Put_Line
                 ("processor seconds="
                  & Duration'Image
                      (Test_Timing.Processor_Seconds (Call_Start)));
               Assert (Test_Timing.Processor_Seconds (Call_Start)
                       < Test_Timing.Limit_Seconds,
                       "one wide bound call stays under a minute");
               Wide_Bounds := Wide_Bounds + 1;
            else
               Check_Row ("bigint_counts.tsv", C, Compute (C));
            end if;
         end;
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_counts.tsv are selected");
      Assert (Wide = Expected_Wide_Rows,
              "all prime_count_approx rows from 10**99 up are timed");
      Assert (Wide_Bounds = 8,
              "all wide lower and upper fixture rows are replayed");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_counts", Replayed, Skipped, Expected_Rows);
   end Replay;
   function V (Text : String) return BI.Big_Integer renames Value;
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
   procedure Edges (T : in out Test_Case'Class);
   procedure Edges (T : in out Test_Case'Class) is
      Zero : constant BI.Big_Integer := V ("0");
      Limit : constant BI.Big_Integer := V ("425656284035217743");
      Big_X : constant BI.Big_Integer :=
        V ("1000000000000000000000000000");
      type Big_Input_Array is array (Positive range <>) of BI.Big_Integer;
      Large_Inputs : constant Big_Input_Array :=
        [BI.To_Big_Integer (10) ** 26, BI.To_Big_Integer (10) ** 103,
         BI.To_Big_Integer (10) ** 120, BI.To_Big_Integer (2) ** 350,
         BI.To_Big_Integer (10) ** 200];
      function Bad_K return Boolean is
        (Cn.Is_Polygonal (V ("10"), V ("2")));
      function Bad_Count return Boolean is
        (Cn.Prime_Count_Lower (V ("-1")) < 0);
      function Bad_Index return Boolean is
        (Cn.Nth_Prime_Upper (V ("-1")).Defined);
      function Past_Chain return Boolean is
        (Cn.Nth_Prime
           (Limit + BI.To_Big_Integer (Cn.Nth_Prime_Chain_Limit + 1)).Defined);
   begin
      Assert (T.Name /= null, "named counts edges");
      --  Large bounds must bracket the approximation.
      for X of Large_Inputs loop
         declare
            Lower_Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
            Lower : constant BI.Big_Integer := Cn.Prime_Count_Lower (X);
            Lower_Seconds : constant Duration :=
              Test_Timing.Processor_Seconds (Lower_Start);
            Approx_Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
            Approx : constant BI.Big_Integer := Cn.Prime_Count_Approx (X);
            Approx_Seconds : constant Duration :=
              Test_Timing.Processor_Seconds (Approx_Start);
            Upper_Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
            Upper : constant BI.Big_Integer := Cn.Prime_Count_Upper (X);
            Upper_Seconds : constant Duration :=
              Test_Timing.Processor_Seconds (Upper_Start);
         begin
            Ada.Text_IO.Put_Line
              ("timing prime_count_lower processor seconds="
               & Duration'Image (Lower_Seconds));
            Ada.Text_IO.Put_Line
              ("timing prime_count_approx processor seconds="
               & Duration'Image (Approx_Seconds));
            Ada.Text_IO.Put_Line
              ("timing prime_count_upper processor seconds="
               & Duration'Image (Upper_Seconds));
            Assert (Lower_Seconds < Test_Timing.Limit_Seconds and then
                    Approx_Seconds < Test_Timing.Limit_Seconds and then
                    Upper_Seconds < Test_Timing.Limit_Seconds,
                    "wide prime count calls stay under one minute");
            Assert (Lower <= Approx, "lower count brackets approximation");
            Assert (Approx <= Upper, "upper count brackets approximation");
         end;
      end loop;
      --  is_polygonal: small, signed and degenerate arguments.
      Assert (not Cn.Is_Polygonal (V ("-5"), V ("3")), "negative is false");
      Assert (Cn.Is_Polygonal (V ("0"), V ("3")), "0 is polygonal");
      Assert (Cn.Is_Polygonal (V ("1"), V ("7")), "1 is polygonal");
      Assert (Cn.Is_Polygonal (V ("6"), V ("3")), "6 is triangular");
      Assert (not Cn.Is_Polygonal (V ("7"), V ("3")), "7 is not");
      Assert (Cn.Is_Polygonal (V ("16"), V ("4")), "16 is a square");
      Assert (Cn.Is_Polygonal (V ("12"), V ("5")), "12 is pentagonal");
      Assert (Raises_Contract (Bad_K'Access), "k below 3 fails");
      --  Undefined and error cases.
      Assert (not Cn.Nth_Prime (Zero).Defined, "nth_prime 0 undefined");
      Assert (not Cn.Nth_Prime_Lower (Zero).Defined, "lower 0 undefined");
      Assert (not Cn.Nth_Prime_Upper (Zero).Defined, "upper 0 undefined");
      Assert (not Cn.Nth_Prime_Approx (Zero).Defined, "approx 0 undefined");
      Assert (Raises_Contract (Bad_Count'Access), "negative count fails");
      Assert (Raises_Contract (Bad_Index'Access), "negative index fails");
      Assert (Raises_Contract (Past_Chain'Access), "past the chain fails");
      --  Native range: the native results, widened.
      Assert (Cn.Nth_Prime (V ("1")).Value = 2, "first prime");
      Assert (Cn.Nth_Prime (V ("100")).Value = 541, "hundredth prime");
      Assert (Cn.Prime_Count_Lower (V ("18446744073709551615"))
              = To_Big (Math_Prime_Util.Count.Prime_Count_Lower
                          (Math_Prime_Util.U64'Last)),
              "native lower at 2**64 - 1");
      Assert (Cn.Prime_Count_Upper (V ("1000"))
              = To_Big (Math_Prime_Util.Count.Prime_Count_Upper (1000)),
              "native upper at 1000");
      --  The next_prime chain starts at the largest 64-bit prime.
      Assert (Cn.Nth_Prime (Limit).Value = V ("18446744073709551557"),
              "last native prime");
      Assert (Cn.Nth_Prime (Limit + 1).Value = V ("18446744073709551629"),
              "first prime above 2**64");
      --  Large arguments: the bounds enclose the estimate.
      Assert (Cn.Prime_Count_Lower (Big_X) <= Cn.Prime_Count_Approx (Big_X)
              and then Cn.Prime_Count_Approx (Big_X)
                       <= Cn.Prime_Count_Upper (Big_X),
              "count bounds enclose the estimate");
      Assert (Cn.Nth_Prime_Lower (Big_X).Value
              <= Cn.Nth_Prime_Approx (Big_X).Value
              and then Cn.Nth_Prime_Approx (Big_X).Value
                       <= Cn.Nth_Prime_Upper (Big_X).Value,
              "nth bounds enclose the estimate");
   end Edges;
   overriding function Name (T : Counts_Case) return AUnit.Message_String
   is (AUnit.Format ("Big counts"));
   overriding procedure Register_Tests (T : in out Counts_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Counts_Case));
      return Result;
   end Suite;
end Compat_Big_Counts;
