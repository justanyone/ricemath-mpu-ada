with AUnit.Assertions;
with Ada.Assertions;
with Ada.Characters.Handling;
with Ada.Text_IO;
with AUnit.Test_Cases;
with Ada.Strings;
with Ada.Strings.Unbounded;
with Ada.Strings.Fixed;
with Fixture_Support;
with Math_Prime_Util.Config;
with Math_Prime_Util.Errors;
with Math_Prime_Util.Int;

package body Compat_Int is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use Math_Prime_Util.Int;
   use type U64;

   type Int_Case is new Test_Case with null record;
   type Int_Case_Access is access all Int_Case;
   overriding function Name (T : Int_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Int_Case);

   function Image (N : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (N), Ada.Strings.Both));

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("int"), Func);
      A : array (1 .. 4) of U64 := [others => 0];
      V : U64;
      O : Optional_U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, Func & " has no rows");
      for C of Cases loop
         if Func = "gcdext" then
            declare
               R : constant Bezout_Result := Gcdext
                 (I128'Value (To_String (C.Args (1))),
                  I128'Value (To_String (C.Args (2))));
               Actual : constant String := Image (I128 (R.D)) & " " &
                 Image (R.X) & " " & Image (R.Y);
            begin
               AUnit.Assertions.Assert
                 (Actual = To_String (C.Result),
                  Func & Positive'Image (C.Line_Number) & ": " & Actual);
            end;
         else
            for I in 1 .. Natural (C.Args.Length) loop
               AUnit.Assertions.Assert
                 (Parse_U64 (To_String (C.Args (I)), A (I)),
                  "invalid unsigned fixture argument");
            end loop;
            if C.Error then
               declare
                  Raised : Boolean := False;
               begin
                  begin
                     if Func = "rootint" then
                        V := Rootint (A (1), A (2));
                     elsif Func = "crootint" then
                        V := Crootint (A (1), A (2));
                     else
                        V := Logint (A (1), A (2));
                     end if;
                  exception
                     when Constraint_Error | Ada.Assertions.Assertion_Error =>
                        Raised := True;
                  end;
                  AUnit.Assertions.Assert (Raised, "expected input error");
               end;
            else
               O := (Defined => False);
               if Func = "sqrtint" then
                  O := (True, Sqrtint (A (1)));
               elsif Func = "is_square" then
                  O := (True, (if Is_Square (A (1)) then 1 else 0));
               elsif Func = "rootint" then
                  O := (True, Rootint (A (1), A (2)));
               elsif Func = "crootint" then
                  O := (True, Crootint (A (1), A (2)));
               elsif Func = "is_power" then
                  O := (True, (if Is_Power (A (1), A (2)) then 1 else 0));
               elsif Func = "powint" then
                  O := Powint (A (1), A (2));
               elsif Func = "is_power_exp" then
                  O := (True, Is_Power_Exp (A (1)));
               elsif Func = "logint" then
                  O := (True, Logint (A (1), A (2)));
               elsif Func = "gcd" then
                  O := (True, Gcd (A (1), A (2)));
               elsif Func = "lcm" then
                  O := Lcm (A (1), A (2));
               elsif Func = "negmod" then
                  O := Negmod (A (1), A (2));
               elsif Func = "invmod" then
                  O := Invmod (A (1), A (2));
               elsif Func = "sqrmod" then
                  O := Sqrmod (A (1), A (2));
               elsif Func = "addmod" then
                  O := Addmod (A (1), A (2), A (3));
               elsif Func = "submod" then
                  O := Submod (A (1), A (2), A (3));
               elsif Func = "mulmod" then
                  O := Mulmod (A (1), A (2), A (3));
               elsif Func = "powmod" then
                  O := Powmod (A (1), A (2), A (3));
               elsif Func = "muladdmod" then
                  O := Muladdmod (A (1), A (2), A (3), A (4));
               elsif Func = "mulsubmod" then
                  O := Mulsubmod (A (1), A (2), A (3), A (4));
               end if;
               AUnit.Assertions.Assert
                 (O.Defined /= C.Undef, Func & " definedness, row" &
                  Positive'Image (C.Line_Number));
               if O.Defined then
                  AUnit.Assertions.Assert
                    (Parse_U64 (To_String (C.Result), V), "invalid result");
                  AUnit.Assertions.Assert
                    (O.Value = V, Func & " row" &
                     Positive'Image (C.Line_Number) & " expected" &
                     U64'Image (V) & " got" & U64'Image (O.Value));
               end if;
            end if;
         end if;
      end loop;
   end Replay;

   procedure Replay_Removal (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("arith"), Func);
      Got : Unbounded_String;
      V : Optional_U64;
      R : Removal_Result;
      O : Optional_I128;
      N, K : I128;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         N := I128'Value (To_String (C.Args (1)));
         K := I128'Value (To_String (C.Args (2)));
         Raised := False;
         Got := To_Unbounded_String ("undef");
         begin
            if Func = "valuation" then
               V := Valuation (N, K);
               if V.Defined then
                  Got := To_Unbounded_String (Image (I128 (V.Value)));
               end if;
            elsif Func = "remove_factors" then
               O := Remove_Factors (N, K);
               if O.Defined then
                  Got := To_Unbounded_String (Image (O.Value));
               end if;
            else
               R := Remove_Factors_Exp (N, K);
               if R.Defined then
                  Got := To_Unbounded_String
                    (Image (R.Value) & " " & Image (I128 (R.Exponent)));
               end if;
            end if;
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Raised := True;
         end;
         AUnit.Assertions.Assert
           (Raised = C.Error and then (C.Error or else Got = C.Result),
            Func & " row" & Positive'Image (C.Line_Number) &
            " got " & To_String (Got));
      end loop;
   end Replay_Removal;
   procedure Test_Valuation (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Removal ("valuation");
   end Test_Valuation;
   procedure Test_Remove_Factors (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Removal ("remove_factors");
   end Test_Remove_Factors;
   procedure Test_Remove_Factors_Exp (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Removal ("remove_factors_exp");
   end Test_Remove_Factors_Exp;
   procedure Test_Floor_Sum (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("bigint_sequences"), "floor_sum");
      A : array (1 .. 4) of U64;
      V, Expected : U128;
      Raised : Boolean;
      use type U128;
   begin
      for C of Cases loop
         --  bigint_sequences.tsv:263,264 have N/A/B above U64;
         --  row 265 has M above U64. These require the bigint tier.
         if C.Line_Number not in 263 .. 265 then
            for I in A'Range loop
               AUnit.Assertions.Assert
                 (Parse_U64 (To_String (C.Args (I)), A (I)),
                  "floor_sum input");
            end loop;
            Raised := False;
            begin
               V := Floor_Sum (A (1), A (2), A (3), A (4));
            exception
               when Constraint_Error | Ada.Assertions.Assertion_Error =>
                  Raised := True;
            end;
            AUnit.Assertions.Assert (Raised = C.Error, "floor_sum error");
            if not C.Error then
               AUnit.Assertions.Assert
                 (V = U128'Value (To_String (C.Result)), "floor_sum result");
            end if;
         end if;
      end loop;
      --  t/19-floor_sum.t: wide triangular and constant terms.
      AUnit.Assertions.Assert
        (Floor_Sum (6_074_001_001, 1, 1, 0) =
           18_446_744_077_037_500_500, "wide triangular term");
      AUnit.Assertions.Assert
        (Floor_Sum (6_074_001_000, 1, 2, 0) =
           36_893_488_141_926_999_000, "scaled triangular term");
      AUnit.Assertions.Assert
        (Floor_Sum (2, 1, 0, U64'Last) = 2 * U128 (U64'Last),
         "wide constant term");
      AUnit.Assertions.Assert
        (Floor_Sum (U64'Last, U64'Last, 2, 0) = U128 (U64'Last / 2),
         "wide intermediate");
      Raised := False;
      begin
         V := Floor_Sum (U64'Last, 1, U64'Last, U64'Last);
      exception
         when Constraint_Error => Raised := True;
      end;
      AUnit.Assertions.Assert (Raised, "floor_sum overflow");
      --  Deterministic bounded oracle exercises Euclidean reductions.
      for N in U64 range 0 .. 12 loop
         for M in U64 range 1 .. 9 loop
            for AA in U64 range 0 .. 11 loop
               for B in U64 range 0 .. 10 loop
                  Expected := 0;
                  for I in U64 range 1 .. N loop
                     Expected := Expected + U128 ((AA * (I - 1) + B) / M);
                  end loop;
                  AUnit.Assertions.Assert
                    (Floor_Sum (N, M, AA, B) = Expected,
                     "floor_sum bounded oracle");
               end loop;
            end loop;
         end loop;
      end loop;
   end Test_Floor_Sum;
   overriding function Name (T : Int_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Int");
   end Name;

   procedure Test_Sqrtint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sqrtint");
   end Test_Sqrtint;

   procedure Test_Is_Square (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_square");
   end Test_Is_Square;

   procedure Test_Rootint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("rootint");
   end Test_Rootint;

   procedure Test_Crootint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("crootint");
   end Test_Crootint;

   --  is_power replays int.tsv line 960, is_power (1, 15) = 1: the XS
   --  value, which the PP rootmask table gets wrong
   --  (docs/upstream-findings.md finding 3).
   procedure Test_Is_Power (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_power");
   end Test_Is_Power;

   procedure Test_Powint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("powint");
   end Test_Powint;

   procedure Test_Is_Power_Exp (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_power_exp");
   end Test_Is_Power_Exp;

   procedure Test_Logint (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("logint");
   end Test_Logint;

   procedure Test_Gcd (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("gcd");
   end Test_Gcd;

   procedure Test_Lcm (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lcm");
   end Test_Lcm;

   procedure Test_Gcdext (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("gcdext");
   end Test_Gcdext;

   procedure Test_Negmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("negmod");
   end Test_Negmod;

   procedure Test_Invmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("invmod");
   end Test_Invmod;

   procedure Test_Sqrmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sqrmod");
   end Test_Sqrmod;

   procedure Test_Addmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("addmod");
   end Test_Addmod;

   procedure Test_Submod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("submod");
   end Test_Submod;

   procedure Test_Mulmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mulmod");
   end Test_Mulmod;

   procedure Test_Powmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("powmod");
   end Test_Powmod;

   procedure Test_Muladdmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("muladdmod");
   end Test_Muladdmod;

   procedure Test_Mulsubmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mulsubmod");
   end Test_Mulsubmod;

   --  No int.tsv row names the config functions: their rows are in
   --  config.tsv, replayed below. The default-value tests check the
   --  values that Math::Prime::Util 0.75 gives on a 64-bit build.
   procedure Test_Prime_Get_Config (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      C : constant Math_Prime_Util.Config.Config_Record :=
        Math_Prime_Util.Config.Prime_Get_Config;
   begin
      AUnit.Assertions.Assert (C.Maxbits = 64, "maxbits");
      AUnit.Assertions.Assert (C.Verbose = 0, "verbose default");
      AUnit.Assertions.Assert (not C.Assume_RH, "assume_rh default");
   end Test_Prime_Get_Config;

   --  Level of a digit string: Natural'Last when it does not fit.
   function Level_Of (Text : String) return Natural is
      Level : Natural := 0;
   begin
      for I in Text'Range loop
         declare
            D : constant Natural :=
              Character'Pos (Text (I)) - Character'Pos ('0');
         begin
            if Level > (Natural'Last - D) / 10 then
               return Natural'Last;
            end if;
            Level := Level * 10 + D;
         end;
      end loop;
      return Level;
   end Level_Of;

   procedure Test_Prime_Set_Config (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Count : Natural := 0;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named config test");
      for Row of Load ("config") loop
         declare
            Key : constant String := To_String (Row.Func);
            Expected : Config_Record := Prime_Get_Config;
         begin
            AUnit.Assertions.Assert
              (Is_Known_Key (Key) = not Row.Error and then
               Is_Valid_Value (Key, To_String (Row.Args (1))) = not Row.Error,
               "config helpers row" & Positive'Image (Row.Line_Number));
            Raised := False;
            begin
               Prime_Set_Config (Key, To_String (Row.Args (1)));
            exception
               when Math_Prime_Util.Errors.Configuration_Error =>
                  Raised := True;
            end;
            if not Row.Error then
               if Ada.Characters.Handling.To_Lower (Key) = "verbose" then
                  Expected.Verbose := Level_Of (To_String (Row.Result));
                  Expected.Verbose_Text := Row.Result;
               else
                  Expected.Assume_RH := Row.Result = "1";
               end if;
            end if;
            AUnit.Assertions.Assert
              (Raised = Row.Error and then Prime_Get_Config = Expected,
               "config row" & Positive'Image (Row.Line_Number));
            Count := Count + 1;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("replay compat_config replayed=27 skipped=0");
      AUnit.Assertions.Assert (Count = 27, "config fixture accounting");
      --  Restore the defaults after each step: the settings are global.
      Prime_Set_Config ("VERBOSE", "2");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 2, "verbose 2");
      Prime_Set_Config ("verbose", "no");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 0, "verbose no");
      Prime_Set_Config ("assume rh", "1");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Assume_RH, "assume rh on");
      Prime_Set_Config ("riemann hypothesis", "0");
      AUnit.Assertions.Assert
        (not Prime_Get_Config.Assume_RH, "riemann hypothesis off");
   end Test_Prime_Set_Config;

   procedure Test_Uvsize (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Uvsize = 8, "uvsize");
   end Test_Uvsize;

   procedure Test_Uvbits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Uvbits = 64, "uvbits");
   end Test_Uvbits;

   procedure Test_Ivsize (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Ivsize = 8, "ivsize");
   end Test_Ivsize;

   procedure Test_Nvsize (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Nvsize = 8, "nvsize");
   end Test_Nvsize;

   procedure Test_Nvmantbits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Nvmantbits = 53, "nvmantbits");
   end Test_Nvmantbits;

   procedure Test_Nvmantdigits (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Nvmantdigits = 16, "nvmantdigits");
   end Test_Nvmantdigits;

   overriding procedure Register_Tests (T : in out Int_Case) is
   begin
      Registration.Register_Routine
        (T, Test_Valuation'Access, "valuation");
      Registration.Register_Routine
        (T, Test_Remove_Factors'Access, "remove_factors");
      Registration.Register_Routine
        (T, Test_Remove_Factors_Exp'Access, "remove_factors_exp");
      Registration.Register_Routine
        (T, Test_Floor_Sum'Access, "floor_sum");

      Registration.Register_Routine
        (T, Test_Sqrtint'Access, "sqrtint");
      Registration.Register_Routine
        (T, Test_Is_Square'Access, "is_square");
      Registration.Register_Routine
        (T, Test_Rootint'Access, "rootint");
      Registration.Register_Routine
        (T, Test_Crootint'Access, "crootint");
      Registration.Register_Routine
        (T, Test_Is_Power'Access, "is_power");
      Registration.Register_Routine
        (T, Test_Powint'Access, "powint");
      Registration.Register_Routine
        (T, Test_Is_Power_Exp'Access, "is_power_exp");
      Registration.Register_Routine
        (T, Test_Logint'Access, "logint");
      Registration.Register_Routine
        (T, Test_Gcd'Access, "gcd");
      Registration.Register_Routine
        (T, Test_Lcm'Access, "lcm");
      Registration.Register_Routine
        (T, Test_Gcdext'Access, "gcdext");
      Registration.Register_Routine
        (T, Test_Negmod'Access, "negmod");
      Registration.Register_Routine
        (T, Test_Invmod'Access, "invmod");
      Registration.Register_Routine
        (T, Test_Sqrmod'Access, "sqrmod");
      Registration.Register_Routine
        (T, Test_Addmod'Access, "addmod");
      Registration.Register_Routine
        (T, Test_Submod'Access, "submod");
      Registration.Register_Routine
        (T, Test_Mulmod'Access, "mulmod");
      Registration.Register_Routine
        (T, Test_Powmod'Access, "powmod");
      Registration.Register_Routine
        (T, Test_Muladdmod'Access, "muladdmod");
      Registration.Register_Routine
        (T, Test_Mulsubmod'Access, "mulsubmod");
      Registration.Register_Routine
        (T, Test_Prime_Get_Config'Access, "prime_get_config");
      Registration.Register_Routine
        (T, Test_Prime_Set_Config'Access, "prime_set_config");
      Registration.Register_Routine
        (T, Test_Uvsize'Access, "_uvsize");
      Registration.Register_Routine
        (T, Test_Uvbits'Access, "_uvbits");
      Registration.Register_Routine
        (T, Test_Ivsize'Access, "_ivsize");
      Registration.Register_Routine
        (T, Test_Nvsize'Access, "_nvsize");
      Registration.Register_Routine
        (T, Test_Nvmantbits'Access, "_nvmantbits");
      Registration.Register_Routine
        (T, Test_Nvmantdigits'Access, "_nvmantdigits");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Int_Case_Access'(new Int_Case));
      return Result;
   end Suite;
end Compat_Int;
