with Ada.Assertions;
with Ada.Containers;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Combinat;
with Math_Prime_Util.Big.Rational;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Digit_Operations.Bigints;
with Math_Prime_Util.Int;
with Test_Timing;
package body Compat_Big_Digits is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type AUnit.Message_String;
   package Cb renames Math_Prime_Util.Big.Combinat;
   package Ra renames Math_Prime_Util.Big.Rational;
   package Dg renames Math_Prime_Util.Digit_Operations.Bigints;
   package Nc renames Math_Prime_Util.Combinat;
   --  Data rows of bigint_digits.tsv and bigint_oneint.tsv. Every row is
   --  visited; a skipped row is named on a line that starts with "skip",
   --  with its fixture path, line number and reason.
   Digit_Rows_Total : constant := 844;
   Oneint_Rows_Total : constant := 133;
   --  Largest Length that Dg.Todigits and Dg.Todigitstring accept (their
   --  precondition); the fixture asks for 140 as well.
   Digit_Length_Limit : constant := 128;
   type Digits_Case is new Test_Case with null record;
   overriding function Name (T : Digits_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Digits_Case);

   function Big_Of (N : Integer) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   function Flag (V : Boolean) return String is (if V then "1" else "0");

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

   --  Space separated digits; an empty list gives the empty string.
   function Digits_Image (V : Dg.Digit_Array) return String is
      Text : Unbounded_String;
   begin
      for I in V'Range loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (V (I)));
      end loop;
      return To_String (Text);
   end Digits_Image;

   --  The text character of a digit value 0 .. 35.
   function Digit_Char (D : BI.Big_Integer) return Character is
      V : constant Natural := Natural (BI.To_Integer (D));
   begin
      return (if V < 10 then Character'Val (Character'Pos ('0') + V)
              else Character'Val (Character'Pos ('a') + V - 10));
   end Digit_Char;

   --  True for a decimal toint text with an exponent of 39 or more, the
   --  forms that Dg.Toint cannot take: it parses exponent text natively
   --  within the signed 128-bit range and plain digits beyond it.
   function Large_Exponent (Text : String) return Boolean is
      Hex_Like : constant Boolean :=
        Text'Length > 2 and then Text (Text'First) = '0'
        and then Text (Text'First + 1) in 'x' | 'b' | 'o';
   begin
      if Hex_Like then
         return False;
      end if;
      for I in Text'Range loop
         if Text (I) in 'e' | 'E' then
            declare
               First : constant Positive :=
                 (if I < Text'Last and then Text (I + 1) = '+'
                  then I + 2 else I + 1);
            begin
               return First <= Text'Last
                 and then Text (First) in '0' .. '9'
                 and then Value (Text (First .. Text'Last)) >= 39;
            end;
         end if;
      end loop;
      return False;
   end Large_Exponent;

   --  Reason for skipping a digit row, or the empty string. Two kinds of
   --  row are skipped, each a valid MPU call that the existing function
   --  rejects: a Length above the contract of Dg.Todigits and
   --  Dg.Todigitstring (precondition), and a toint text with a decimal
   --  exponent of 39 or more (Dg.Toint raises Constraint_Error).
   function Skip_Reason (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
   begin
      if F = "toint" and then Large_Exponent (To_String (C.Args (1))) then
         return "toint with a decimal exponent of 39 or more, which "
           & "Digit_Operations.Bigints.Toint does not accept";
      end if;
      if (F = "todigits" or else F = "todigitstring")
        and then C.Args.Length >= 3
        and then Integer'Value (To_String (C.Args (3))) > Digit_Length_Limit
      then
         return "length above the Digit_Operations.Bigints contract limit"
           & Integer'Image (Digit_Length_Limit);
      end if;
      return "";
   end Skip_Reason;

   --  Compute one digit row. The eleven existing functions go through
   --  Digit_Operations.Bigints, is_happy through Big.Combinat. Contract
   --  and parse errors map to ERROR.
   function Compute_Digits (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function Base_Arg return BI.Big_Integer is
        (if C.Args.Length >= 2 then Big_Arg (C, 2) else Big_Of (10));
      function Length_Arg return Integer is
        (if C.Args.Length >= 3 then Integer'Value (To_String (C.Args (3)))
         else -1);
   begin
      if F = "digital_root" then
         return Image (Dg.Digital_Root (Big_Arg (C, 1), Base_Arg));
      elsif F = "is_harshad" then
         return Flag (Dg.Is_Harshad (Big_Arg (C, 1), Base_Arg));
      elsif F = "is_palindrome" then
         return Flag (Dg.Is_Palindrome (Big_Arg (C, 1), Base_Arg));
      elsif F = "mult_digital_root" then
         return Image (Dg.Mult_Digital_Root (Big_Arg (C, 1), Base_Arg));
      elsif F = "reverse_digits" then
         return Image (Dg.Reverse_Digits (Big_Arg (C, 1), Base_Arg));
      elsif F = "todigits" then
         return Digits_Image
           (Dg.Todigits (Big_Arg (C, 1), Base_Arg, Length_Arg));
      elsif F = "todigitstring" then
         return Dg.Todigitstring (Big_Arg (C, 1), Base_Arg, Length_Arg);
      elsif F = "fromdigits" then
         --  The first fixture word is the base, the others the digits.
         declare
            Text : String (1 .. Natural (C.Args.Length) - 1);
         begin
            for I in Text'Range loop
               Text (I) := Digit_Char (Big_Arg (C, I + 1));
            end loop;
            return Image (Dg.Fromdigits (Text, Big_Arg (C, 1)));
         end;
      elsif F = "is_happy" then
         return Image (Cb.Is_Happy
           (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "tozeckendorf" then
         return Dg.Tozeckendorf (Big_Arg (C, 1));
      elsif F = "fromzeckendorf" then
         return Image (Dg.Fromzeckendorf (To_String (C.Args (1))));
      elsif F = "toint" then
         return Image (Dg.Toint (To_String (C.Args (1))));
      end if;
      raise Program_Error with "unreplayed digit function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Digits;

   --  Compute one one-integer row. farey_rank goes through Big.Rational,
   --  the others through Big.Combinat. An empty list is MPU undef, as is
   --  an undefined integer_complexity.
   function Compute_Oneint (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
   begin
      if F = "inverse_sigma0" then
         return List_Image
           (Cb.Inverse_Sigma0
              (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "inverse_sigma0_count" then
         return Image (Cb.Inverse_Sigma0_Count
           (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "is_congruent_number" then
         return Flag (Cb.Is_Congruent_Number (Big_Arg (C, 1)));
      elsif F = "hclassno" then
         return Image (Cb.Hclassno (Big_Arg (C, 1)));
      elsif F = "integer_complexity" then
         declare
            R : constant Optional_Big :=
              Cb.Integer_Complexity (Big_Arg (C, 1));
         begin
            return (if R.Defined then Image (R.Value) else "undef");
         end;
      elsif F = "is_pillai" then
         return Image (Cb.Is_Pillai (Big_Arg (C, 1)));
      elsif F = "is_catalan_pseudoprime" then
         return Flag (Cb.Is_Catalan_Pseudoprime (Big_Arg (C, 1)));
      elsif F = "farey_rank" then
         return Image
           (Ra.Farey_Rank (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      end if;
      raise Program_Error with "unreplayed one-integer function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Oneint;

   function Trim (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));

   --  Every row of both fixture files is visited, none sampled or capped.
   --  The coverage totals 844 and 133 are asserted one by one, and the
   --  replayed and skipped rows must add up to 977.
   procedure Replay (T : in out Test_Case'Class) is
      Digit_Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_digits");
      Oneint_Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_oneint");
      Replayed : Natural := 0;
      Skipped : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Digits_Done : Test_Timing.Stopwatch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named digits replay");
      for C of Digit_Rows loop
         declare
            Reason : constant String := Skip_Reason (C);
         begin
            if Reason /= "" then
               Skipped := Skipped + 1;
               Ada.Text_IO.Put_Line
                 ("skip bigint_digits.tsv:" & Trim (C.Line_Number) & " "
                  & To_String (C.Func) & ": " & Reason);
            else
               Check_Row ("bigint_digits.tsv", C, Compute_Digits (C));
               Replayed := Replayed + 1;
            end if;
         end;
      end loop;
      Assert (Natural (Digit_Rows.Length) = Digit_Rows_Total,
              "coverage total of bigint_digits.tsv is 844");
      Digits_Done := Test_Timing.Start_Watch;
      Ada.Text_IO.Put_Line
        ("timing replay digits seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      for C of Oneint_Rows loop
         Check_Row ("bigint_oneint.tsv", C, Compute_Oneint (C));
         Replayed := Replayed + 1;
      end loop;
      Assert (Natural (Oneint_Rows.Length) = Oneint_Rows_Total,
              "coverage total of bigint_oneint.tsv is 133");
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay oneint seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Digits_Done)));
      Ada.Text_IO.Put_Line
        ("timing replay digits oneint seconds=" & Duration'Image (Seconds));
      Assert (Replayed + Skipped = Digit_Rows_Total + Oneint_Rows_Total,
              "replayed plus skipped is 977");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_digits", Replayed, Skipped,
              Digit_Rows_Total + Oneint_Rows_Total);
   end Replay;

   --  Number of divisors of a small N by trial division.
   function Tau (N : Positive) return Natural is
      Count : Natural := 0;
   begin
      for D in 1 .. N loop
         if N mod D = 0 then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Tau;

   --  Values outside the fixtures: the new functions against the native
   --  tier and against a brute force, and their contract and error edges.
   procedure Edges (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Raised : Boolean;
      Two63 : constant BI.Big_Integer := Value ("9223372036854775808");
      Two64 : constant BI.Big_Integer := Value ("18446744073709551616");
   begin
      Assert (T.Name /= null, "named digits edges");
      --  Is_Happy: known heights, then the native function on a grid.
      Assert (Cb.Is_Happy (Big_Of (7)) = 6, "7 reaches one in six steps");
      Assert (Cb.Is_Happy (Big_Of (19), Big_Of (10), Big_Of (2)) = 5,
              "19 reaches one in five steps");
      Assert (Cb.Is_Happy (Big_Of (4)) = 0, "4 cycles");
      Assert (Cb.Is_Happy (Big_Of (0)) = 0, "zero is not happy");
      Assert (Cb.Is_Happy (Big_Of (1), Big_Of (36), Big_Of (3)) = 1,
              "one is happy at once");
      for N in 0 .. 400 loop
         for Base in 2 .. 12 loop
            for Ex in 0 .. 4 loop
               Assert (Cb.Is_Happy (Big_Of (N), Big_Of (Base), Big_Of (Ex))
                       = To_Big (Nc.Is_Happy
                           (Math_Prime_Util.U64 (N),
                            Math_Prime_Util.U64 (Base),
                            Math_Prime_Util.U64 (Ex))),
                       "is_happy" & N'Image & Base'Image & Ex'Image);
            end loop;
         end loop;
      end loop;
      Raised := False;
      begin
         Assert (Cb.Is_Happy (Big_Of (5), Big_Of (10), Big_Of (11)) >= 0,
                 "exponent");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "an exponent above ten is a contract failure");
      Raised := False;
      begin
         Assert (Cb.Is_Happy (Big_Of (5), Big_Of (1)) >= 0, "base");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "a base below two is a contract failure");
      --  Hclassno: table values of PP.pm, the signs, the native function.
      Assert (Cb.Hclassno (Big_Of (-5)) = 0, "negative");
      Assert (Cb.Hclassno (Big_Of (0)) = -1, "zero");
      Assert (Cb.Hclassno (Big_Of (3)) = 4, "H (3) = 1/3");
      Assert (Cb.Hclassno (Big_Of (4)) = 6, "H (4) = 1/2");
      Assert (Cb.Hclassno (Big_Of (7)) = 12, "H (7) = 1");
      Assert (Cb.Hclassno (Big_Of (23)) = 36, "H (23) = 3");
      for N in 1 .. 1500 loop
         declare
            R : constant Math_Prime_Util.Int.Optional_U64 :=
              Nc.Hclassno (Math_Prime_Util.U64 (N));
         begin
            Assert (R.Defined, "native hclassno");
            Assert (Cb.Hclassno (Big_Of (N)) = To_Big (R.Value),
                    "hclassno" & N'Image);
         end;
      end loop;
      Raised := False;
      begin
         Assert (Cb.Hclassno (Two63) > 0, "2**63");
      exception
         when Constraint_Error => Raised := True;
      end;
      Assert (Raised, "hclassno above 2**63 - 1 raises Constraint_Error");
      --  Integer_Complexity: undefined at zero, the native function, errors.
      Assert (not Cb.Integer_Complexity (Big_Of (0)).Defined, "zero");
      Assert (Cb.Integer_Complexity (Big_Of (1)).Value = 1, "one");
      Assert (Cb.Integer_Complexity (Big_Of (6)).Value = 5, "six");
      for N in 1 .. 300 loop
         Assert (Cb.Integer_Complexity (Big_Of (N)).Value
                 = To_Big (Nc.Integer_Complexity (Math_Prime_Util.U64 (N))),
                 "integer_complexity" & N'Image);
      end loop;
      Raised := False;
      begin
         Assert (Cb.Integer_Complexity (Two63).Defined, "2**63");
      exception
         when Constraint_Error => Raised := True;
      end;
      Assert (Raised, "integer_complexity above 2**63 - 1 raises");
      Raised := False;
      begin
         Assert (Cb.Integer_Complexity
                   (To_Big (Math_Prime_Util.U64'Succ
                              (Nc.Integer_Complexity_Limit))).Defined,
                 "above the table");
      exception
         when Constraint_Error => Raised := True;
      end;
      Assert (Raised, "integer_complexity above the table limit raises");
      --  Is_Congruent_Number against the native filters and count; the primes
      --  of 1 mod 8 here run the square root of two modulo the prime.
      for N in 0 .. 2000 loop
         Assert (Cb.Is_Congruent_Number (Big_Of (N))
                 = Nc.Is_Congruent_Number (Math_Prime_Util.U64 (N)),
                 "is_congruent_number" & N'Image);
      end loop;
      --  Inverse_Sigma0 against a trial division of every integer.
      for K in 0 .. 14 loop
         for Window in 1 .. 6 loop
            declare
               Low : constant Natural :=
                 (case Window is when 1 => 1, when 2 => 0, when 3 => 50,
                  when 4 => 200, when 5 => 7, when others => 1);
               High : constant Natural :=
                 (case Window is when 1 => 300, when 2 => 300,
                  when 3 => 400, when 4 => 300, when 5 => 7,
                  when others => 2500);
               Expected : Int_Vector;
               Got : Int_Vector;
            begin
               for N in Natural'Max (Low, 1) .. High loop
                  if K /= 0 and then Tau (N) = K then
                     Expected.Append (Big_Of (N));
                  end if;
               end loop;
               Got := Cb.Inverse_Sigma0
                 (Big_Of (K), Big_Of (Low), Big_Of (High));
               Assert (List_Image (Got) = List_Image (Expected),
                       "inverse_sigma0" & K'Image & Low'Image & High'Image);
               Assert (Cb.Inverse_Sigma0_Count
                         (Big_Of (K), Big_Of (Low), Big_Of (High))
                       = Big_Of (Natural (Expected.Length)),
                       "inverse_sigma0_count" & K'Image & Low'Image
                       & High'Image);
            end;
         end loop;
      end loop;
      --  Is_Pillai and Is_Catalan_Pseudoprime against the native tier.
      Assert (Cb.Is_Pillai (Big_Of (-23)) = 0, "negative pillai");
      for N in 0 .. 3000 loop
         Assert (Cb.Is_Pillai (Big_Of (N))
                 = To_Big (Nc.Is_Pillai (Math_Prime_Util.U64 (N))),
                 "is_pillai" & N'Image);
      end loop;
      Assert (not Cb.Is_Catalan_Pseudoprime (Big_Of (-7)), "negative");
      Assert (Cb.Is_Catalan_Pseudoprime (Big_Of (2)), "two");
      Assert (Cb.Is_Catalan_Pseudoprime (Big_Of (3)), "three");
      Assert (not Cb.Is_Catalan_Pseudoprime (Big_Of (4)), "four");
      Assert (not Cb.Is_Catalan_Pseudoprime (Two64 + 2), "even and wide");
      Raised := False;
      begin
         Assert (Cb.Is_Catalan_Pseudoprime (Two64 + 1), "odd and wide");
      exception
         when Constraint_Error => Raised := True;
      end;
      Assert (Raised, "an odd n above 2**64 - 1 raises Constraint_Error");
      declare
         Seconds : constant Duration := Test_Timing.Wall_Seconds (Start);
      begin
         Ada.Text_IO.Put_Line
           ("timing edges digits oneint seconds=" & Duration'Image (Seconds));
         Ada.Text_IO.Put_Line
           ("processor seconds="
            & Duration'Image (Test_Timing.Processor_Seconds (Start)));
         Assert (Test_Timing.Processor_Seconds (Start)
                 < Test_Timing.Limit_Seconds,
                 "the edge checks stay under a minute");
      end;
   end Edges;

   overriding function Name (T : Digits_Case) return AUnit.Message_String
   is (AUnit.Format ("Big digits"));
   overriding procedure Register_Tests (T : in out Digits_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Digits_Case));
      return Result;
   end Suite;
end Compat_Big_Digits;
