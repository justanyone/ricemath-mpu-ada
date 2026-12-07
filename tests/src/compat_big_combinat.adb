with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Combinat;
with Test_Timing;
package body Compat_Big_Combinat is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Cb renames Math_Prime_Util.Big.Combinat;
   --  Data rows of bigint_combinat.tsv: all 221 are replayed, none skipped.
   --  A skip would need its fixture path, line number and reason here.
   Expected_Rows : constant := 221;
   type Combinat_Case is new Test_Case with null record;
   overriding function Name (T : Combinat_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Combinat_Case);
   function Pair_Image (F : Cb.Fraction) return String is
     (Image (F.Num) & " " & Image (F.Den));
   --  Space separated decimal list; an empty list is MPU undef.
   function List_Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in 1 .. Natural (V.Length) loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end List_Image;
   --  Parse a space separated list of integers.
   function List_Of (Text : String) return Int_Vector is
      Result : Int_Vector;
      First : Positive := Text'First;
   begin
      for I in Text'Range loop
         if Text (I) = ' ' then
            Result.Append (Value (Text (First .. I - 1)));
            First := I + 1;
         end if;
      end loop;
      Result.Append (Value (Text (First .. Text'Last)));
      return Result;
   end List_Of;
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function Scalar return BI.Big_Integer is
      begin
         if F = "bell_number" then
            return Cb.Bell_Number (Big_Arg (C, 1));
         elsif F = "catalan_number" then
            return Cb.Catalan_Number (Big_Arg (C, 1));
         elsif F = "falling_factorial" then
            return Cb.Falling_Factorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "fubini" then
            return Cb.Fubini (Big_Arg (C, 1));
         elsif F = "multifactorial" then
            return Cb.Multifactorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "partitions" then
            return Cb.Partitions (Big_Arg (C, 1));
         elsif F = "partitionsq" then
            return Cb.Partitionsq (Big_Arg (C, 1));
         elsif F = "permtonum" then
            declare
               Items : Int_Vector;
            begin
               for I in 1 .. Natural (C.Args.Length) loop
                  Items.Append (Big_Arg (C, I));
               end loop;
               return Cb.Permtonum (Items);
            end;
         elsif F = "ramanujan_tau" then
            return Cb.Ramanujan_Tau (Big_Arg (C, 1));
         elsif F = "rising_factorial" then
            return Cb.Rising_Factorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "stirling" then
            return Cb.Stirling
              (Big_Arg (C, 1), Big_Arg (C, 2),
               Cb.Stirling_Kind (BI.To_Integer (Big_Arg (C, 3))));
         elsif F = "subfactorial" then
            return Cb.Subfactorial (Big_Arg (C, 1));
         end if;
         raise Program_Error with "unreplayed function " & F;
      end Scalar;
   begin
      if F = "bernfrac" then
         return Pair_Image (Cb.Bernfrac (Big_Arg (C, 1)));
      elsif F = "harmfrac" then
         return Pair_Image (Cb.Harmfrac (Big_Arg (C, 1)));
      elsif F = "numtoperm" then
         return List_Image (Cb.Numtoperm (Big_Arg (C, 1), Big_Arg (C, 2)));
      end if;
      return Error_Or_Image (Scalar'Access);
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 221 rows is replayed
   --  and compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_combinat");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named combinat replay");
      for C of Rows loop
         Check_Row ("bigint_combinat.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_combinat.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Assert (Replayed + Skipped = Expected_Rows, "N + M = 221");
      Report ("compat_big_combinat", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  Values outside the fixtures: signs, boundaries and contract errors.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      function Bad_Bell return BI.Big_Integer is (Cb.Bell_Number (V ("-1")));
      function Bad_Multi return BI.Big_Integer is
        (Cb.Multifactorial (V ("10"), V ("0")));
      function Bad_Perm_Range return BI.Big_Integer is
        (Cb.Permtonum (List_Of ("1")));
      function Bad_Perm_Repeat return BI.Big_Integer is
        (Cb.Permtonum (List_Of ("0 0")));
      function Bad_Perm_Negative return BI.Big_Integer is
        (Cb.Permtonum (List_Of ("-1 0")));
      function Bad_Falling return BI.Big_Integer is
        (Cb.Falling_Factorial (V ("5"), V ("-1")));
      Tau_13 : constant BI.Big_Integer := Cb.Ramanujan_Tau (V ("13"));
   begin
      Assert (T.Name /= null, "named combinat edges");
      --  Factorial products with negative arguments and the binomial path.
      Assert (Cb.Falling_Factorial (V ("-3"), V ("3")) = V ("-60"),
              "(-3)(-4)(-5)");
      Assert (Cb.Rising_Factorial (V ("-3"), V ("3")) = V ("-6"),
              "(-3)(-2)(-1)");
      Assert (Cb.Falling_Factorial (V ("-1"), V ("250"))
                = Cb.Falling_Factorial (V ("250"), V ("250")),
              "binomial path above 249 terms");
      Assert (Cb.Falling_Factorial (V ("10"), V ("250")) = 0,
              "more terms than N");
      Assert (Error_Or_Image (Bad_Falling'Access) = "ERROR",
              "negative term count");
      Assert (Cb.Multifactorial (V ("10"), V ("3")) = V ("280"),
              "10 * 7 * 4 * 1");
      Assert (Error_Or_Image (Bad_Multi'Access) = "ERROR", "zero step");
      Assert (Error_Or_Image (Bad_Bell'Access) = "ERROR", "negative index");
      --  Fractions: odd Bernoulli numbers and the first harmonic number.
      Assert (Pair_Image (Cb.Bernfrac (V ("7"))) = "0 1", "B7 is zero");
      Assert (Pair_Image (Cb.Bernfrac (V ("4"))) = "-1 30", "B4");
      Assert (Pair_Image (Cb.Harmfrac (V ("3"))) = "11 6", "H3");
      --  Permutations: negative and large ranks wrap, lists round-trip.
      Assert (List_Image (Cb.Numtoperm (V ("3"), V ("-1"))) = "2 1 0",
              "rank -1 is the last permutation");
      Assert (List_Image (Cb.Numtoperm (V ("1"), V ("7"))) = "0",
              "one element");
      Assert (List_Image (Cb.Numtoperm (V ("0"), V ("5"))) = "undef",
              "no elements is undef");
      Assert (Cb.Permtonum (Cb.Numtoperm (V ("12"), V ("123456789")))
                = V ("123456789"), "round trip");
      Assert (Error_Or_Image (Bad_Perm_Range'Access) = "ERROR",
              "entry out of range");
      Assert (Error_Or_Image (Bad_Perm_Repeat'Access) = "ERROR",
              "repeated entry");
      Assert (Error_Or_Image (Bad_Perm_Negative'Access) = "ERROR",
              "negative entry");
      --  Stirling numbers of the three kinds and Lah numbers.
      Assert (Cb.Stirling (V ("5"), V ("2")) = V ("-50"), "s(5,2)");
      Assert (Cb.Stirling (V ("5"), V ("2"), 2) = V ("15"), "S(5,2)");
      Assert (Cb.Stirling (V ("5"), V ("2"), 3) = V ("240"), "L(5,2)");
      Assert (Cb.Stirling (V ("7"), V ("3"), 2) = V ("301"), "S(7,3)");
      Assert (Cb.Stirling (V ("0"), V ("0"), 3) = 1, "empty case");
      --  Small values of the counting sequences.
      Assert (Cb.Subfactorial (V ("5")) = 44, "derangements of five");
      Assert (Cb.Bell_Number (V ("10")) = 115975, "Bell 10");
      Assert (Cb.Catalan_Number (V ("5")) = 42, "Catalan 5");
      Assert (Cb.Fubini (V ("4")) = 75, "Fubini 4");
      Assert (Cb.Partitions (V ("10")) = 42, "p(10)");
      Assert (Cb.Partitionsq (V ("10")) = 10, "q(10)");
      --  Ramanujan tau: primes, prime powers and a product.
      Assert (Cb.Ramanujan_Tau (V ("-5")) = 0, "negative gives zero");
      Assert (Cb.Ramanujan_Tau (V ("3")) = 252, "tau 3");
      Assert (Cb.Ramanujan_Tau (V ("4")) = -1472, "tau 4");
      Assert (Cb.Ramanujan_Tau (V ("5")) = 4830, "tau 5");
      Assert (Cb.Ramanujan_Tau (V ("6")) = -6048, "tau 6");
      Assert (Cb.Ramanujan_Tau (V ("7")) = -16744, "tau 7");
      Assert (Cb.Ramanujan_Tau (V ("8")) = 84480, "tau 8");
      Assert (Cb.Ramanujan_Tau (V ("9")) = -113643, "tau 9");
      Assert (Cb.Ramanujan_Tau (V ("11")) = 534612, "tau 11");
      Assert (Tau_13 = -577738, "tau 13");
      Assert (Cb.Ramanujan_Tau (V ("169"))
                = Tau_13 ** 2 - V ("13") ** 11, "tau of a prime square");
   end Edges;
   overriding function Name (T : Combinat_Case)
      return AUnit.Message_String
   is (AUnit.Format ("Big combinat"));
   overriding procedure Register_Tests (T : in out Combinat_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Combinat_Case));
      return Result;
   end Suite;
end Compat_Big_Combinat;
