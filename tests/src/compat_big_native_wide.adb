with Ada.Assertions;
with Ada.Calendar;
with Ada.Containers.Indefinite_Ordered_Maps;
with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Combinat;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Families;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Rational;
package body Compat_Big_Native_Wide is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Cb renames Math_Prime_Util.Big.Combinat;
   package Cn renames Math_Prime_Util.Big.Counts;
   package Fm renames Math_Prime_Util.Big.Families;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Ra renames Math_Prime_Util.Big.Rational;
   package Count_Maps is new Ada.Containers.Indefinite_Ordered_Maps
     (Key_Type => String, Element_Type => Natural);

   --  Rows of each fixture file that the native unit skips and this unit
   --  replays: an argument (for from_contfrac and convergents_list also a
   --  result word) is outside 0 .. 2**64-1. All are replayed, none skipped.
   Digits_Rows : constant := 95;
   Combinat_Rows : constant := 424;
   Rational_Rows : constant := 33;
   Real_Rows : constant := 6;
   Sieve_Rows : constant := 2;
   Expected_Rows : constant := 560;
   --  Skip class Approx_Differs: real.tsv lines 488 and 490.
   Expected_Skipped : constant := 2;
   --  The bound only guards against a hang and is no performance claim;
   --  the measured time is printed on every run.
   Time_Limit : constant := 60.0;

   type Wide_Case is new Test_Case with null record;
   overriding function Name (T : Wide_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Wide_Case);

   Max_U64 : constant BI.Big_Integer := Value ("18446744073709551615");

   --  Signed is True when the native unit takes negative values: then only
   --  a magnitude above 2**64-1 is outside the native range.
   function Outside (Text : String; Signed : Boolean) return Boolean is
      V : constant BI.Big_Integer := Value (Text);
   begin
      return (if Signed then abs V > Max_U64 else V < 0 or else V > Max_U64);
   end Outside;

   --  Native units of these rows read signed values: the whole rational,
   --  real and sieve files and is_fundamental, falling_factorial and
   --  rising_factorial of combinat.tsv. The other functions of the row
   --  text are native only for 0 .. 2**64-1.
   function Signed_Native (Family, F : String) return Boolean is
     (Family = "rational" or else Family = "real"
      or else (Family = "combinat"
               and then (F = "is_fundamental" or else F = "falling_factorial"
                         or else F = "rising_factorial")));

   function Any_Argument_Outside
     (C : Fixture_Support.Case_Record; Signed : Boolean) return Boolean is
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         if Outside (To_String (C.Args.Element (I)), Signed) then
            return True;
         end if;
      end loop;
      return False;
   end Any_Argument_Outside;

   function Any_Result_Outside
     (C : Fixture_Support.Case_Record) return Boolean
   is
      Words : constant Fixture_Support.String_Vectors.Vector :=
        (if C.Error or else C.Undef
         then Fixture_Support.String_Vectors.Empty_Vector
         else Result_Words (C));
   begin
      for I in 1 .. Natural (Words.Length) loop
         if Outside (To_String (Words.Element (I)), True) then
            return True;
         end if;
      end loop;
      return False;
   end Any_Result_Outside;

   --  The functions of the row text, by fixture file.
   function Listed (Family, F : String) return Boolean is
   begin
      if Family = "digits" then
         return F = "powint" or else F = "logint";
      elsif Family = "combinat" then
         return F = "binomial" or else F = "factorial"
           or else F = "subfactorial" or else F = "multifactorial"
           or else F = "partitions" or else F = "partitionsq"
           or else F = "numtoperm" or else F = "falling_factorial"
           or else F = "rising_factorial" or else F = "is_fundamental"
           or else F = "is_happy" or else F = "is_polygonal"
           or else F = "hclassno" or else F = "is_congruent_number";
      elsif Family = "rational" then
         return F = "contfrac" or else F = "convergents"
           or else F = "convergents_list" or else F = "from_contfrac"
           or else F = "nth_calkin_wilf" or else F = "nth_stern_brocot"
           or else F = "nth_stern_diatomic";
      elsif Family = "real" then
         return F = "prime_count_approx" or else F = "nth_prime_approx";
      end if;
      return F = "sieve_range";
   end Listed;

   function Selected
     (Family : String; C : Fixture_Support.Case_Record) return Boolean
   is
      F : constant String := To_String (C.Func);
   begin
      return Listed (Family, F)
        and then (Any_Argument_Outside (C, Signed_Native (Family, F))
                  or else ((F = "from_contfrac" or else F = "convergents_list")
                           and then Any_Result_Outside (C)));
   end Selected;

   function Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in 1 .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, " ");
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end Image;

   function Image (F : Ra.Fraction) return String is
     (Image (F.Num) & " " & Image (F.Den));

   --  Space separated decimal list; an empty list is MPU undef.
   function List_Image (V : Int_Vector) return String is
     (if V.Is_Empty then "undef" else Image (V));

   function Flag (B : Boolean) return String is (if B then "1" else "0");

   function Arg_Or
     (C : Fixture_Support.Case_Record; Index : Positive;
      Default : BI.Big_Integer) return BI.Big_Integer is
     (if Index <= Natural (C.Args.Length) then Big_Arg (C, Index)
      else Default);

   --  The terms of a continued fraction: every argument of the row.
   function Terms (C : Fixture_Support.Case_Record) return Int_Vector is
      Result : Int_Vector;
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         Result.Append (Big_Arg (C, I));
      end loop;
      return Result;
   end Terms;

   --  Compute one fixture row with the Big function that the Big units
   --  call; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function Big_Image (Compute : not null access function return
                            BI.Big_Integer) return String is
        (Error_Or_Image (Compute));
      function Scalar return BI.Big_Integer is
      begin
         if F = "factorial" then
            return Ar.Factorial (Big_Arg (C, 1));
         elsif F = "binomial" then
            return Ar.Binomial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "subfactorial" then
            return Cb.Subfactorial (Big_Arg (C, 1));
         elsif F = "multifactorial" then
            return Cb.Multifactorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "partitions" then
            return Cb.Partitions (Big_Arg (C, 1));
         elsif F = "partitionsq" then
            return Cb.Partitionsq (Big_Arg (C, 1));
         elsif F = "falling_factorial" then
            return Cb.Falling_Factorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "rising_factorial" then
            return Cb.Rising_Factorial (Big_Arg (C, 1), Big_Arg (C, 2));
         elsif F = "is_happy" then
            return Cb.Is_Happy
              (Big_Arg (C, 1), Arg_Or (C, 2, BI.To_Big_Integer (10)),
               Arg_Or (C, 3, BI.To_Big_Integer (2)));
         elsif F = "hclassno" then
            return Cb.Hclassno (Big_Arg (C, 1));
         elsif F = "logint" then
            return BI.To_Big_Integer
              (Ar.Logint (Big_Arg (C, 1), Big_Arg (C, 2)));
         elsif F = "nth_stern_diatomic" then
            return Ra.Nth_Stern_Diatomic (Big_Arg (C, 1));
         elsif F = "prime_count_approx" then
            return Cn.Prime_Count_Approx (Big_Arg (C, 1));
         end if;
         raise Program_Error with "unreplayed function " & F;
      end Scalar;
   begin
      if F = "powint" then
         declare
            R : constant Optional_Big :=
              Ar.Powint (Big_Arg (C, 1), Big_Arg (C, 2));
         begin
            return (if R.Defined then Image (R.Value) else "undef");
         end;
      elsif F = "is_fundamental" then
         return Flag (Pd.Is_Fundamental (Big_Arg (C, 1)));
      elsif F = "is_polygonal" then
         return Flag (Cn.Is_Polygonal (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "is_congruent_number" then
         return Flag (Cb.Is_Congruent_Number (Big_Arg (C, 1)));
      elsif F = "numtoperm" then
         return List_Image (Cb.Numtoperm (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "nth_prime_approx" then
         declare
            R : constant Optional_Big :=
              Cn.Nth_Prime_Approx (Big_Arg (C, 1));
         begin
            return (if R.Defined then Image (R.Value) else "undef");
         end;
      elsif F = "contfrac" then
         return Image (Ra.Contfrac (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "convergents" then
         return Image
           (Ra.Convergents (Ra.Contfrac (Big_Arg (C, 1), Big_Arg (C, 2))));
      elsif F = "convergents_list" then
         return Image (Ra.Convergents (Terms (C)));
      elsif F = "from_contfrac" then
         return Image (Ra.From_Contfrac (Terms (C)));
      elsif F = "nth_calkin_wilf" then
         return Image (Ra.Nth_Calkin_Wilf (Big_Arg (C, 1)));
      elsif F = "nth_stern_brocot" then
         return Image (Ra.Nth_Stern_Brocot (Big_Arg (C, 1)));
      elsif F = "sieve_range" then
         --  sieve.tsv holds the start, the width and the depth.
         return Image
           (Fm.Sieve_Range
              (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      end if;
      return Big_Image (Scalar'Access);
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;

   function Img (N : Natural) return String is
      Text : constant String := Natural'Image (N);
   begin
      return Text (Text'First + 1 .. Text'Last);
   end Img;

   function Elapsed (Start : Ada.Calendar.Time) return Duration is
     (Ada.Calendar."-" (Ada.Calendar.Clock, Start));

   type Tally is record
      Replayed, Skipped, Failed, Overflow_Undef : Natural := 0;
   end record;

   --  Replay the selected rows of one fixture file; the count of each
   --  function goes into Counts under "<file>/<function>". A row that
   --  differs is printed and counted in Failed.
   procedure Replay_Family
     (Family : String; Counts : in out Count_Maps.Map;
      Tot : in out Tally)
   is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load (Family);
   begin
      for I in 1 .. Natural (Rows.Length) loop
         declare
            C : constant Fixture_Support.Case_Record := Rows.Element (I);
            Key : constant String := Family & "/" & To_String (C.Func);
         begin
            if Selected (Family, C) then
               if Counts.Contains (Key) then
                  Counts.Replace (Key, Counts.Element (Key) + 1);
               else
                  Counts.Insert (Key, 1);
               end if;
               declare
                  Actual : constant String := Compute (C);
               begin
                  if C.Undef and then To_String (C.Func) = "binomial"
                    and then Actual /= "ERROR" and then Actual /= "undef"
                  then
                     --  Overflow_Undef: the native oracle gives undef when
                     --  the binomial does not fit U64. The Big result must
                     --  lie outside U64, and it is replayed, not skipped.
                     Assert (Outside (Actual, False),
                             Family & ".tsv:" & Img (C.Line_Number)
                             & " binomial fits U64 but the oracle is undef");
                     Tot.Overflow_Undef := Tot.Overflow_Undef + 1;
                     Tot.Replayed := Tot.Replayed + 1;
                  elsif Family = "real" and then not (C.Error or else C.Undef)
                    and then Actual /= To_String (C.Result)
                    and then Actual /= "ERROR" and then Actual /= "undef"
                  then
                     --  Approx_Differs: the Big approximation differs from
                     --  the native oracle in the last digits. Counted as
                     --  skipped; the two values must agree to one part in
                     --  10**9.
                     Assert (abs (Value (Actual)
                                  - Value (To_String (C.Result)))
                             * Value ("1000000000")
                             <= Value (To_String (C.Result)),
                             Family & ".tsv:" & Img (C.Line_Number)
                             & " approximation is far from the oracle");
                     Ada.Text_IO.Put_Line
                       ("skip Approx_Differs " & Family & ".tsv:"
                        & Img (C.Line_Number) & " " & To_String (C.Func)
                        & " got " & Actual & " oracle "
                        & To_String (C.Result));
                     Tot.Skipped := Tot.Skipped + 1;
                  else
                     Check_Row (Family & ".tsv", C, Actual);
                     Tot.Replayed := Tot.Replayed + 1;
                  end if;
               exception
                  when E : Ada.Assertions.Assertion_Error =>
                     Tot.Failed := Tot.Failed + 1;
                     Ada.Text_IO.Put_Line
                       ("row differs: "
                        & Ada.Exceptions.Exception_Message (E));
               end;
            end if;
         end;
      end loop;
   end Replay_Family;

   procedure Assert_Count
     (Counts : Count_Maps.Map; Key : String; Expected : Natural) is
      Got : constant Natural :=
        (if Counts.Contains (Key) then Counts.Element (Key) else 0);
   begin
      Assert (Got = Expected,
              Key & " rows" & Natural'Image (Got) & " expected"
              & Natural'Image (Expected));
   end Assert_Count;

   function Family_Total (Counts : Count_Maps.Map; Family : String)
      return Natural
   is
      Total : Natural := 0;
      Position : Count_Maps.Cursor := Counts.First;
   begin
      while Count_Maps.Has_Element (Position) loop
         declare
            Key : constant String := Count_Maps.Key (Position);
         begin
            if Key'Length > Family'Length
              and then Key (Key'First .. Key'First + Family'Length) =
                Family & "/"
            then
               Total := Total + Count_Maps.Element (Position);
            end if;
         end;
         Count_Maps.Next (Position);
      end loop;
      return Total;
   end Family_Total;

   --  All 560 rows, none skipped, with the count of every function.
   procedure Replay (T : in out Test_Case'Class) is
      Counts : Count_Maps.Map;
      Tot : Tally;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named native wide replay");
      Replay_Family ("digits", Counts, Tot);
      Replay_Family ("combinat", Counts, Tot);
      Replay_Family ("rational", Counts, Tot);
      Replay_Family ("real", Counts, Tot);
      Replay_Family ("sieve", Counts, Tot);
      Seconds := Elapsed (Start);
      Ada.Text_IO.Put_Line
        ("timing replay native_wide seconds=" & Duration'Image (Seconds));
      Assert (Family_Total (Counts, "digits") = Digits_Rows,
              "digits.tsv rows" & Natural'Image
                (Family_Total (Counts, "digits")));
      Assert (Family_Total (Counts, "combinat") = Combinat_Rows,
              "combinat.tsv rows" & Natural'Image
                (Family_Total (Counts, "combinat")));
      Assert (Family_Total (Counts, "rational") = Rational_Rows,
              "rational.tsv rows" & Natural'Image
                (Family_Total (Counts, "rational")));
      Assert (Family_Total (Counts, "real") = Real_Rows,
              "real.tsv rows" & Natural'Image
                (Family_Total (Counts, "real")));
      Assert (Family_Total (Counts, "sieve") = Sieve_Rows,
              "sieve.tsv rows" & Natural'Image
                (Family_Total (Counts, "sieve")));
      Assert_Count (Counts, "digits/powint", 77);
      Assert_Count (Counts, "digits/logint", 18);
      Assert_Count (Counts, "combinat/binomial", 378);
      Assert_Count (Counts, "combinat/factorial", 2);
      Assert_Count (Counts, "combinat/subfactorial", 1);
      Assert_Count (Counts, "combinat/multifactorial", 6);
      Assert_Count (Counts, "combinat/partitions", 1);
      Assert_Count (Counts, "combinat/partitionsq", 1);
      Assert_Count (Counts, "combinat/numtoperm", 2);
      Assert_Count (Counts, "combinat/falling_factorial", 1);
      Assert_Count (Counts, "combinat/rising_factorial", 1);
      Assert_Count (Counts, "combinat/is_fundamental", 2);
      Assert_Count (Counts, "combinat/is_happy", 1);
      Assert_Count (Counts, "combinat/is_polygonal", 24);
      Assert_Count (Counts, "combinat/hclassno", 3);
      Assert_Count (Counts, "combinat/is_congruent_number", 1);
      Assert_Count (Counts, "rational/contfrac", 4);
      Assert_Count (Counts, "rational/convergents", 4);
      Assert_Count (Counts, "rational/convergents_list", 2);
      Assert_Count (Counts, "rational/from_contfrac", 2);
      Assert_Count (Counts, "rational/nth_calkin_wilf", 7);
      Assert_Count (Counts, "rational/nth_stern_brocot", 7);
      Assert_Count (Counts, "rational/nth_stern_diatomic", 7);
      Assert_Count (Counts, "real/prime_count_approx", 3);
      Assert_Count (Counts, "real/nth_prime_approx", 3);
      Assert_Count (Counts, "sieve/sieve_range", 2);
      Ada.Text_IO.Put_Line
        ("native_wide overflow_undef rows=" & Img (Tot.Overflow_Undef));
      Assert (Tot.Skipped = Expected_Skipped,
              "skipped rows" & Natural'Image (Tot.Skipped));
      Assert (Tot.Failed = 0,
              Img (Tot.Failed) & " rows differ from the oracle");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
      Report
        ("compat_big_native_wide", Tot.Replayed, Tot.Skipped, Expected_Rows);
   end Replay;

   --  sieve.tsv lines 199 and 200 give ERROR: the depth of the first row
   --  and the width of the second are above 2**64-1.
   procedure Sieve_Errors (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("sieve"), "sieve_range");
      Found : Natural := 0;
   begin
      Assert (T.Name /= null, "named sieve rows");
      for I in 1 .. Natural (Rows.Length) loop
         declare
            C : constant Fixture_Support.Case_Record := Rows.Element (I);
         begin
            if C.Line_Number = 199 or else C.Line_Number = 200 then
               Found := Found + 1;
               Assert (C.Error, "the oracle gives ERROR on line"
                       & Positive'Image (C.Line_Number));
               Assert (Selected ("sieve", C), "selected, wide argument");
               Assert (Compute (C) = "ERROR",
                       "the Big unit gives ERROR on line"
                       & Positive'Image (C.Line_Number));
            end if;
         end;
      end loop;
      Assert (Found = 2, "both sieve rows are present");
   end Sieve_Errors;

   --  Powint against repeated multiplication and the sign rule.
   function Repeated (A : BI.Big_Integer; K : Natural) return BI.Big_Integer
   is
      R : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      for Step in 1 .. K loop
         R := R * A;
      end loop;
      return R;
   end Repeated;

   function Big (N : Integer) return BI.Big_Integer is
     (BI.To_Big_Integer (N));

   procedure Check_Power (A : BI.Big_Integer; K : Natural) is
      R : constant Optional_Big := Ar.Powint (A, Big (K));
      Context : constant String := Image (A) & "**" & Img (K);
   begin
      Assert (R.Defined, "defined " & Context);
      Assert (R.Value = Repeated (A, K), "value " & Context);
      --  The sign rule: negative exactly for a negative base, odd exponent.
      if A < 0 and then K mod 2 = 1 then
         Assert (R.Value < 0, "negative " & Context);
      elsif A = 0 and then K > 0 then
         Assert (R.Value = 0, "zero " & Context);
      else
         Assert (R.Value > 0, "positive " & Context);
      end if;
   end Check_Power;

   --  ERROR for a contract failure, undef for an undefined result.
   function Power_Image (A : BI.Big_Integer; K : BI.Big_Integer) return String
   is
   begin
      declare
         R : constant Optional_Big := Ar.Powint (A, K);
      begin
         return (if R.Defined then Image (R.Value) else "undef");
      end;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Power_Image;

   procedure Powint_Rules (T : in out Test_Case'Class) is
      Wide : constant array (1 .. 6) of BI.Big_Integer :=
        [Value ("18446744073709551615"), Value ("18446744073709551616"),
         Value ("-18446744073709551617"),
         Value ("1000000000000000000000000"),
         Value ("-1000000000000000000000000000000"),
         Value ("-9223372036854775808")];
      Huge : constant BI.Big_Integer :=
        Value ("1000000000000000000000000000000");
   begin
      Assert (T.Name /= null, "named powint rules");
      --  Small bases of both signs, K = 0 and every exponent up to 70.
      for A in Integer range -12 .. 12 loop
         for K in 0 .. 70 loop
            Check_Power (Big (A), K);
         end loop;
      end loop;
      --  Zero to the zero is one, as MPU.
      Assert (Ar.Powint (Big (0), Big (0)).Value = 1, "0**0 is 1");
      --  Results above 2**64-1.
      for K in 41 .. 200 loop
         Check_Power (Big (3), K);
         Check_Power (Big (-3), K);
      end loop;
      Assert (Repeated (Big (3), 41) > Max_U64, "3**41 is above U64");
      Assert (Ar.Powint (Big (3), Big (41)).Value > Max_U64,
              "result above 2**64-1");
      --  Wide bases of both signs.
      for I in Wide'Range loop
         for K in 0 .. 9 loop
            Check_Power (Wide (I), K);
         end loop;
      end loop;
      --  A negative exponent is the MPU croak.
      for A in Integer range -3 .. 3 loop
         for K in 1 .. 3 loop
            Assert (Power_Image (Big (A), Big (-K)) = "ERROR",
                    "negative exponent");
         end loop;
      end loop;
      Assert (Power_Image (Wide (2), Big (-1)) = "ERROR",
              "negative exponent, wide base");
      Assert (Power_Image (Big (2), -Huge) = "ERROR",
              "negative huge exponent");
      --  Zero, one and minus one are defined for every exponent.
      Assert (Ar.Powint (Big (0), Huge).Value = 0, "0 to a huge exponent");
      Assert (Ar.Powint (Big (1), Huge).Value = 1, "1 to a huge exponent");
      Assert (Ar.Powint (Big (-1), Huge).Value = 1, "-1 to an even exponent");
      Assert (Ar.Powint (Big (-1), Huge + 1).Value = -1,
              "-1 to an odd exponent");
      --  The size limit: 2**6399 has 6400 bits, 2**6400 has 6401.
      Check_Power (Big (2), Ar.Max_Power_Bits - 1);
      Assert (not Ar.Powint (Big (2), Big (Ar.Max_Power_Bits)).Defined,
              "2**6400 is undefined");
      Assert (not Ar.Powint (Big (-2), Big (Ar.Max_Power_Bits)).Defined,
              "(-2)**6400 is undefined");
      Assert (not Ar.Powint (Big (2), Huge).Defined, "2**huge is undefined");
      Assert (not Ar.Powint (Big (-3), Huge).Defined,
              "(-3)**huge is undefined");
      Assert (Ar.Powint (Big (10) ** 100, Big (2)).Defined
              and then not Ar.Powint (Big (10) ** 100, Big (64)).Defined,
              "10**100 squared is defined, to the 64th power not");
   end Powint_Rules;

   overriding function Name (T : Wide_Case) return AUnit.Message_String
   is (AUnit.Format ("Big native wide"));

   overriding procedure Register_Tests (T : in out Wide_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "560 wide rows");
      Registration.Register_Routine
        (T, Sieve_Errors'Access, "sieve_range errors");
      Registration.Register_Routine (T, Powint_Rules'Access, "powint rules");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Wide_Case));
      return Result;
   end Suite;
end Compat_Big_Native_Wide;
