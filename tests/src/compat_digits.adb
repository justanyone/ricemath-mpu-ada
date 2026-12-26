with Ada.Text_IO;
with Math_Prime_Util.Int;
with Ada.Numerics.Big_Numbers.Big_Integers;
with Ada.Containers;
with AUnit.Assertions;
with Ada.Assertions;
with AUnit.Test_Cases;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Digit_Operations;
with Math_Prime_Util.Digit_Operations.Bigints;

package body Compat_Digits is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Digit_Operations;
   use type Ada.Containers.Count_Type;
   use type U64;
   use type AUnit.Message_String;
   use type U128;
   use type I128;

   type Digits_Case is new Test_Case with null record;
   type Digits_Case_Access is access all Digits_Case;
   overriding function Name (T : Digits_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Digits_Case);

   function Image (N : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (N), Ada.Strings.Both));
   function Image (N : U128) return String is
     (Ada.Strings.Fixed.Trim (U128'Image (N), Ada.Strings.Both));

   procedure Replay_Leftovers (T : in out Test_Case'Class) is
      Replayed, Skipped, Total : Natural := 0;
      N, K, Expected, Got : U64;
      Native : Boolean;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      --  digits.tsv Signed_Or_Above_U64: signed or wider-than-native
      --  arguments to logint/powint cannot be passed to the U64 APIs.
      --  This class has 95 rows: 77 powint and 18 logint.
      --  Replayed by compat_big_native_wide through Big.Arith.
      --  Native power overflow is checked as undefined, not skipped.
      for C of Load ("digits") loop
         if C.Func = "logint" or else C.Func = "powint" then
            Total := Total + 1;
            Native := Parse_U64 (To_String (C.Args (1)), N);
            Native := Parse_U64 (To_String (C.Args (2)), K)
              and then Native;
            if not Native then
               Skipped := Skipped + 1;
            elsif C.Func = "powint" then
               declare
                  R : constant Int.Optional_U64 := Int.Powint (N, K);
                  Fits : constant Boolean :=
                    Parse_U64 (To_String (C.Result), Expected);
               begin
                  AUnit.Assertions.Assert
                    (not C.Error and then R.Defined = Fits,
                     "powint defined row" & C.Line_Number'Image);
                  if Fits then
                     AUnit.Assertions.Assert
                       (R.Value = Expected,
                        "powint row" & C.Line_Number'Image);
                  end if;
               end;
               Replayed := Replayed + 1;
            elsif C.Error then
               declare
                  Rejected : Boolean := False;
               begin
                  begin
                     Got := Int.Logint (N, K);
                  exception
                     when Constraint_Error | Ada.Assertions.Assertion_Error =>
                        Rejected := True;
                  end;
                  AUnit.Assertions.Assert
                    (Rejected, "logint invalid row" & C.Line_Number'Image);
               end;
               Replayed := Replayed + 1;
            else
               AUnit.Assertions.Assert
                 (Parse_U64 (To_String (C.Result), Expected),
                  "logint expected result");
               Got := Int.Logint (N, K);
               AUnit.Assertions.Assert
                 (Got = Expected, "logint row" & C.Line_Number'Image);
               Replayed := Replayed + 1;
            end if;
         end if;
      end loop;
      AUnit.Assertions.Assert
        (Total = 666 and then Replayed + Skipped = Total
         and then Skipped = 95,
         "digit leftover inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_digits replayed="
         & Ada.Strings.Fixed.Trim (Replayed'Image, Ada.Strings.Both)
         & " skipped="
         & Ada.Strings.Fixed.Trim (Skipped'Image, Ada.Strings.Both));
   end Replay_Leftovers;

   procedure Replay_Big (C : Case_Record; Func : String) is
      package BI renames Ada.Numerics.Big_Numbers.Big_Integers;
      package B renames Math_Prime_Util.Digit_Operations.Bigints;
      use type BI.Big_Integer;
      A : array (1 .. 3) of BI.Big_Integer :=
        [others => BI.To_Big_Integer (0)];
      Base : BI.Big_Integer := BI.To_Big_Integer (10);
      Len : Integer := -1;
      Actual : Unbounded_String;
      Raised : Boolean := False;
      function Img (V : BI.Big_Integer) return String is
        (Ada.Strings.Fixed.Trim (BI.To_String (V), Ada.Strings.Both));
      function Flag (V : Boolean) return String is
        (if V then "1" else "0");
   begin
      begin
         if Func not in "toint" | "fromdigits" | "fromzeckendorf" |
           "sumdigits"
         then
            for I in 1 .. Natural (C.Args.Length) loop
               A (I) := BI.From_String (To_String (C.Args (I)));
            end loop;
         end if;
         if Func in "todigits" | "todigitstring" | "reverse_digits" |
           "is_palindrome" | "is_harshad" | "digital_root" |
           "mult_digital_root"
         then
            if C.Args.Length >= 2 then
               Base := A (2);
            end if;
            if Base < 2 then
               raise Constraint_Error with "invalid base";
            end if;
         end if;
         if Func in "todigits" | "todigitstring"
           and then C.Args.Length >= 3
         then
            Len := BI.To_Integer (A (3));
         end if;
         if Func = "absint" then
            Actual := To_Unbounded_String (Img (B.Absint (A (1))));
         elsif Func = "negint" then
            Actual := To_Unbounded_String (Img (B.Negint (A (1))));
         elsif Func = "signint" then
            Actual := To_Unbounded_String
              (Img (BI.To_Big_Integer (B.Signint (A (1)))));
         elsif Func = "cmpint" then
            Actual := To_Unbounded_String
              (Img (BI.To_Big_Integer (B.Cmpint (A (1), A (2)))));
         elsif Func = "addint" then
            Actual := To_Unbounded_String (Img (B.Addint (A (1), A (2))));
         elsif Func = "subint" then
            Actual := To_Unbounded_String (Img (B.Subint (A (1), A (2))));
         elsif Func = "add1int" then
            Actual := To_Unbounded_String (Img (B.Add1int (A (1))));
         elsif Func = "sub1int" then
            Actual := To_Unbounded_String (Img (B.Sub1int (A (1))));
         elsif Func = "mulint" then
            Actual := To_Unbounded_String (Img (B.Mulint (A (1), A (2))));
         elsif Func = "muladdint" then
            Actual := To_Unbounded_String
              (Img (B.Muladdint (A (1), A (2), A (3))));
         elsif Func = "mulsubint" then
            Actual := To_Unbounded_String
              (Img (B.Mulsubint (A (1), A (2), A (3))));
         elsif Func = "divint" then
            Actual := To_Unbounded_String (Img (B.Divint (A (1), A (2))));
         elsif Func = "modint" then
            Actual := To_Unbounded_String (Img (B.Modint (A (1), A (2))));
         elsif Func = "cdivint" then
            Actual := To_Unbounded_String (Img (B.Cdivint (A (1), A (2))));
         elsif Func in "divrem" | "tdivrem" | "fdivrem" | "cdivrem" then
            declare
               D : constant B.Division_Result :=
                 (if Func = "divrem" then B.Divrem (A (1), A (2))
                  elsif Func = "tdivrem" then B.Tdivrem (A (1), A (2))
                  elsif Func = "fdivrem" then B.Fdivrem (A (1), A (2))
                  else B.Cdivrem (A (1), A (2)));
            begin
               Actual := To_Unbounded_String
                 (Img (D.Quotient) & " " & Img (D.Remainder));
            end;
         elsif Func in "lshiftint" | "rshiftint" | "rashiftint" then
            declare
               Bits : constant Integer :=
                 (if C.Args.Length > 1 then BI.To_Integer (A (2)) else 1);
            begin
               Actual := To_Unbounded_String (Img
                 ((if Func = "lshiftint" then B.Lshiftint (A (1), Bits)
                   elsif Func = "rshiftint" then B.Rshiftint (A (1), Bits)
                   else B.Rashiftint (A (1), Bits))));
            end;
         elsif Func = "toint" then
            Actual := To_Unbounded_String
              (Img (B.Toint (To_String (C.Args (1)))));
         elsif Func = "todigits" then
            for V of B.Todigits (A (1), Base, Len) loop
               if Length (Actual) > 0 then
                  Append (Actual, " ");
               end if;
               Append (Actual, Img (V));
            end loop;
         elsif Func = "todigitstring" then
            Actual := To_Unbounded_String
              (B.Todigitstring (A (1), Base, Len));
         elsif Func = "fromdigits" then
            if C.Args.Length > 1 then
               Base := BI.From_String (To_String (C.Args (2)));
            end if;
            Actual := To_Unbounded_String (Img (B.Fromdigits
              ((if C.Line_Number = 27574 then ""
                else To_String (C.Args (1))), Base)));
         elsif Func = "sumdigits" then
            Actual := To_Unbounded_String (Image (Sumdigits
              (To_String (C.Args (1)),
               (if C.Args.Length > 1 then
                  U128'Value (To_String (C.Args (2))) else 10))));
         elsif Func = "reverse_digits" then
            Actual := To_Unbounded_String
              (Img (B.Reverse_Digits (A (1), Base)));
         elsif Func = "is_palindrome" then
            Actual := To_Unbounded_String
              (Flag (B.Is_Palindrome (A (1), Base)));
         elsif Func = "is_harshad" then
            Actual := To_Unbounded_String
              (Flag (B.Is_Harshad (A (1), Base)));
         elsif Func = "digital_root" then
            Actual := To_Unbounded_String
              (Img (B.Digital_Root (A (1), Base)));
         elsif Func = "mult_digital_root" then
            Actual := To_Unbounded_String
              (Img (B.Mult_Digital_Root (A (1), Base)));
         elsif Func = "is_odd" then
            Actual := To_Unbounded_String (Flag (B.Is_Odd (A (1))));
         elsif Func = "is_even" then
            Actual := To_Unbounded_String (Flag (B.Is_Even (A (1))));
         elsif Func = "is_divisible" then
            Actual := To_Unbounded_String
              (Flag (B.Is_Divisible (A (1), A (2))));
         elsif Func = "is_congruent" then
            Actual := To_Unbounded_String
              (Flag (B.Is_Congruent (A (1), A (2), A (3))));
         elsif Func = "hammingweight" then
            Actual := To_Unbounded_String
              (Img (BI.To_Big_Integer (B.Hammingweight (A (1)))));
         elsif Func = "tozeckendorf" then
            Actual := To_Unbounded_String (B.Tozeckendorf (A (1)));
         elsif Func = "fromzeckendorf" then
            Actual := To_Unbounded_String
              (Img (B.Fromzeckendorf (To_String (C.Args (1)))));
         end if;
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      AUnit.Assertions.Assert
        (Raised = C.Error and then (Raised or else Actual = C.Result),
         "bigint " & Func & Positive'Image (C.Line_Number) & ": " &
         To_String (Actual) & " expected " & To_String (C.Result));
   end Replay_Big;

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("digits"), Func);
      A : array (1 .. 3) of I128 := [others => 0];
      Base : U128;
      Len : Integer;
      O : Optional_I128;
      D : Division_Result;
      Actual : Unbounded_String;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, Func & " has no rows");
      for C of Cases loop
         Replay_Big (C, Func);
         --  Native_Outside_Fixed_Tier: unbounded replay already ran.
         --  The second pass checks the original fixed-width API.
         declare
            Outside : Boolean := False;
            V : I128;
         begin
            if Func not in "toint" | "fromdigits" | "fromzeckendorf" |
              "sumdigits"
            then
               for Arg of C.Args loop
                  begin
                     V := I128'Value (To_String (Arg));
                     if Func in "lshiftint" | "rshiftint" | "rashiftint" |
                       "muladdint" | "mulsubint"
                       and then V not in -(2 ** 63) .. 2 ** 63 - 1
                     then
                        Outside := True;
                     end if;
                     if Func = "tozeckendorf" and then
                       (V < 0 or else V > 2 ** 64 - 1)
                     then
                        Outside := True;
                     end if;
                  exception
                     when Constraint_Error =>
                        if not C.Error then
                           Outside := True;
                        end if;
                  end;
               end loop;
            elsif Func = "fromzeckendorf" and then
              Length (C.Args (1)) > 92 and then not C.Error
            then
               Outside := True;
            end if;
            if Func in "mulint" | "muladdint" | "mulsubint" |
              "lshiftint" | "rshiftint" | "rashiftint"
              and then not C.Error
            then
               begin
                  V := I128'Value (To_String (C.Result));
               exception
                  when Constraint_Error => Outside := True;
               end;
            end if;
            if Outside then
               goto Next_Row;
            end if;
         end;
         Actual := Null_Unbounded_String;
         Raised := False;
         A := [others => 0];
         begin
            if Func not in "toint" | "fromdigits" | "fromzeckendorf" |
              "sumdigits"
            then
               for I in 1 .. Natural (C.Args.Length) loop
                  A (I) := I128'Value (To_String (C.Args (I)));
               end loop;
            end if;
            Base := (if C.Args.Length >= 2 and then Func in
              "todigits" | "todigitstring" | "sumdigits" |
              "reverse_digits" | "is_palindrome" | "is_harshad" |
              "digital_root" | "mult_digital_root"
              then U128 (A (2)) else 10);
            Len := (if C.Args.Length >= 3 and then Func in
              "todigits" | "todigitstring" then Integer (A (3)) else -1);
            O := (Defined => False);
            if Func = "absint" then
               O := Absint (A (1));
            elsif Func = "negint" then
               O := Negint (A (1));
            elsif Func = "signint" then
               Actual := To_Unbounded_String
                 (Image (I128 (Signint (A (1)))));
            elsif Func = "add1int" then
               O := Add1int (A (1));
            elsif Func = "sub1int" then
               O := Sub1int (A (1));
            elsif Func = "cmpint" then
               Actual := To_Unbounded_String
                 (Image (I128 (Cmpint (A (1), A (2)))));
            elsif Func = "addint" then
               O := Addint (A (1), A (2));
            elsif Func = "subint" then
               O := Subint (A (1), A (2));
            elsif Func = "mulint" then
               O := Mulint (A (1), A (2));
            elsif Func = "divint" then
               O := Divint (A (1), A (2));
            elsif Func = "modint" then
               O := Modint (A (1), A (2));
            elsif Func = "cdivint" then
               O := Cdivint (A (1), A (2));
            elsif Func = "divrem" then
               D := Divrem (A (1), A (2));
               if D.Defined then
                  Actual := To_Unbounded_String
                    (Image (D.Quotient) & " " & Image (D.Remainder));
               else
                  Raised := True;
               end if;
            elsif Func = "tdivrem" then
               D := Tdivrem (A (1), A (2));
               if D.Defined then
                  Actual := To_Unbounded_String
                    (Image (D.Quotient) & " " & Image (D.Remainder));
               else
                  Raised := True;
               end if;
            elsif Func = "fdivrem" then
               D := Fdivrem (A (1), A (2));
               if D.Defined then
                  Actual := To_Unbounded_String
                    (Image (D.Quotient) & " " & Image (D.Remainder));
               else
                  Raised := True;
               end if;
            elsif Func = "cdivrem" then
               D := Cdivrem (A (1), A (2));
               if D.Defined then
                  Actual := To_Unbounded_String
                    (Image (D.Quotient) & " " & Image (D.Remainder));
               else
                  Raised := True;
               end if;
            elsif Func = "muladdint" then
               O := Muladdint (A (1), A (2), A (3));
            elsif Func = "mulsubint" then
               O := Mulsubint (A (1), A (2), A (3));
            elsif Func = "lshiftint" then
               O := Lshiftint
                 (A (1), (if C.Args.Length > 1 then Integer (A (2))
                          else 1));
            elsif Func = "rshiftint" then
               O := Rshiftint
                 (A (1), (if C.Args.Length > 1 then Integer (A (2))
                          else 1));
            elsif Func = "rashiftint" then
               O := Rashiftint
                 (A (1), (if C.Args.Length > 1 then Integer (A (2))
                          else 1));
            elsif Func = "toint" then
               O := Toint (To_String (C.Args (1)));
            elsif Func = "todigits" then
               for V of Todigits (U128 (abs A (1)), Base, Len) loop
                  if Length (Actual) > 0 then
                     Append (Actual, " ");
                  end if;
                  Append (Actual, Image (V));
               end loop;
            elsif Func = "todigitstring" then
               Actual := To_Unbounded_String
                 (Todigitstring (U128 (abs A (1)), Base, Len));
            elsif Func = "fromdigits" then
               declare
                  --  Empty_Fromdigits_Base: loader drops the empty first
                  --  token.
                  Text : constant String :=
                    (if C.Line_Number = 27574 then ""
                     else To_String (C.Args (1)));
               begin
                  Actual := To_Unbounded_String (Image (Fromdigits
                    (Text, (if C.Args.Length > 1 then
                       U128'Value (To_String (C.Args (2))) else 10))));
               end;
            elsif Func = "sumdigits" then
               Actual := To_Unbounded_String (Image (Sumdigits
                 (To_String (C.Args (1)),
                  (if C.Args.Length > 1 then
                     U128'Value (To_String (C.Args (2))) else 10))));
            elsif Func = "reverse_digits" then
               Actual := To_Unbounded_String
                 (Image (Reverse_Digits (U128 (abs A (1)), Base)));
            elsif Func = "is_palindrome" then
               Actual := To_Unbounded_String (Image (I128
                 (Boolean'Pos (Is_Palindrome (U128 (A (1)), Base)))));
            elsif Func = "is_harshad" then
               if Base < 2 then
                  raise Constraint_Error with "invalid Harshad base";
               end if;
               Actual := To_Unbounded_String (Image (I128
                 (Boolean'Pos (A (1) >= 0 and then
                    Is_Harshad (U128 (A (1)), Base)))));
            elsif Func = "digital_root" then
               Actual := To_Unbounded_String
                 (Image (Digital_Root (U128 (A (1)), Base)));
            elsif Func = "mult_digital_root" then
               Actual := To_Unbounded_String
                 (Image (Mult_Digital_Root (U128 (A (1)), Base)));
            elsif Func = "hammingweight" then
               Actual := To_Unbounded_String
                 (Image (I128 (Hammingweight (U128 (abs A (1))))));
            elsif Func = "tozeckendorf" then
               Actual := To_Unbounded_String (Tozeckendorf (U64 (A (1))));
            elsif Func = "fromzeckendorf" then
               declare
                  --  Empty_Fromdigits_Base: loader drops the empty first
                  --  token.
                  Text : constant String :=
                    (if C.Line_Number = 27574 then ""
                     else To_String (C.Args (1)));
               begin
                  Actual := To_Unbounded_String
                    (Image (U128 (Fromzeckendorf (Text))));
               end;
            end if;
            if O.Defined then
               Actual := To_Unbounded_String (Image (O.Value));
            elsif Func in "absint" | "negint" | "add1int" | "sub1int" |
              "addint" | "subint" | "mulint" | "muladdint" | "mulsubint" |
              "divint" | "modint" | "cdivint" | "lshiftint" |
              "rshiftint" | "rashiftint" | "toint"
            then
               Raised := True;
            end if;
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Raised := True;
         end;
         AUnit.Assertions.Assert
           (Raised = C.Error and then
            (Raised or else Actual = C.Result),
            Func & Positive'Image (C.Line_Number) & ": " &
            To_String (Actual) & " expected " & To_String (C.Result));
         <<Next_Row>>
         null;
      end loop;
   end Replay;

   overriding function Name (T : Digits_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Digits");
   end Name;

   procedure Test_Is_Odd (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      --  MPU stores these integer predicate rows in the combinat family.
      for C of For_Function (Load ("combinat"), "is_odd") loop
         Replay_Big (C, "is_odd");
      end loop;
   end Test_Is_Odd;

   procedure Test_Is_Even (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      --  MPU stores these integer predicate rows in the combinat family.
      for C of For_Function (Load ("combinat"), "is_even") loop
         Replay_Big (C, "is_even");
      end loop;
   end Test_Is_Even;

   procedure Test_Is_Divisible (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      --  MPU stores these integer predicate rows in the combinat family.
      for C of For_Function (Load ("combinat"), "is_divisible") loop
         Replay_Big (C, "is_divisible");
      end loop;
   end Test_Is_Divisible;

   procedure Test_Is_Congruent (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      --  MPU stores these integer predicate rows in the combinat family.
      for C of For_Function (Load ("combinat"), "is_congruent") loop
         Replay_Big (C, "is_congruent");
      end loop;
   end Test_Is_Congruent;

   procedure Test_Absint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("absint");
   end Test_Absint;

   procedure Test_Negint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("negint");
   end Test_Negint;

   procedure Test_Signint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("signint");
   end Test_Signint;

   procedure Test_Add1int (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("add1int");
   end Test_Add1int;

   procedure Test_Sub1int (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sub1int");
   end Test_Sub1int;

   procedure Test_Cmpint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("cmpint");
   end Test_Cmpint;

   procedure Test_Addint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("addint");
   end Test_Addint;

   procedure Test_Subint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("subint");
   end Test_Subint;

   procedure Test_Mulint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mulint");
   end Test_Mulint;

   procedure Test_Divint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("divint");
   end Test_Divint;

   procedure Test_Modint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("modint");
   end Test_Modint;

   procedure Test_Cdivint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("cdivint");
   end Test_Cdivint;

   procedure Test_Divrem (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("divrem");
   end Test_Divrem;

   procedure Test_Tdivrem (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("tdivrem");
   end Test_Tdivrem;

   procedure Test_Fdivrem (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("fdivrem");
   end Test_Fdivrem;

   procedure Test_Cdivrem (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("cdivrem");
   end Test_Cdivrem;

   procedure Test_Muladdint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("muladdint");
   end Test_Muladdint;

   procedure Test_Mulsubint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mulsubint");
   end Test_Mulsubint;

   procedure Test_Lshiftint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lshiftint");
   end Test_Lshiftint;

   procedure Test_Rshiftint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("rshiftint");
   end Test_Rshiftint;

   procedure Test_Rashiftint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("rashiftint");
   end Test_Rashiftint;

   procedure Test_Toint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("toint");
   end Test_Toint;

   procedure Test_Todigits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("todigits");
   end Test_Todigits;

   procedure Test_Todigitstring (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("todigitstring");
   end Test_Todigitstring;

   procedure Test_Fromdigits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("fromdigits");
   end Test_Fromdigits;

   procedure Test_Sumdigits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sumdigits");
   end Test_Sumdigits;

   procedure Test_Reverse_Digits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("reverse_digits");
   end Test_Reverse_Digits;

   procedure Test_Is_Palindrome (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_palindrome");
   end Test_Is_Palindrome;

   procedure Test_Is_Harshad (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_harshad");
   end Test_Is_Harshad;

   procedure Test_Digital_Root (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("digital_root");
   end Test_Digital_Root;

   procedure Test_Mult_Digital_Root (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mult_digital_root");
   end Test_Mult_Digital_Root;

   procedure Test_Hammingweight (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("hammingweight");
   end Test_Hammingweight;

   procedure Test_Tozeckendorf (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("tozeckendorf");
   end Test_Tozeckendorf;

   procedure Test_Fromzeckendorf (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("fromzeckendorf");
   end Test_Fromzeckendorf;

   overriding procedure Register_Tests (T : in out Digits_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Leftovers'Access, "leftover inventory");
      Registration.Register_Routine
        (T, Test_Is_Odd'Access, "is_odd");
      Registration.Register_Routine
        (T, Test_Is_Even'Access, "is_even");
      Registration.Register_Routine
        (T, Test_Is_Divisible'Access, "is_divisible");
      Registration.Register_Routine
        (T, Test_Is_Congruent'Access, "is_congruent");
      Registration.Register_Routine
        (T, Test_Absint'Access, "absint");
      Registration.Register_Routine
        (T, Test_Negint'Access, "negint");
      Registration.Register_Routine
        (T, Test_Signint'Access, "signint");
      Registration.Register_Routine
        (T, Test_Add1int'Access, "add1int");
      Registration.Register_Routine
        (T, Test_Sub1int'Access, "sub1int");
      Registration.Register_Routine
        (T, Test_Cmpint'Access, "cmpint");
      Registration.Register_Routine
        (T, Test_Addint'Access, "addint");
      Registration.Register_Routine
        (T, Test_Subint'Access, "subint");
      Registration.Register_Routine
        (T, Test_Mulint'Access, "mulint");
      Registration.Register_Routine
        (T, Test_Divint'Access, "divint");
      Registration.Register_Routine
        (T, Test_Modint'Access, "modint");
      Registration.Register_Routine
        (T, Test_Cdivint'Access, "cdivint");
      Registration.Register_Routine
        (T, Test_Divrem'Access, "divrem");
      Registration.Register_Routine
        (T, Test_Tdivrem'Access, "tdivrem");
      Registration.Register_Routine
        (T, Test_Fdivrem'Access, "fdivrem");
      Registration.Register_Routine
        (T, Test_Cdivrem'Access, "cdivrem");
      Registration.Register_Routine
        (T, Test_Muladdint'Access, "muladdint");
      Registration.Register_Routine
        (T, Test_Mulsubint'Access, "mulsubint");
      Registration.Register_Routine
        (T, Test_Lshiftint'Access, "lshiftint");
      Registration.Register_Routine
        (T, Test_Rshiftint'Access, "rshiftint");
      Registration.Register_Routine
        (T, Test_Rashiftint'Access, "rashiftint");
      Registration.Register_Routine
        (T, Test_Toint'Access, "toint");
      Registration.Register_Routine
        (T, Test_Todigits'Access, "todigits");
      Registration.Register_Routine
        (T, Test_Todigitstring'Access, "todigitstring");
      Registration.Register_Routine
        (T, Test_Fromdigits'Access, "fromdigits");
      Registration.Register_Routine
        (T, Test_Sumdigits'Access, "sumdigits");
      Registration.Register_Routine
        (T, Test_Reverse_Digits'Access, "reverse_digits");
      Registration.Register_Routine
        (T, Test_Is_Palindrome'Access, "is_palindrome");
      Registration.Register_Routine
        (T, Test_Is_Harshad'Access, "is_harshad");
      Registration.Register_Routine
        (T, Test_Digital_Root'Access, "digital_root");
      Registration.Register_Routine
        (T, Test_Mult_Digital_Root'Access, "mult_digital_root");
      Registration.Register_Routine
        (T, Test_Hammingweight'Access, "hammingweight");
      Registration.Register_Routine
        (T, Test_Tozeckendorf'Access, "tozeckendorf");
      Registration.Register_Routine
        (T, Test_Fromzeckendorf'Access, "fromzeckendorf");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Digits_Case_Access'(new Digits_Case));
      return Result;
   end Suite;
end Compat_Digits;
