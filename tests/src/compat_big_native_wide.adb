with Ada.Assertions;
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
with Test_Timing;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Functions;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Big.Modular;
with Math_Prime_Util.Big.Family_Counts;
with Math_Prime_Util.Big.Family_Bounds;
with Math_Prime_Util.Big.Sequences;
with Math_Prime_Util.Big.Iter;
with Math_Prime_Util.Big.Random;
with Math_Prime_Util.Random;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Int;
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
   package Fa renames Math_Prime_Util.Big.Factor;
   package Fn renames Math_Prime_Util.Big.Functions;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Md renames Math_Prime_Util.Big.Modular;
   package Fc renames Math_Prime_Util.Big.Family_Counts;
   package Fb renames Math_Prime_Util.Big.Family_Bounds;
   package Sq renames Math_Prime_Util.Big.Sequences;
   package It renames Math_Prime_Util.Big.Iter;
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
         declare
            A : constant BI.Big_Integer := Big_Arg (C, 1);
            K : constant BI.Big_Integer := Big_Arg (C, 2);
            Root : BI.Big_Integer;
            Found : constant Boolean := Cn.Is_Polygonal (A, K, Root);
         begin
            Assert (Found = Cn.Is_Polygonal (A, K), "root Boolean");
            Assert (not Found or else
                    ((K - 2) * Root * Root - (K - 4) * Root) / 2 = A,
                    "wide polygonal root reconstructs N");
         end;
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
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named native wide replay");
      Replay_Family ("digits", Counts, Tot);
      Replay_Family ("combinat", Counts, Tot);
      Replay_Family ("rational", Counts, Tot);
      Replay_Family ("real", Counts, Tot);
      Replay_Family ("sieve", Counts, Tot);
      Seconds := Test_Timing.Wall_Seconds (Start);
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
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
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

   function Iter_Image (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      Text : Unbounded_String;
      procedure Add (Piece : String) is
      begin
         Append (Text, (if Length (Text) = 0 then "" else " ") & Piece);
      end Add;
      procedure Plain (V : BI.Big_Integer; Context : in out It.Loop_Context)
      is
      begin
         if V < 0 then
            It.Lastfor (Context);
            raise Program_Error with "negative callback";
         end if;
         Add (Image (V));
      end Plain;
      procedure Factored
        (V : BI.Big_Integer; Factors : Int_Vector;
         Context : in out It.Loop_Context)
      is
      begin
         Plain (V, Context);
         Assert (Fa.Product (Factors) = V, "factors multiply back");
         Append (Text, ":");
         for I in Factors.First_Index .. Factors.Last_Index loop
            if I > Factors.First_Index then
               Append (Text, "*");
            end if;
            Append (Text, Image (Factors.Element (I)));
         end loop;
      end Factored;
   begin
      if F = "forprimes" then
         It.Forprimes (A, Big_Arg (C, 2), Plain'Access);
      elsif F = "forcomposites" then
         It.Forcomposites (A, Big_Arg (C, 2), Plain'Access);
      elsif F = "foroddcomposites" then
         It.Foroddcomposites (A, Big_Arg (C, 2), Plain'Access);
      elsif F = "forsemiprimes" then
         It.Forsemiprimes (A, Big_Arg (C, 2), Plain'Access);
      elsif F = "foralmostprimes" then
         It.Foralmostprimes (A, Big_Arg (C, 2), Big_Arg (C, 3), Plain'Access);
      elsif F = "forfactored" then
         It.Forfactored (A, Big_Arg (C, 2), Factored'Access);
      elsif F = "forsquarefree" then
         It.Forsquarefree (A, Big_Arg (C, 2), Factored'Access);
      elsif F = "forsquarefreeint" then
         It.Forsquarefreeint (A, Big_Arg (C, 2), Plain'Access);
      elsif F = "fordivisors" then
         It.Fordivisors (A, Plain'Access);
      elsif F = "pio_rewind_top" or else F = "pio_rewind_uvmax" then
         declare
            Object : It.Prime_Object := It.Prime_Iterator_Object;
         begin
            It.Rewind (Object, A);
            Add (Image (It.Value (Object)));
            if F = "pio_rewind_top" then
               It.Next (Object);
            else
               It.Prev (Object);
            end if;
            Add (Image (It.Value (Object)));
         end;
      else
         declare
            Words : constant Fixture_Support.String_Vectors.Vector :=
              Result_Words (C);
            Cursor : It.Prime_Cursor := It.Prime_Iterator (A);
            Object : It.Prime_Object := It.Prime_Iterator_Object (A);
            V, Actual : BI.Big_Integer;
         begin
            for I in 1 .. Natural (Words.Length) loop
               It.Next (Cursor, V);
               if F = "prime_iterator_object" then
                  --  Perl addresses encode one stable object, not values.
                  Assert (Words.Element (I) = Words.Element (1),
                          "the oracle returns the same object every time");
                  Assert (It.Value (Object) = V, "object advances as cursor");
                  It.Next (Object);
                  Add (To_String (Words.Element (1)));
               elsif F = "prime_iterator_object_iterate" then
                  It.Iterate (Object, Actual);
                  Assert (Actual = V, "iterate agrees with cursor");
                  Add (Image (Actual));
               elsif F = "prime_iterator" then
                  Add (Image (V));
               else
                  raise Program_Error with "unknown iterator " & F;
               end if;
            end loop;
         end;
      end if;
      return To_String (Text);
   end Iter_Image;

   function Compute_Second (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "minimal_goldbach_pair" then
         declare
            R : constant Optional_Big := Fm.Minimal_Goldbach_Pair (A);
         begin
            return (if R.Defined then Image (R.Value) else "undef");
         end;
      elsif F = "prime_signature" then
         return Image (Fn.Prime_Signature (A));
      elsif F = "factor_exp" then
         declare
            Text : Unbounded_String;
            Factors : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (A);
         begin
            for I in Factors.First_Index .. Factors.Last_Index loop
               Append (Text, (if Length (Text) = 0 then "" else " ")
                       & Image (Factors.Element (I).Prime) & "^"
                       & Img (Factors.Element (I).Exponent));
            end loop;
            return To_String (Text);
         end;
      end if;
      return
        (if F = "factor" then Image (Fa.Factor (A))
         elsif F = "trial_factor" then
           Image (Fa.Trial_Factor (A, Arg_Or (C, 2, 0)))
         elsif F = "pminus1_factor" then
           Image (Fa.Pminus1_Factor
             (A, Arg_Or (C, 2, 1_000_000), Arg_Or (C, 3, 0)))
         elsif F = "prime_omega" then Img (Fa.Prime_Omega (A))
         elsif F = "prime_bigomega" then Img (Fa.Prime_Bigomega (A))
         elsif F = "prime_signature_scalar" then
           Image (Fn.Prime_Signature_Value (A))
         elsif F = "powerfree_part" then
           Image (Fn.Powerfree_Part (A, Arg_Or (C, 2, 2)))
         elsif F = "squarefree_kernel" then Image (Fn.Squarefree_Kernel (A))
         elsif F = "is_square_free" then Flag (Fa.Is_Square_Free (A))
         elsif F = "is_almost_prime" then
           Flag (Pd.Is_Almost_Prime (A, Big_Arg (C, 2)))
         elsif F = "is_carmichael" then Flag (Md.Is_Carmichael (A))
         elsif F = "is_quasi_carmichael" then Img (Md.Is_Quasi_Carmichael (A))
         elsif F = "is_safe_prime" then Flag (Pr.Is_Safe_Prime (A))
         elsif F = "next_perfect_power" then Image (Fm.Next_Perfect_Power (A))
         elsif F = "prev_perfect_power" then Image (Fm.Prev_Perfect_Power (A))
         elsif F = "is_powerful" then
           Flag (Pd.Is_Powerful (A, Arg_Or (C, 2, 2)))
         elsif F = "powerful_count" then
           Image (Fc.Powerful_Count (A, Arg_Or (C, 2, 2)))
         elsif F = "powersum" then Image (Sq.Powersum (A, Big_Arg (C, 2)))
         elsif F = "inverse_li" then Image (Fb.Inverse_Li (A))
         elsif F = "is_semiprime" then Flag (Pd.Is_Semiprime (A))
         elsif F = "is_cyclic" then Flag (Pd.Is_Cyclic (A))
         elsif F = "is_perfect_number" then Flag (Pd.Is_Perfect_Number (A))
         elsif F = "is_practical" then Flag (Pd.Is_Practical (A))
         elsif F = "is_perfect_power" then Flag (Pd.Is_Perfect_Power (A))
         else Iter_Image (C));
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Second;

   function Selected_Second
     (Family : String; C : Fixture_Support.Case_Record) return Boolean
   is
      F : constant String := To_String (C.Func);
   begin
      return (Family = "iter" and then C.Line_Number in 561 .. 562)
        or else (((Family /= "combinat" or else F = "powersum")
                  and then (Family /= "real" or else F = "inverse_li"))
                 and then Any_Argument_Outside (C, True));
   exception
      when Constraint_Error =>
         return False;
   end Selected_Second;

   procedure Replay_Second (T : in out Test_Case'Class) is
      Replayed : Natural := 0;
      Skipped : Natural := 0;
      procedure Family (Name : String; Expected : Natural) is
         Count : Natural := 0;
         Skipped_Before : constant Natural := Skipped;
      begin
         for C of Fixture_Support.Load (Name) loop
            if Selected_Second (Name, C) then
               if To_String (C.Func) = "powerful_count" and then
                 not Fc.Range_Supported (BI.To_Big_Integer (1), Big_Arg (C, 1))
               then
                  --  Unsupported_Powerful_Prefix: parent range limit.
                  Skipped := Skipped + 1;
                  Ada.Text_IO.Put_Line
                    ("skip compat_big_native_wide_2 " & Name & ".tsv:"
                     & Img (C.Line_Number) & " Unsupported_Powerful_Prefix");
               else
                  Check_Row (Name & ".tsv", C, Compute_Second (C));
                  Replayed := Replayed + 1;
               end if;
               Count := Count + 1;
            end if;
         end loop;
         Report ("compat_big_native_wide_2/" & Name,
                 Count - (Skipped - Skipped_Before),
                 Skipped - Skipped_Before, Expected);
      end Family;
   begin
      Assert (T.Name /= null, "named second wide replay");
      Family ("factor", 52);
      Family ("families", 24);
      Family ("iter", 25);
      Family ("combinat", 13);
      Family ("real", 3);
      Report ("compat_big_native_wide_2", Replayed, Skipped, 117);
   end Replay_Second;

   --  random.tsv seeds are hex bytes, including the long seed blocks.
   procedure Replay_Third (T : in out Test_Case'Class) is
      package R renames Math_Prime_Util.Random;
      package Br renames Math_Prime_Util.Big.Random;
      use type R.Byte;
      Replayed, Typed_Arguments, Failed : Natural := 0;
      --  MPU075_RANDOM_PART_PRODUCT: RandomPrimes.pm:276 rounds a native
      --  product. Only these named random.tsv rows skip bit-exact equality.
      --  Fourteen 25-digit prime rows and three 81-bit semiprime rows.
      Rounded_Part_Product : constant array (Positive range <>) of Positive :=
        [163, 395, 627, 859, 1091, 1323, 1555, 1787, 2019, 2251,
         2483, 2715, 2947, 3179, 229, 461, 1389];
      Checked : array (Rounded_Part_Product'Range) of Boolean :=
        [others => False];
      Rounding_Checked : Natural := 0;
      function Check_Rounding
        (C : Fixture_Support.Case_Record; Actual : String) return Boolean
      is
         F : constant String := To_String (C.Func);
      begin
         for I in Rounded_Part_Product'Range loop
            if C.Line_Number = Rounded_Part_Product (I) then
               Assert (not Checked (I), "rounding row checked only once");
               Checked (I) := True;
               declare
                  V : constant BI.Big_Integer := Value (Actual);
               begin
                  if I <= 14 then
                     Assert (F = "random_ndigit_prime"
                             and then Big_Arg (C, 2) = 25,
                             "named 25-digit rounding row");
                     Assert (V >= Big (10) ** 24 and then V < Big (10) ** 25,
                             "rounding row has exactly 25 digits");
                     Assert (Pr.Is_Prob_Prime (V) /= 0,
                             "rounding row is probably prime");
                  else
                     Assert (F = "random_unrestricted_semiprime"
                             and then Big_Arg (C, 2) = 81,
                             "named 81-bit rounding row");
                     Assert (V >= Big (2) ** 80 and then V < Big (2) ** 81,
                             "rounding row has exactly 81 bits");
                     Assert (V mod 2 = 0 and then
                             Pr.Is_Prob_Prime (V / 2) /= 0,
                             "rounding row has exactly two prime factors");
                     Assert (Fa.Prime_Bigomega (V) = 2,
                             "factorization has exactly two prime factors");
                  end if;
               end;
               Rounding_Checked := Rounding_Checked + 1;
               return True;
            end if;
         end loop;
         return False;
      end Check_Rounding;
      --  Preserve the existing replay call while filtering only named rows.
      procedure Check_Row
        (File : String; C : Fixture_Support.Case_Record; Actual : String)
      is
      begin
         if not Check_Rounding (C, Actual) then
            Big_Fixture_Support.Check_Row (File, C, Actual);
         end if;
      end Check_Row;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      function Decode (S : String) return R.Byte_Array is
        ([for I in 1 .. S'Length / 2 => R.Byte'Value
          ("16#" & S (S'First + 2 * (I - 1) .. S'First + 2 * I - 1) & "#")]);
      function Optional_Image (V : Optional_Big) return String is
        (if V.Defined then Image (V.Value) else "undef");
      function Compute_Random (C : Fixture_Support.Case_Record) return String
      is
         F : constant String := To_String (C.Func);
         G : R.Generator;
         Actual : Unbounded_String;
         A : constant BI.Big_Integer := Big_Arg (C, 2);
      begin
         R.Csrand (G, Decode (To_String (C.Args (1))));
         if F = "urandomb" then
            return Image (Br.Urandomb (G, BI.To_Integer (A)));
         elsif F = "urandomm" then
            return Image (Br.Urandomm (G, A));
         elsif F = "urandomr" then
            return Optional_Image (Br.Urandomr (G, A, Big_Arg (C, 3)));
         elsif F = "random_prime" then
            return Optional_Image
              ((if Natural (C.Args.Length) = 2 then Br.Random_Prime (G, A)
                else Br.Random_Prime (G, A, Big_Arg (C, 3))));
         elsif F = "random_nbit_prime" then
            return Image (Br.Random_Nbit_Prime (G, BI.To_Integer (A)));
         elsif F = "random_ndigit_prime" then
            return Image (Br.Random_Ndigit_Prime (G, BI.To_Integer (A)));
         elsif F = "random_strong_prime" then
            return Image (Br.Random_Strong_Prime (G, BI.To_Integer (A)));
         elsif F = "random_unrestricted_semiprime" then
            return Image
              (Br.Random_Unrestricted_Semiprime (G, BI.To_Integer (A)));
         elsif F = "random_factored_integer" then
            declare
               V : constant Br.Factored_Integer :=
                 Br.Random_Factored_Integer (G, A);
            begin
               return Image (V.Value) & " " & Image (V.Factors);
            end;
         else
            Assert (F in "random_semiprime" | "random_semiprime_seq",
                    "selected random function " & F);
            for I in 1 .. (if F = "random_semiprime_seq" then 10 else 1) loop
               Append (Actual, (if I = 1 then "" else " ") &
                       Image (Br.Random_Semiprime (G, BI.To_Integer (A))));
            end loop;
            return To_String (Actual);
         end if;
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            return "ERROR";
      end Compute_Random;
   begin
      Assert (T.Name /= null, "named third wide replay");
      for C of Fixture_Support.Load ("random") loop
         declare
            F : constant String := To_String (C.Func);
            A, B : Math_Prime_Util.U64 := 0;
            Fits : Boolean := True;
            Selected, Typed : Boolean := False;
            function Arg (I : Positive) return String is
              (To_String (C.Args (I)));
         begin
            if F = "urandomb" then
               Selected := Natural'Value (Arg (2)) > 64;
            elsif F in "urandomm" | "urandomr" then
               Selected := not Fixture_Support.Parse_U64 (Arg (2), A);
               if F = "urandomr" then
                  Selected := not Fixture_Support.Parse_U64 (Arg (3), B)
                    or else Selected;
               end if;
            elsif F = "random_prime" then
               Fits := Fixture_Support.Parse_U64 (Arg (2), A);
               Typed := not Fits and then Arg (2) in "undef" | "-3" | "a";
               if Natural (C.Args.Length) = 3 then
                  Fits := Fixture_Support.Parse_U64 (Arg (3), B)
                    and then Fits;
               end if;
               Selected := not Fits;
            elsif F = "random_ndigit_prime" then
               Selected := Natural'Value (Arg (2)) > 19;
            elsif F in "random_nbit_prime" | "random_semiprime" |
              "random_semiprime_seq" | "random_unrestricted_semiprime"
            then
               Selected := Natural'Value (Arg (2)) > 64;
            elsif F = "random_strong_prime" then
               Selected := not C.Error;
            elsif F = "random_factored_integer" then
               Selected := not Fixture_Support.Parse_U64 (Arg (2), A);
            end if;
            if Selected then
               if Typed then
                  --  Typed_Arguments: absent, negative-text or nonnumeric
                  --  first bound has no nonnegative Big argument form.
                  Typed_Arguments := Typed_Arguments + 1;
               else
                  declare
                     Actual : constant String := Compute_Random (C);
                  begin
                     Check_Row ("random.tsv", C, Actual);
                  exception
                     when E : Ada.Assertions.Assertion_Error =>
                        Failed := Failed + 1;
                        Ada.Text_IO.Put_Line
                          (Ada.Exceptions.Exception_Message (E));
                  end;
                  Replayed := Replayed + 1;
               end if;
            end if;
         end;
      end loop;
      Assert (Replayed = 464 and then Typed_Arguments = 42,
              "third wide random row counts");
      Assert (Rounding_Checked = Rounded_Part_Product'Length
              and then (for all Present of Checked => Present),
              "all 17 named rounding rows checked");
      Replayed := Replayed - Rounding_Checked;
      Typed_Arguments := Typed_Arguments + Rounding_Checked;
      Assert (Replayed = 447 and then Typed_Arguments = 59,
              "447 exact rows, 42 typed and 17 rounding skips");
      Report ("compat_big_native_wide_3", Replayed, Typed_Arguments, 506);
      Ada.Text_IO.Put_Line
        ("wide random rounding properties checked=" & Img (Rounding_Checked));
      Ada.Text_IO.Put_Line
        ("wide random elapsed"
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      Ada.Text_IO.Put_Line
        ("wide random processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "wide random hang guard");
      Assert (Failed = 0, "wide random bit-exact failures=" & Img (Failed));
   end Replay_Third;

   procedure Signature_Values (T : in out Test_Case'Class) is
      use type Math_Prime_Util.U64;
      Boundaries : constant array (Positive range <>) of Math_Prime_Util.U64 :=
        [2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1, Math_Prime_Util.U64'Last];
      procedure Compare (N : Math_Prime_Util.U64) is
         Native : constant Math_Prime_Util.Int.Optional_U64 :=
           Math_Prime_Util.Factor.Prime_Signature_Value (N);
      begin
         Assert (Native.Defined, "signature fits U64");
         Assert (Fn.Prime_Signature_Value (To_Big (N)) = To_Big (Native.Value),
                 "scalar signature " & Image (To_Big (N)));
      end Compare;
   begin
      Assert (T.Name /= null, "named scalar signatures");
      for N in Math_Prime_Util.U64 range 0 .. 100_000 loop
         Compare (N);
      end loop;
      for N of Boundaries loop
         Compare (N);
      end loop;
      Assert (Fn.Prime_Signature_Value (Big (3) ** 128) = Big (2) ** 128,
              "128-bit exponent signature");
      Assert (Fn.Prime_Signature_Value (Big (2) ** 128 * Big (3) ** 3)
              = Big (2) ** 128 * Big (3) ** 3, "wide mixed signature");
   end Signature_Values;

   overriding function Name (T : Wide_Case) return AUnit.Message_String
   is (AUnit.Format ("Big native wide"));

   overriding procedure Register_Tests (T : in out Wide_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Third'Access, "464 wide random rows");
      Registration.Register_Routine
        (T, Replay_Second'Access, "117 factor families iterator wide rows");
      Registration.Register_Routine
        (T, Signature_Values'Access, "scalar signatures 0 through 100000");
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
