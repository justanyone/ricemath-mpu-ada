with Ada.Text_IO;
with Math_Prime_Util.Modular;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Strings.Fixed;
with Fixture_Support;
with Math_Prime_Util.Combinat;
with Ada.Calendar;
with Test_Timing;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Int;

package body Compat_Combinat is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Combinat;
   use type U64;
   use type AUnit.Message_String;
   use type U128;

   type Combinat_Case is new Test_Case with null record;
   type Combinat_Case_Access is access all Combinat_Case;
   overriding function Name
     (T : Combinat_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Combinat_Case);

   function Parse_Signed (Text : String; Value : out I128) return Boolean;

   function Parse_Signed (Text : String; Value : out I128) return Boolean is
      Magnitude : U64;
      Negative : constant Boolean := Text'Length > 0
        and then Text (Text'First) = '-';
      First : constant Integer := Text'First + (if Negative then 1 else 0);
   begin
      Value := 0;
      if not Parse_U64 (Text (First .. Text'Last), Magnitude) then
         return False;
      end if;
      Value := (if Negative then -I128 (Magnitude) else I128 (Magnitude));
      return True;
   end Parse_Signed;

   procedure Replay_Leftovers (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "is_fundamental");
      Replayed, Skipped : Natural := 0;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      --  combinat.tsv Fundamental_Above_U64: 2 rows, 16129..16130.
      --  Replayed by compat_big_native_wide (Big.Predicates).
      --  The predicate precondition bounds the signed magnitude by U64.
      for C of Cases loop
         declare
            D : constant I128 := I128'Value (To_String (C.Args (1)));
         begin
            if D not in -I128 (U64'Last) .. I128 (U64'Last) then
               Skipped := Skipped + 1;
            else
               AUnit.Assertions.Assert
                 (Parse_U64 (To_String (C.Result), Expected),
                  "fundamental expected result");
               AUnit.Assertions.Assert
                 (Boolean'Pos
                    (Modular.Is_Fundamental (Modular.I128 (D))) = Expected,
                  "is_fundamental row" & C.Line_Number'Image);
               Replayed := Replayed + 1;
            end if;
         end;
      end loop;
      AUnit.Assertions.Assert
        (Replayed + Skipped = Natural (Cases.Length)
         and then Replayed = 401 and then Skipped = 2,
         "fundamental inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_combinat replayed="
         & Ada.Strings.Fixed.Trim (Replayed'Image, Ada.Strings.Both)
         & " skipped="
         & Ada.Strings.Fixed.Trim (Skipped'Image, Ada.Strings.Both));
   end Replay_Leftovers;

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), Func);
      A, B, Expected : U64 := 0;
      R : Optional_U64;
      Signed_R : Optional_I128;
      Signed_A, Signed_Expected : I128 := 0;
      Signed_Input : Boolean;
      Fits, Inputs_Fit : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         Signed_Input := Func = "falling_factorial"
           or else Func = "rising_factorial";
         Inputs_Fit := Parse_U64 (To_String (C.Args (1)), A);
         B := 0;
         if Natural (C.Args.Length) > 1 then
            Inputs_Fit :=
              Parse_U64 (To_String (C.Args (2)), B) and then Inputs_Fit;
         end if;
         if Signed_Input then
            Inputs_Fit := Parse_Signed
              (To_String (C.Args (1)), Signed_A)
              and then Parse_U64 (To_String (C.Args (2)), B);
         end if;
         --  Skipped: negative factorial/subfactorial inputs and signed
         --  binomial inputs cannot be represented by these U64 APIs.
         --  Skipped: multifactorial inputs beyond U64 require bigint.
         --  Replayed by compat_big_native_wide (Big.Arith, Big.Combinat).
         --  Oversized results are checked as undefined, not skipped.
         if Inputs_Fit then
            if C.Error then
               if Func = "multifactorial" and then B = 0 then
                  declare
                     Raised : Boolean := False;
                  begin
                     begin
                        R := Multifactorial (A, B);
                     exception
                        when Ada.Assertions.Assertion_Error
                           | Constraint_Error =>
                           Raised := True;
                     end;
                     AUnit.Assertions.Assert (Raised, "zero step");
                  end;
               else
                  AUnit.Assertions.Assert (False, "unexpected error row");
               end if;
            else
               if Signed_Input then
                  Signed_R := (if Func = "falling_factorial" then
                    Falling_Factorial (Signed_A, B)
                    else Rising_Factorial (Signed_A, B));
                  Fits := not C.Undef;
                  if Fits then
                     Fits := Parse_Signed
                       (To_String (C.Result), Signed_Expected);
                  end if;
                  AUnit.Assertions.Assert
                    (Signed_R.Defined = Fits and then
                     (not Fits or else Signed_R.Value = Signed_Expected),
                     Func & Positive'Image (C.Line_Number));
               else
                  if Func = "factorial" then
                     R := Factorial (A);
                  elsif Func = "subfactorial" then
                     R := Subfactorial (A);
                  elsif Func = "multifactorial" then
                     R := Multifactorial (A, B);
                  elsif Func = "binomial" then
                     R := Binomial (A, B);
                  elsif Func = "catalan_number" then
                     R := Catalan_Number (A);
                  elsif Func = "bell_number" then
                     R := Bell_Number (A);
                  elsif Func = "primorial" then
                     R := Primorial (A);
                  elsif Func = "fubini" then
                     R := Fubini (A);
                  elsif Func = "powersum" then
                     R := Powersum (A, B);
                  elsif Func = "consecutive_integer_lcm" then
                     R := Consecutive_Integer_Lcm (A);
                  elsif Func = "pn_primorial" then
                     R := Pn_Primorial (A);
                  end if;
                  Fits := not C.Undef and then
                    Parse_U64 (To_String (C.Result), Expected);
                  AUnit.Assertions.Assert
                    (R.Defined = Fits and then
                     (not Fits or else R.Value = Expected),
                     Func & Positive'Image (C.Line_Number));
               end if;
            end if;
         end if;
      end loop;
   end Replay;

   procedure Check_Factorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("factorial");
   end Check_Factorial;

   procedure Check_Subfactorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("subfactorial");
   end Check_Subfactorial;

   procedure Check_Multifactorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("multifactorial");
   end Check_Multifactorial;

   procedure Check_Binomial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("binomial");
   end Check_Binomial;

   procedure Check_Catalan_Number (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("catalan_number");
   end Check_Catalan_Number;

   procedure Check_Bell_Number (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("bell_number");
   end Check_Bell_Number;

   procedure Check_Primorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("primorial");
   end Check_Primorial;

   procedure Check_Pn_Primorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("pn_primorial");
   end Check_Pn_Primorial;

   procedure Check_Falling_Factorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("falling_factorial");
   end Check_Falling_Factorial;

   procedure Check_Rising_Factorial (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("rising_factorial");
   end Check_Rising_Factorial;

   procedure Check_Consecutive_Integer_Lcm (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("consecutive_integer_lcm");
   end Check_Consecutive_Integer_Lcm;

   procedure Check_Fubini (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("fubini");
   end Check_Fubini;

   procedure Check_Powersum (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("powersum");
   end Check_Powersum;

   --  Replay for the functions with up to three arguments and a
   --  defined-or-not scalar result; rows with bigint inputs are skipped.
   procedure Replay_Multi (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), Func);
      Arg : array (1 .. 3) of U64 := [0, 0, 0];
      Ok, Fits : Boolean;
      Got, Expected, Root : U64;
      Opt : Optional_U64;
      Signed_R : Optional_I128;
      Signed_Expected : I128;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         Ok := True;
         Arg (3) := 1;
         for I in 1 .. Natural (C.Args.Length) loop
            Ok := Parse_U64 (To_String (C.Args (I)), Arg (I)) and then Ok;
         end loop;
         --  Skipped: partitions(-1) and partitionsq(-1), whose negative
         --  inputs cannot be represented by these U64 APIs.
         --  Replayed by compat_big_native_wide (Big.Combinat).
         --  Skipped: stirling(4,3,4), whose invalid kind is excluded by
         --  the Stirling_Kind subtype before the function can be called.
         if Ok and then Arg (3) <= 3 then
            Fits := not C.Undef and then
              (Func = "partitions" or else Func = "partitionsq"
               or else Func = "stirling"
               or else Parse_U64 (To_String (C.Result), Expected));
            if Func = "is_happy" then
               Got := (case C.Args.Length is
                  when 1 => Is_Happy (Arg (1)),
                  when 2 => Is_Happy (Arg (1), Arg (2)),
                  when others => Is_Happy (Arg (1), Arg (2), Arg (3)));
               Ok := Parse_U64 (To_String (C.Result), Expected)
                 and then Got = Expected;
            elsif Func = "is_polygonal" then
               Ok := Parse_U64 (To_String (C.Result), Expected)
                 and then Is_Polygonal (Arg (1), Arg (2))
                   = (Expected = 1);
               --  Root overload: same Boolean; the index gives N back.
               if Ok then
                  Ok := Is_Polygonal (Arg (1), Arg (2), Root)
                    = (Expected = 1);
                  if Ok and then Expected = 1 then
                     Ok := (I128 (Arg (2)) - 2) * I128 (Root) * I128 (Root)
                       - (I128 (Arg (2)) - 4) * I128 (Root)
                       = 2 * I128 (Arg (1));
                  elsif Ok then
                     Ok := Root = 0;
                  end if;
               end if;
            elsif Func = "is_pillai" then
               Ok := Parse_U64 (To_String (C.Result), Expected)
                 and then Is_Pillai (Arg (1)) = Expected;
            elsif Func = "stirling" then
               Signed_R := Stirling
                 (Arg (1), Arg (2), Stirling_Kind (Arg (3)));
               Fits := not C.Undef
                 and then Parse_Signed
                   (To_String (C.Result), Signed_Expected);
               Ok := Signed_R.Defined = Fits and then
                 (not Fits or else Signed_R.Value = Signed_Expected);
            else
               Opt := (if Func = "partitions" then Partitions (Arg (1))
                       else Partitionsq (Arg (1)));
               Fits := not C.Undef
                 and then Parse_U64 (To_String (C.Result), Expected);
               Ok := Opt.Defined = Fits and then
                 (not Fits or else Opt.Value = Expected);
            end if;
            AUnit.Assertions.Assert
              (Ok, Func & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Replay_Multi;

   procedure Check_Is_Happy (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("is_happy");
   end Check_Is_Happy;

   procedure Check_Is_Polygonal (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("is_polygonal");
   end Check_Is_Polygonal;

   procedure Check_Is_Pillai (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("is_pillai");
   end Check_Is_Pillai;

   procedure Check_Stirling (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("stirling");
   end Check_Stirling;

   procedure Check_Partitions (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("partitions");
   end Check_Partitions;

   procedure Check_Partitionsq (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Multi ("partitionsq");
   end Check_Partitionsq;

   --  Native subset only: rows with a negative or bigint K, or more than
   --  20 entries, are skipped.
   procedure Check_Numtoperm (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "numtoperm");
      N, K : U64;
      Done : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing numtoperm");
      for C of Cases loop
         if Natural (C.Args.Length) = 2
           and then Parse_U64 (To_String (C.Args (1)), N)
           and then Parse_U64 (To_String (C.Args (2)), K)
           and then N <= 20 and then not C.Error and then not C.Undef
         then
            declare
               P : Perm_Array (0 .. Natural (N) - 1);
               Text : Unbounded_String;
            begin
               Numtoperm (N, K, P, Done);
               if Done then
                  for I in P'Range loop
                     Append (Text, (if I > 0 then " " else "")
                       & Ada.Strings.Fixed.Trim
                           (U64'Image (P (I)), Ada.Strings.Left));
                  end loop;
                  AUnit.Assertions.Assert
                    (To_String (Text) = To_String (C.Result),
                     "numtoperm" & Positive'Image (C.Line_Number));
               end if;
            end;
         end if;
      end loop;
   end Check_Numtoperm;

   procedure Check_Permtonum (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "permtonum");
      V, Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing permtonum");
      for C of Cases loop
         if not C.Error and then not C.Undef
           and then Natural (C.Args.Length) > 0
           and then Natural (C.Args.Length) <= 20
           and then Parse_U64 (To_String (C.Result), Expected)
         then
            declare
               P : Perm_Array (0 .. Natural (C.Args.Length) - 1);
               Ok : Boolean := True;
               R : Optional_U64;
            begin
               for I in P'Range loop
                  Ok := Parse_U64 (To_String (C.Args (I + 1)), V) and then Ok;
                  P (I) := V;
               end loop;
               if Ok then
                  R := Permtonum (P);
                  AUnit.Assertions.Assert
                    (R.Defined and then R.Value = Expected,
                     "permtonum" & Positive'Image (C.Line_Number));
               end if;
            end;
         end if;
      end loop;
   end Check_Permtonum;

   procedure Check_Harmfrac (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "harmfrac");
      N : U64;
      Num, Den : U128;
      R : Optional_Fraction;
      Fits : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing harmfrac");
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "harmfrac input");
         R := Harmfrac (N);
         declare
            Text : constant String := To_String (C.Result);
            Space : constant Natural := Ada.Strings.Fixed.Index (Text, " ");
         begin
            Fits := not C.Undef and then Space > 0;
            if Fits then
               Fits := Parse_U128 (Text (Text'First .. Space - 1), Num)
                 and then Num <= U128 (I128'Last)
                 and then Parse_U128 (Text (Space + 1 .. Text'Last), Den);
            end if;
            AUnit.Assertions.Assert
              (R.Defined = Fits and then
               (not Fits or else (R.Num = I128 (Num) and then R.Den = Den)),
               "harmfrac" & Positive'Image (C.Line_Number));
         end;
      end loop;
   end Check_Harmfrac;

   function Img (V : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (V), Ada.Strings.Left));
   function Img (V : U128) return String is
     (Ada.Strings.Fixed.Trim (U128'Image (V), Ada.Strings.Left));

   --  Rows with N = 0 (undef: the C function clears its cache) are
   --  skipped; the port bounds N by Integer_Complexity_Limit.
   procedure Check_Integer_Complexity (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "integer_complexity");
      N, Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing complexity");
      for C of Cases loop
         if not C.Undef and then not C.Error
           and then Parse_U64 (To_String (C.Args (1)), N)
           and then Parse_U64 (To_String (C.Result), Expected)
           and then N >= 1 and then N <= Integer_Complexity_Limit
         then
            AUnit.Assertions.Assert
              (Integer_Complexity (N) = Expected,
               "integer_complexity" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Integer_Complexity;

   --  Results past I128 numerators (B_60 and up) must be undefined.
   procedure Check_Bernfrac (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "bernfrac");
      N : U64;
      R : Optional_Fraction;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing bernfrac");
      for C of Cases loop
         if Parse_U64 (To_String (C.Args (1)), N) then
            R := Bernfrac (N);
            declare
               Text : constant String := To_String (C.Result);
               Space : constant Natural :=
                 Ada.Strings.Fixed.Index (Text, " ");
               Num_Text : constant String :=
                 (if Text (Text'First) = '-'
                  then Text (Text'First + 1 .. Space - 1)
                  else Text (Text'First .. Space - 1));
               Mag128 : U128;
               Fits : constant Boolean :=
                 Parse_U128 (Num_Text, Mag128)
                 and then Mag128 <= U128 (I128'Last);
            begin
               AUnit.Assertions.Assert (R.Defined = Fits,
                  "bernfrac defined" & Positive'Image (C.Line_Number));
               if Fits then
                  AUnit.Assertions.Assert
                    (Img (R.Num) & " " & Img (R.Den) = Text,
                     "bernfrac" & Positive'Image (C.Line_Number));
               end if;
            end;
         end if;
      end loop;
   end Check_Bernfrac;

   --  Rows with a table above 5 000 000 entries (smallest generator
   --  above that) and rows the C function rejects are skipped.
   procedure Check_Frobenius (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "frobenius_number");
      V : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing frobenius");
      for C of Cases loop
         if not C.Error then
            declare
               Len : constant Natural :=
                 (if Natural (C.Args.Length) = 1
                    and then Length (C.Args (1)) = 0
                  then 0 else Natural (C.Args.Length));
               A : Number_Array (1 .. Len);
               Ok : Boolean := True;
               R : Optional_I128;
            begin
               for I in A'Range loop
                  Ok := Parse_U64 (To_String (C.Args (I)), V) and then Ok;
                  A (I) := V;
               end loop;
               if Ok and then (for all X of A => X > 0)
                 and then Coprime_Set (A)
               then
                  R := Frobenius_Number (A);
                  if C.Undef then
                     AUnit.Assertions.Assert
                       (not R.Defined,
                        "frobenius undef" & Positive'Image (C.Line_Number));
                  else
                     AUnit.Assertions.Assert
                       (R.Defined
                        and then Img (R.Value) = To_String (C.Result),
                        "frobenius" & Positive'Image (C.Line_Number));
                  end if;
               end if;
            end;
         end if;
      end loop;
   end Check_Frobenius;

   --  Rows with a negative argument (error) are skipped.
   procedure Check_Is_Congruent_Number (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "is_congruent_number");
      N, Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing congruent");
      for C of Cases loop
         if not C.Error and then not C.Undef
           and then Parse_U64 (To_String (C.Args (1)), N)
           and then Parse_U64 (To_String (C.Result), Expected)
         then
            AUnit.Assertions.Assert
              (Is_Congruent_Number (N) = (Expected = 1),
               "is_congruent_number" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Is_Congruent_Number;

   --  Negative arguments (result 0) are skipped; hclassno (0) is
   --  undefined here (MPU returns UV_MAX, the fixture shows -1).
   --  Replayed by compat_big_native_wide (Big.Combinat).
   procedure Check_Hclassno (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "hclassno");
      N, Expected : U64;
      R : Optional_U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing hclassno");
      for C of Cases loop
         if not C.Error and then not C.Undef
           and then Parse_U64 (To_String (C.Args (1)), N)
           and then N <= 2 ** 36
         then
            R := Hclassno (N);
            if N = 0 then
               AUnit.Assertions.Assert
                 (not R.Defined, "hclassno 0 undefined");
            else
               AUnit.Assertions.Assert
                 (Parse_U64 (To_String (C.Result), Expected)
                  and then R.Defined and then R.Value = Expected,
                  "hclassno" & Positive'Image (C.Line_Number));
            end if;
         end if;
      end loop;
   end Check_Hclassno;

   --  Stirling (N, N - 1, Kind) for N past the old row limit 130, against
   --  the closed forms -C(N,2), C(N,2) and N * (N - 1) (C from
   --  Combinat.Binomial); then the triangle recurrences from row 130 to
   --  row 131: s(n,k) = s(n-1,k-1) - (n-1) s(n-1,k), S(n,k) = k S(n-1,k)
   --  + S(n-1,k-1), L(n,k) = (n-1+k) L(n-1,k) + L(n-1,k-1). A result is
   --  defined exactly when its magnitude fits U64.
   procedure Check_Native_Stirling_Wide (T : in out Test_Case'Class) is
      Ns : constant array (1 .. 4) of U64 :=
        [131, 200, 1000, 6_000_000_000];
      N : U64;
      C2 : Optional_U64;
      R : Optional_I128;
      Lah : U128;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for I in Ns'Range loop
         N := Ns (I);
         C2 := Binomial (N, 2);
         AUnit.Assertions.Assert (C2.Defined, "C(N,2)" & U64'Image (N));
         R := Stirling (N, N - 1, 1);
         AUnit.Assertions.Assert
           (R.Defined and then R.Value = -I128 (C2.Value),
            "s(N,N-1) = -C(N,2) for" & U64'Image (N));
         R := Stirling (N, N - 1, 2);
         AUnit.Assertions.Assert
           (R.Defined and then R.Value = I128 (C2.Value),
            "S(N,N-1) = C(N,2) for" & U64'Image (N));
         R := Stirling (N, N - 1, 3);
         Lah := U128 (N) * U128 (N - 1);
         if Lah <= U128 (U64'Last) then
            AUnit.Assertions.Assert
              (R.Defined and then R.Value = I128 (Lah),
               "L(N,N-1) = N(N-1) for" & U64'Image (N));
         else
            AUnit.Assertions.Assert
              (not R.Defined, "L(N,N-1) past U64 for" & U64'Image (N));
         end if;
      end loop;
      for Kind in Stirling_Kind loop
         for J in U64 range 100 .. 130 loop
            declare
               Up : constant Optional_I128 := Stirling (130, J, Kind);
               Left : constant Optional_I128 := Stirling (130, J - 1, Kind);
               Got : constant Optional_I128 := Stirling (131, J, Kind);
               Want : I128;
            begin
               if Up.Defined and then Left.Defined then
                  Want := (case Kind is
                     when 1 => Left.Value - 130 * Up.Value,
                     when 2 => I128 (J) * Up.Value + Left.Value,
                     when 3 => I128 (130 + J) * Up.Value + Left.Value);
                  if abs Want <= I128 (U64'Last) then
                     AUnit.Assertions.Assert
                       (Got.Defined and then Got.Value = Want,
                        "row 131 recurrence, kind" & Kind'Image
                        & ", k" & U64'Image (J));
                  else
                     AUnit.Assertions.Assert
                       (not Got.Defined, "row 131 past U64, kind"
                        & Kind'Image & ", k" & U64'Image (J));
                  end if;
               else
                  AUnit.Assertions.Assert
                    (not Got.Defined, "row 131 above an undefined term"
                     & Kind'Image & ", k" & U64'Image (J));
               end if;
            end;
         end loop;
      end loop;
   end Check_Native_Stirling_Wide;

   --  The R-th K-gonal number R + (K - 2) * R * (R - 1) / 2 (the same as
   --  ((K - 2) * R * R - (K - 4) * R) / 2), exact in U128; U64'Last + 1
   --  stands for every value above U64.
   function Polygonal_Number (R, K : U64) return U128 is
      Past : constant U128 := U128 (U64'Last) + 1;
      Tri : constant U128 := U128 (R) * (U128 (R) - 1) / 2;
   begin
      if R = 0 then
         return 0;
      elsif Tri > U128 (U64'Last) then
         return Past;
      end if;
      return U128'Min (U128 (K - 2) * Tri + U128 (R), Past);
   end Polygonal_Number;

   --  Is_Polygonal where an intermediate of the square-root test passes
   --  2**64. The three named cases are checked with the polygonal
   --  formula in I128; the sweep builds N = P(R) for several K and R up
   --  to the largest R with P(R) in U64, and checks that N + 1 is not
   --  K-gonal (P is strictly increasing in R).
   procedure Check_Native_Polygonal_Wide (T : in out Test_Case'Class) is
      Named_N : constant array (1 .. 3) of U64 :=
        [4_294_967_297, 4_500_000_001_500_000_000,
         5_999_999_999_000_000_000];
      Named_K : constant array (1 .. 3) of U64 := [4_294_967_297, 3, 5];
      Named_R : constant array (1 .. 3) of U64 :=
        [2, 3_000_000_000, 2_000_000_000];
      Ks : constant array (1 .. 9) of U64 :=
        [3, 5, 6, 7, 1000, 2 ** 32 + 1, 2 ** 40 + 3, 2 ** 62, U64'Last];
      Root, Lo, Hi, Mid, N : U64;
      Rs : array (1 .. 5) of U64;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for I in Named_N'Range loop
         AUnit.Assertions.Assert
           (Is_Polygonal (Named_N (I), Named_K (I), Root)
            and then Is_Polygonal (Named_N (I), Named_K (I))
            and then Root = Named_R (I),
            "named polygonal case" & I'Image);
         AUnit.Assertions.Assert
           ((I128 (Named_K (I)) - 2) * I128 (Root) * I128 (Root)
            - (I128 (Named_K (I)) - 4) * I128 (Root)
            = 2 * I128 (Named_N (I)),
            "polygonal formula gives N, case" & I'Image);
      end loop;
      for I in Ks'Range loop
         Lo := 1;
         Hi := 2 ** 33;
         while Hi - Lo > 1 loop
            Mid := Lo + (Hi - Lo) / 2;
            if Polygonal_Number (Mid, Ks (I)) <= U128 (U64'Last) then
               Lo := Mid;
            else
               Hi := Mid;
            end if;
         end loop;
         Rs := [2, 3, U64'Max (2, Lo / 2), U64'Max (2, Lo - 1), Lo];
         for J in Rs'Range loop
            if Rs (J) <= Lo then
               N := U64 (Polygonal_Number (Rs (J), Ks (I)));
               AUnit.Assertions.Assert
                 (Is_Polygonal (N, Ks (I), Root)
                  and then Is_Polygonal (N, Ks (I))
                  and then Root = Rs (J),
                  "P(R) is K-gonal, K" & U64'Image (Ks (I))
                  & ", R" & U64'Image (Rs (J)));
               if N < U64'Last then
                  AUnit.Assertions.Assert
                    (not Is_Polygonal (N + 1, Ks (I), Root)
                     and then not Is_Polygonal (N + 1, Ks (I))
                     and then Root = 0,
                     "P(R) + 1 is not K-gonal, K" & U64'Image (Ks (I))
                     & ", R" & U64'Image (Rs (J)));
               end if;
            end if;
         end loop;
      end loop;
   end Check_Native_Polygonal_Wide;

   --  Is_Happy with the largest exponent of its contract. The digits of
   --  10 are 1 and 0, so the first sum is 1**E + 0**E = 1 and the height
   --  is 2. The limit is a hang guard on the processor time
   --  (Test_Timing.Limit_Seconds); the time is printed.
   procedure Check_Native_Happy_Exponent (T : in out Test_Case'Class) is
      E : constant U64 := 2 ** 32 - 1;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Got : U64;
      Elapsed, Processor : Duration;
      M : U64 := 10;
      Sum : U64 := 0;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Got := Is_Happy (10, 10, E);
      Elapsed := Test_Timing.Wall_Seconds (Start);
      Processor := Test_Timing.Processor_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("measured is_happy (10, 10, 4294967295):"
         & Duration'Image (Elapsed) & " s, processor seconds:"
         & Duration'Image (Processor));
      --  Digit sum under the power E: 0 ** E = 0 and 1 ** E = 1.
      while M /= 0 loop
         AUnit.Assertions.Assert (M mod 10 <= 1, "digit 0 or 1");
         Sum := Sum + M mod 10;
         M := M / 10;
      end loop;
      AUnit.Assertions.Assert
        (Sum = 1 and then Is_Happy (Sum, 10, E) = 1 and then Got = 2,
         "is_happy (10, 10, 2**32-1) = 2");
      AUnit.Assertions.Assert
        (Processor < Test_Timing.Limit_Seconds, "is_happy hang guard");
      AUnit.Assertions.Assert
        (Is_Happy (1, 10, E) = 1 and then Is_Happy (100, 10, E) = 2,
         "one and a power of the base");
      --  2**E and 1 + 2**E pass U64: a sum overflow gives 0.
      AUnit.Assertions.Assert
        (Is_Happy (2, 10, E) = 0 and then Is_Happy (11, 10, E) = 0,
         "sum overflow");
   end Check_Native_Happy_Exponent;

   --  All divisors of M >= 1, built from Math_Prime_Util.Factor.Factor.
   function Divisor_List (M : U64) return Factor.U64_Vectors.Vector is
      F : constant Factor.Factor_List := Factor.Factor (M);
      Divs : Factor.U64_Vectors.Vector;
      I : Positive := 1;
      Cur : Natural;
      P, Pw : U64;
   begin
      Divs.Append (1);
      while I <= F.Count loop
         P := F.Value (I);
         Cur := Natural (Divs.Length);
         Pw := 1;
         while I <= F.Count and then F.Value (I) = P loop
            Pw := Pw * P;
            for J in 1 .. Cur loop
               Divs.Append (Divs.Element (J) * Pw);
            end loop;
            I := I + 1;
         end loop;
      end loop;
      return Divs;
   end Divisor_List;

   function Is_Square_Number (M : U64) return Boolean is
     (Int.Sqrtint (M) ** 2 = M);

   --  Test-local port of util.c _count_class_div.
   function Port_Count_Class_Div (S, B2 : U64) return U64 is
      Lim : U64 := Int.Sqrtint (B2);
      H : U64 := 0;
   begin
      if Lim * Lim = B2 then
         Lim := Lim - 1;
      end if;
      if S > Lim then
         return 0;
      end if;
      if Lim - S < 70 then
         for I in S .. Lim loop
            if B2 mod I = 0 then
               H := H + 1;
            end if;
         end loop;
      else
         declare
            Divs : constant Factor.U64_Vectors.Vector := Divisor_List (B2);
         begin
            for I in 1 .. Natural (Divs.Length) loop
               if Divs.Element (I) >= S and then Divs.Element (I) <= Lim
               then
                  H := H + 1;
               end if;
            end loop;
         end;
      end if;
      return H;
   end Port_Count_Class_Div;

   --  Test-local port of util.c hclassno (12 * H(N), N >= 1), with the
   --  divisors from Math_Prime_Util.Factor.Factor.
   function Port_Hclassno (N : U64) return U128 is
      B : U64 := N mod 2;
      B2 : U64 := (N + 1) / 4;
      Square : constant Boolean := Is_Square_Number (B2);
      H, Corr : U64;
   begin
      if N mod 4 = 1 or else N mod 4 = 2 then
         return 0;
      elsif N = 3 then
         return 4;
      end if;
      H := U64 (Divisor_List (B2).Length) / 2;
      if B = 1 then
         H := 1 + Boolean'Pos (Square) + (H - 1) * 2;
      end if;
      B := B + 2;
      loop
         B2 := (N + B * B) / 4;
         exit when 3 * B2 >= N;
         H := H + Boolean'Pos (B2 mod B = 0)
           + Boolean'Pos (Is_Square_Number (B2))
           + 2 * Port_Count_Class_Div (B + 1, B2);
         B := B + 2;
      end loop;
      Corr := (if B2 * 3 = N then 4
               elsif Square and then N mod 2 = 0 then 6 else 0);
      return 12 * U128 (H) + U128 (Corr);
   end Port_Hclassno;

   --  Hclassno_Wide above the old trial-division limit 300_000**2.
   --  N = 4 * 300007 * 300017 - 1, so (N + 1) / 4 has two prime factors
   --  above 300_000. The port must first give every positive hclassno
   --  row of combinat.tsv. The times are printed.
   procedure Check_Native_Hclassno_Wide (T : in out Test_Case'Class) is
      use type Ada.Calendar.Time;
      use type Int.I128;
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), "hclassno");
      Big_N : constant U64 := 360_028_800_475;
      N, Expected : U64;
      Rows : Natural := 0;
      Start : Ada.Calendar.Time;
      Port : U128;
      R : Int.Optional_I128;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for C of Cases loop
         if not C.Error and then not C.Undef
           and then Parse_U64 (To_String (C.Args (1)), N)
           and then N >= 1
         then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected)
               and then Port_Hclassno (N) = U128 (Expected),
               "port hclassno" & Positive'Image (C.Line_Number));
            Rows := Rows + 1;
         end if;
      end loop;
      AUnit.Assertions.Assert (Rows >= 200, "port checked on the rows");
      Start := Ada.Calendar.Clock;
      Port := Port_Hclassno (Big_N);
      Ada.Text_IO.Put_Line
        ("measured port hclassno (360028800475):"
         & Duration'Image (Ada.Calendar.Clock - Start) & " s, value"
         & U128'Image (Port));
      Start := Ada.Calendar.Clock;
      R := Hclassno_Wide (Int.I128 (Big_N));
      Ada.Text_IO.Put_Line
        ("measured Hclassno_Wide (360028800475):"
         & Duration'Image (Ada.Calendar.Clock - Start) & " s");
      AUnit.Assertions.Assert
        (R.Defined and then R.Value = Int.I128 (Port),
         "Hclassno_Wide (360028800475) equals the util.c port");
   end Check_Native_Hclassno_Wide;

   --  The generator value of a one-argument row of combinat.tsv.
   function Fixture_Value (Func, Arg : String) return U64;

   function Fixture_Value (Func, Arg : String) return U64 is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("combinat"), Func);
      Value : U64;
   begin
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Case_Record := Cases.Element (I);
         begin
            if To_String (C.Args (1)) = Arg
              and then not C.Undef and then not C.Error
              and then Parse_U64 (To_String (C.Result), Value)
            then
               return Value;
            end if;
         end;
      end loop;
      AUnit.Assertions.Assert (False, "no fixture row " & Func & " " & Arg);
      return 0;
   end Fixture_Value;

   --  Integer_Complexity at 2 * 10**8 from a fresh table against the
   --  generator row, the Checked form above the limit, and the table for
   --  small N against the recurrence over sums and products. The time is
   --  printed; no limit is asserted.
   procedure Check_Native_Complexity_Range (T : in out Test_Case'Class) is
      use type Ada.Calendar.Time;
      Big : constant U64 := 200_000_000;
      Small : constant := 2_000;
      Start : Ada.Calendar.Time;
      Got : U64;
      R : Optional_U64;
      Best : array (1 .. Small) of Natural := [others => Natural'Last];
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Integer_Complexity_Release;
      Start := Ada.Calendar.Clock;
      Got := Integer_Complexity (Big);
      Ada.Text_IO.Put_Line
        ("measured integer_complexity (200000000) from a fresh table:"
         & Duration'Image (Ada.Calendar.Clock - Start) & " s");
      AUnit.Assertions.Assert
        (Got = Fixture_Value ("integer_complexity", "200000000"),
         "integer_complexity (2 * 10**8) equals the generator row");
      R := Integer_Complexity_Checked (Big);
      AUnit.Assertions.Assert
        (R.Defined and then R.Value = Got, "checked form at 2 * 10**8");
      --  Above the limit: undefined, no exception, no table growth.
      for N of Number_Array'[Integer_Complexity_Limit + 1, 2 ** 32, U64'Last,
                          0]
      loop
         R := Integer_Complexity_Checked (N);
         AUnit.Assertions.Assert
           (not R.Defined, "checked form undefined at" & N'Image);
      end loop;
      --  The recurrence: c (1) = 1, c (n) = min over a + b = n and
      --  a * b = n (a, b >= 2) of c (a) + c (b).
      Best (1) := 1;
      for N in 2 .. Small loop
         for A in 1 .. N / 2 loop
            Best (N) := Natural'Min (Best (N), Best (A) + Best (N - A));
         end loop;
         for A in 2 .. N loop
            exit when A * A > N;
            if N mod A = 0 then
               Best (N) := Natural'Min (Best (N), Best (A) + Best (N / A));
            end if;
         end loop;
      end loop;
      for N in 1 .. Small loop
         AUnit.Assertions.Assert
           (Integer_Complexity (U64 (N)) = U64 (Best (N)),
            "integer_complexity recurrence at" & N'Image);
      end loop;
   end Check_Native_Complexity_Range;

   --  Is_Congruent_Number above 2**32-1 against the generator rows: six
   --  square-free inputs that a filter decides and four inputs s * k**2
   --  whose square-free part goes to Tunnell's count, then 2**64-1. Each
   --  time is printed; no limit is asserted.
   procedure Check_Native_Congruent_Range (T : in out Test_Case'Class) is
      use type Ada.Calendar.Time;
      Filtered : constant Number_Array :=
        [4_294_967_371, 4_294_967_386, 4_294_967_497, 12_884_901_933,
         6_999_387_238, 33_142_561_883];
      Counted : constant Number_Array :=
        [41 * 65_537 ** 2, 34 * 65_537 ** 2, 106_576_833 * 7 ** 2,
         804_170_649 * 3 ** 2];
      Start : Ada.Calendar.Time;
      Got : Boolean;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for N of Filtered loop
         Expected := Fixture_Value ("is_congruent_number", Img (U128 (N)));
         Start := Ada.Calendar.Clock;
         Got := Is_Congruent_Number (N);
         Ada.Text_IO.Put_Line
           ("measured is_congruent_number (" & Img (U128 (N)) & "), filter:"
            & Duration'Image (Ada.Calendar.Clock - Start) & " s");
         AUnit.Assertions.Assert
           (N > 2 ** 32 - 1 and then Boolean'Pos (Got) = Expected,
            "is_congruent_number" & N'Image);
         AUnit.Assertions.Assert
           (Is_Congruent_Number_Filter (N) = Integer (Expected),
            "a filter decides" & N'Image);
      end loop;
      for N of Counted loop
         Expected := Fixture_Value ("is_congruent_number", Img (U128 (N)));
         Start := Ada.Calendar.Clock;
         Got := Is_Congruent_Number (N);
         Ada.Text_IO.Put_Line
           ("measured is_congruent_number (" & Img (U128 (N)) & "), Tunnell:"
            & Duration'Image (Ada.Calendar.Clock - Start) & " s");
         AUnit.Assertions.Assert
           (N > 2 ** 32 - 1 and then Boolean'Pos (Got) = Expected,
            "is_congruent_number" & N'Image);
         AUnit.Assertions.Assert
           (Is_Congruent_Number_Filter (N) = -1
            and then Is_Congruent_Number_Tunnell (N) = Got,
            "no filter decides, Tunnell's count does" & N'Image);
      end loop;
      Start := Ada.Calendar.Clock;
      Got := Is_Congruent_Number (U64'Last);
      Ada.Text_IO.Put_Line
        ("measured is_congruent_number (18446744073709551615):"
         & Duration'Image (Ada.Calendar.Clock - Start) & " s");
      AUnit.Assertions.Assert
        (Boolean'Pos (Got)
         = Fixture_Value ("is_congruent_number", "18446744073709551615"),
         "is_congruent_number (2**64-1) equals the generator row");
   end Check_Native_Congruent_Range;

   --  Every filter verdict against Tunnell's count: N in 0 .. 3000, and
   --  products of distinct primes of one residue mod 8 (3 for Iskra,
   --  Reinholz and Cheng-Guo, 1 for Lagrange and Cornacchia) and of one
   --  prime from each residue 1, 3, 5, 7 (Das), with their doubles.
   procedure Check_Native_Congruent_Filters (T : in out Test_Case'Class) is
      Three : constant Number_Array := [3, 11, 19, 43, 59, 67, 83];
      One : constant Number_Array := [17, 41, 73, 89, 97, 113];
      Decided : Natural := 0;
      Limit : constant U64 := 5_000_000;
      procedure Check (N : U64);
      procedure Check (N : U64) is
         V : constant Congruent_Filter_Result :=
           Is_Congruent_Number_Filter (N);
      begin
         if V /= -1 then
            Decided := Decided + 1;
            AUnit.Assertions.Assert
              (V = Boolean'Pos (Is_Congruent_Number_Tunnell (N)),
               "filter verdict equals Tunnell's count at" & N'Image);
         end if;
         AUnit.Assertions.Assert
           (Is_Congruent_Number (N) = Is_Congruent_Number_Tunnell (N),
            "is_congruent_number equals Tunnell's count at" & N'Image);
      end Check;
      procedure Products (P : Number_Array; From : Natural; Acc : U64;
                          Count : Natural);
      procedure Products (P : Number_Array; From : Natural; Acc : U64;
                          Count : Natural) is
      begin
         if Count >= 2 then
            Check (Acc);
            Check (2 * Acc);
         end if;
         for I in From .. P'Last loop
            if Acc * P (I) <= Limit then
               Products (P, I + 1, Acc * P (I), Count + 1);
            end if;
         end loop;
      end Products;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for N in U64 range 0 .. 3_000 loop
         Check (N);
      end loop;
      Products (Three, Three'First, 1, 0);
      Products (One, One'First, 1, 0);
      for P of Number_Array'[17, 41] loop
         for Q of Number_Array'[3, 11, 19] loop
            for R of Number_Array'[5, 13, 29] loop
               for S of Number_Array'[7, 23, 31] loop
                  Check (P * Q * R * S);
                  Check (2 * P * Q * R * S);
               end loop;
            end loop;
         end loop;
      end loop;
      Ada.Text_IO.Put_Line
        ("congruent filters decided" & Decided'Image & " inputs");
      AUnit.Assertions.Assert (Decided > 1_000, "filters decide inputs");
   end Check_Native_Congruent_Filters;

   overriding function Name
     (T : Combinat_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Combinat");
   end Name;

   overriding procedure Register_Tests (T : in out Combinat_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Registration.Register_Routine
        (T, Replay_Leftovers'Access, "leftover inventory");
      Register_Routine
        (T, Check_Falling_Factorial'Access, "falling_factorial");
      Register_Routine
        (T, Check_Rising_Factorial'Access, "rising_factorial");
      Register_Routine
        (T, Check_Consecutive_Integer_Lcm'Access, "consecutive_integer_lcm");
      Register_Routine
        (T, Check_Fubini'Access, "fubini");
      Register_Routine
        (T, Check_Powersum'Access, "powersum");
      Register_Routine (T, Check_Harmfrac'Access, "harmfrac");
      Register_Routine
        (T, Check_Integer_Complexity'Access, "integer_complexity");
      Register_Routine (T, Check_Bernfrac'Access, "bernfrac");
      Register_Routine (T, Check_Frobenius'Access, "frobenius_number");
      Register_Routine
        (T, Check_Is_Congruent_Number'Access, "is_congruent_number");
      Register_Routine (T, Check_Hclassno'Access, "hclassno");
      Register_Routine (T, Check_Factorial'Access, "factorial");
      Register_Routine (T, Check_Subfactorial'Access, "subfactorial");
      Register_Routine (T, Check_Multifactorial'Access, "multifactorial");
      Register_Routine (T, Check_Binomial'Access, "binomial");
      Register_Routine (T, Check_Catalan_Number'Access, "catalan_number");
      Register_Routine (T, Check_Bell_Number'Access, "bell_number");
      Register_Routine (T, Check_Primorial'Access, "primorial");
      Register_Routine (T, Check_Pn_Primorial'Access, "pn_primorial");
      Register_Routine (T, Check_Is_Happy'Access, "is_happy");
      Register_Routine (T, Check_Is_Polygonal'Access, "is_polygonal");
      Register_Routine (T, Check_Is_Pillai'Access, "is_pillai");
      Register_Routine (T, Check_Stirling'Access, "stirling");
      Register_Routine (T, Check_Partitions'Access, "partitions");
      Register_Routine (T, Check_Partitionsq'Access, "partitionsq");
      Register_Routine (T, Check_Numtoperm'Access, "numtoperm");
      Register_Routine (T, Check_Permtonum'Access, "permtonum");
      Register_Routine
        (T, Check_Native_Stirling_Wide'Access, "native stirling past 130");
      Register_Routine
        (T, Check_Native_Polygonal_Wide'Access, "native is_polygonal wide");
      Register_Routine
        (T, Check_Native_Happy_Exponent'Access,
         "native is_happy large exponent");
      Register_Routine
        (T, Check_Native_Hclassno_Wide'Access, "native hclassno_wide");
      Register_Routine
        (T, Check_Native_Complexity_Range'Access,
         "native integer_complexity 2e8");
      Register_Routine
        (T, Check_Native_Congruent_Range'Access,
         "native is_congruent_number above 2**32");
      Register_Routine
        (T, Check_Native_Congruent_Filters'Access,
         "native congruent filters against Tunnell");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Combinat_Case_Access'(new Combinat_Case));
      return Result;
   end Suite;
end Compat_Combinat;
