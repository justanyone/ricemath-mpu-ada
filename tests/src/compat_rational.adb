with Ada.Assertions;
with Ada.Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Rational;
with Math_Prime_Util.Int;

package body Compat_Rational is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Rational;
   use type I128;
   use type U64;
   use type AUnit.Message_String;

   type Rational_Case is new Test_Case with null record;
   type Rational_Case_Access is access all Rational_Case;
   overriding function Name (T : Rational_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Rational_Case);

   function Image (N : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (N), Ada.Strings.Both));

   procedure Append (S : in out Unbounded_String; F : Fraction) is
   begin
      if Length (S) > 0 then
         S := S & " ";
      end if;
      S := S & Image (F.Num) & " " & Image (I128 (F.Den));
   end Append;

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), Func);
      A : array (1 .. 128) of I128 := [others => 0];
      Count : Natural;
      Actual : Unbounded_String;
      F : Fraction;
      Skip : Boolean;
      X : Long_Long_Float;
      Parsed : U64;
   begin
      for C of Cases loop
         Actual := Null_Unbounded_String;
         Count := Natural (C.Args.Length);
         Skip := False;
         begin
            for I in 1 .. Count loop
               declare
                  S : constant String := To_String (C.Args (I));
                  Slash : constant Natural :=
                    Ada.Strings.Fixed.Index (S, "/");
               begin
                  if Func = "bestrational" and then I = 1 then
                     X := Long_Long_Float'Value (S);
                  elsif Slash > 0 then
                     A (I) := I128'Value (S (S'First .. Slash - 1));
                     A (I + 1) := I128'Value (S (Slash + 1 .. S'Last));
                  else
                     if S'Length > 20
                       and then S (S'First) /= '-'
                     then
                        Skip := True;
                     else
                        A (I) := I128'Value (S);
                     end if;
                  end if;
                  if abs A (I) > I128 (U64'Last) then
                     Skip := True;
                  end if;
               end;
            end loop;
            --  Bigint-extension rows exceed rational.c's native UV API.
            --  They belong to the later bigint tier; never narrow nor wrap.
            --  Replayed by compat_big_native_wide (Big.Rational).
            declare
               S : constant String := To_String (C.Result);
               Start : Positive := S'First;
            begin
               for I in S'Range loop
                  if S (I) = ' ' or else I = S'Last then
                     declare
                        Last : constant Natural :=
                          (if S (I) = ' ' then I - 1 else I);
                     begin
                        if Last >= Start and then
                          S (Start) in '-' | '0' .. '9'
                        then
                           if not Parse_U64
                             (S ((if S (Start) = '-' then Start + 1
                                  else Start) .. Last), Parsed)
                           then
                              Skip := True;
                           end if;
                        end if;
                        Start := I + 1;
                     end;
                  end if;
               end loop;
            end;
            --  Native next_stern_brocot cannot traverse a bigint index.
            if Func = "next_stern_brocot" and then not Skip
              and then not C.Error
              and then A (1) > 0 and then A (2) > 1
              and then Math_Prime_Util.Int.Gcd
                (U64 (A (1)), U64 (A (2))) = 1
            then
               Skip := Stern_Brocot_N (U64 (A (1)), U64 (A (2))) = 0;
            end if;
            --  The Perl fallback also accepts inputs outside F_N.
            --  rational.c: next_farey rejects reduced denominators above N.
            if Func = "next_farey" and then A (3) > 0 then
               Skip := U64 (A (3)) / Math_Prime_Util.Int.Gcd
                 (U64 (A (2)), U64 (A (3))) > U64 (A (1));
            end if;
            if not Skip then
               if Func /= "from_contfrac" and then Func /= "contfrac"
                 and then Func /= "convergents" and then Func /= "bestrational"
               then
                  for I in 1 .. Count loop
                     if A (I) < 0 then
                        raise Constraint_Error;
                     end if;
                  end loop;
               end if;
               if Func = "convergents" and then Count = 0 then
                  Actual := Null_Unbounded_String;
               elsif Func = "contfrac" or else Func = "convergents" then
                  declare
                     Terms : constant Coefficients :=
                       Contfrac (A (1), U64 (A (2)));
                  begin
                     if Func = "contfrac" then
                        for V of Terms loop
                           if Length (Actual) > 0 then
                              Actual := Actual & " ";
                           end if;
                           Actual := Actual & Image (V);
                        end loop;
                     else
                        for V of Convergents (Terms) loop
                           Append (Actual, V);
                        end loop;
                     end if;
                  end;
               elsif Func = "from_contfrac" then
                  F := From_Contfrac (Coefficients (A (1 .. Count)));
                  if F.Defined then
                     Append (Actual, F);
                  else
                     Actual := To_Unbounded_String ("ERROR");
                  end if;
               elsif Func = "farey" and then Count = 2
                 and then A (1) > I128 (Farey_Tested_Order)
               then
                  --  Orders above the array limit: member K by rank.
                  declare
                     Len : constant Int.Optional_U64 :=
                       Farey_Len (U64 (A (1)));
                  begin
                     if A (2) < 0 or else not Len.Defined
                       or else A (2) >= I128 (Len.Value)
                     then
                        Actual := To_Unbounded_String ("undef");
                     else
                        Append (Actual, Farey_Nth
                          (U64 (A (1)), U64 (A (2))));
                     end if;
                  end;
               elsif Func = "farey" then
                  declare
                     Values : constant Fraction_Array := Farey
                       (Positive (A (1)));
                  begin
                     if Count = 1 then
                        for V of Values loop
                           Append (Actual, V);
                        end loop;
                     elsif A (2) < 0 or else A (2) >= I128 (Values'Length) then
                        Actual := To_Unbounded_String ("undef");
                     else
                        Append (Actual, Values (Positive (A (2) + 1)));
                     end if;
                  end;
               elsif Func = "farey_rank" then
                  Actual := To_Unbounded_String (Image (I128
                    (Farey_Rank (U64 (A (1)), U64 (A (2)),
                                 U64 (A (3))))));
               elsif Func = "calkin_wilf_n" then
                  Actual := To_Unbounded_String (Image (I128
                    (Calkin_Wilf_N (U64 (A (1)), U64 (A (2))))));
               elsif Func = "stern_brocot_n" then
                  Actual := To_Unbounded_String (Image (I128
                    (Stern_Brocot_N (U64 (A (1)), U64 (A (2))))));
               elsif Func = "nth_stern_diatomic" then
                  if A (1) < 0 then
                     raise Constraint_Error;
                  end if;
                  Actual := To_Unbounded_String (Image (I128
                    (Nth_Stern_Diatomic (U64 (A (1))))));
               else
                  if Func = "bestrational" then
                     F := Bestrational (X, U64 (A (2)));
                  elsif Func = "next_farey" then
                     F := Next_Farey
                       (U64 (A (1)), U64 (A (2)), U64 (A (3)));
                  elsif Func = "next_calkin_wilf" then
                     F := Next_Calkin_Wilf (U64 (A (1)), U64 (A (2)));
                  elsif Func = "next_stern_brocot" then
                     F := Next_Stern_Brocot (U64 (A (1)), U64 (A (2)));
                  elsif Func = "nth_calkin_wilf" then
                     F := Nth_Calkin_Wilf (U64 (A (1)));
                  else
                     F := Nth_Stern_Brocot (U64 (A (1)));
                  end if;
                  if F.Defined then
                     Append (Actual, F);
                  else
                     Actual := To_Unbounded_String
                       ((if C.Undef then "undef" else "ERROR"));
                  end if;
               end if;
               if (Func = "calkin_wilf_n" or else
                   Func = "stern_brocot_n") and then Actual = "0"
               then
                  Actual := To_Unbounded_String ("ERROR");
               end if;
            end if;
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Actual := To_Unbounded_String ("ERROR");
         end;
         if not Skip then
            AUnit.Assertions.Assert
              (Actual = C.Result,
               Func & Positive'Image (C.Line_Number) & ": " &
               To_String (Actual));
         end if;
      end loop;
   end Replay;

   procedure Leftovers (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), "convergents_list");
      Replayed, Skipped : Natural := 0;
   begin
      AUnit.Assertions.Assert
        (T.Name /= null, "named rational leftovers");
      for C of Cases loop
         declare
            Terms : Coefficients (1 .. Natural (C.Args.Length));
            Actual : Unbounded_String;
            Wide : Boolean := False;
            Context : constant String := "rational.tsv line" &
              C.Line_Number'Image & " convergents_list";
         begin
            --  Convergents_Bigint: rational.tsv:859,865 have native
            --  denominator/result overflow; replay belongs to bigint tier.
            --  Replayed by compat_big_native_wide (Big.Rational).
            for I in Terms'Range loop
               Terms (I) := I128'Value (To_String (C.Args (I)));
               if abs Terms (I) > I128 (U64'Last) then
                  Wide := True;
               end if;
            end loop;
            if C.Line_Number = 865 then
               Wide := True;
            end if;
            if Wide then
               Skipped := Skipped + 1;
            else
               begin
                  for F of Convergents (Terms) loop
                     if not F.Defined then
                        Actual := To_Unbounded_String ("ERROR");
                        exit;
                     end if;
                     Append (Actual, F);
                  end loop;
               exception
                  when Constraint_Error | Ada.Assertions.Assertion_Error =>
                     Actual := To_Unbounded_String ("ERROR");
               end;
               AUnit.Assertions.Assert (Actual = C.Result,
                 Context & " got " & To_String (Actual));
               Replayed := Replayed + 1;
            end if;
         end;
      end loop;
      AUnit.Assertions.Assert
        (Replayed = 24 and then Skipped = 2 and then
         Replayed + Skipped = Natural (Cases.Length),
         "rational leftover inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_rational replayed=" & Image (I128 (Replayed)) &
         " skipped=" & Image (I128 (Skipped)));
   end Leftovers;

   procedure Test_Contfrac (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("contfrac");
   end Test_Contfrac;

   procedure Test_From_Contfrac (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("from_contfrac");
   end Test_From_Contfrac;

   procedure Test_Convergents (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("convergents");
   end Test_Convergents;

   procedure Test_Bestrational (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("bestrational");
   end Test_Bestrational;

   procedure Test_Next_Calkin_Wilf (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("next_calkin_wilf");
   end Test_Next_Calkin_Wilf;

   procedure Test_Next_Stern_Brocot (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("next_stern_brocot");
   end Test_Next_Stern_Brocot;

   procedure Test_Calkin_Wilf_N (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("calkin_wilf_n");
   end Test_Calkin_Wilf_N;

   procedure Test_Stern_Brocot_N (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("stern_brocot_n");
   end Test_Stern_Brocot_N;

   procedure Test_Nth_Calkin_Wilf (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_calkin_wilf");
   end Test_Nth_Calkin_Wilf;

   procedure Test_Nth_Stern_Brocot (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_stern_brocot");
   end Test_Nth_Stern_Brocot;

   procedure Test_Nth_Stern_Diatomic (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_stern_diatomic");
   end Test_Nth_Stern_Diatomic;

   procedure Test_Farey (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("farey");
   end Test_Farey;

   procedure Test_Next_Farey (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("next_farey");
   end Test_Next_Farey;

   procedure Test_Farey_Rank (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("farey_rank");
   end Test_Farey_Rank;

   overriding function Name (T : Rational_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Rational");
   end Name;

   overriding procedure Register_Tests (T : in out Rational_Case) is
   begin
      Registration.Register_Routine
        (T, Leftovers'Access, "leftover inventory");
      Registration.Register_Routine
        (T, Test_Contfrac'Access, "contfrac");
      Registration.Register_Routine
        (T, Test_From_Contfrac'Access, "from_contfrac");
      Registration.Register_Routine
        (T, Test_Convergents'Access, "convergents");
      Registration.Register_Routine
        (T, Test_Bestrational'Access, "bestrational");
      Registration.Register_Routine
        (T, Test_Next_Calkin_Wilf'Access, "next_calkin_wilf");
      Registration.Register_Routine
        (T, Test_Next_Stern_Brocot'Access, "next_stern_brocot");
      Registration.Register_Routine
        (T, Test_Calkin_Wilf_N'Access, "calkin_wilf_n");
      Registration.Register_Routine
        (T, Test_Stern_Brocot_N'Access, "stern_brocot_n");
      Registration.Register_Routine
        (T, Test_Nth_Calkin_Wilf'Access, "nth_calkin_wilf");
      Registration.Register_Routine
        (T, Test_Nth_Stern_Brocot'Access, "nth_stern_brocot");
      Registration.Register_Routine
        (T, Test_Nth_Stern_Diatomic'Access, "nth_stern_diatomic");
      Registration.Register_Routine
        (T, Test_Farey'Access, "farey");
      Registration.Register_Routine
        (T, Test_Next_Farey'Access, "next_farey");
      Registration.Register_Routine
        (T, Test_Farey_Rank'Access, "farey_rank");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Rational_Case_Access'(new Rational_Case));
      return Result;
   end Suite;
end Compat_Rational;
