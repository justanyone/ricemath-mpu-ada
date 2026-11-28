with Ada.Assertions;
with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Int;
with Math_Prime_Util.Rational;

package body Compat_Range_Helpers is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Int;
   use Math_Prime_Util.Rational;
   use type U64;
   use type AUnit.Message_String;

   type Helper_Case is new Test_Case with null record;
   type Helper_Access is access all Helper_Case;
   overriding function Name (T : Helper_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Helper_Case);

   procedure Fixtures (T : in out Test_Case'Class) is
      Rows : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), "farey_len");
      Count : Natural := 0;
      N, Expected : U64;
      R : Optional_U64;
      Raised : Boolean;
   begin
      Assert (T.Name /= null, "named helper case");
      for C of Rows loop
         Assert (Parse_U64 (To_String (C.Args (1)), N), "farey order");
         if C.Error then
            Raised := False;
            begin
               R := Farey_Len (N);
            exception
               when Ada.Assertions.Assertion_Error => Raised := True;
            end;
            Assert (Raised, "farey_len error row" & C.Line_Number'Image);
         else
            R := Farey_Len (N);
            Assert (Parse_U64 (To_String (C.Result), Expected),
                    "farey length");
            Assert (R.Defined and then R.Value = Expected,
                    "farey_len row" & C.Line_Number'Image);
         end if;
         Count := Count + 1;
      end loop;
      Assert (Count = Natural (Rows.Length) and then Count = 31,
              "all farey_len fixtures replayed");
      Ada.Text_IO.Put_Line
        ("replay compat_range_helpers replayed=" &
         Ada.Strings.Fixed.Trim (Count'Image, Ada.Strings.Both) &
         " skipped=0");
   end Fixtures;

   procedure Farey_Members (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named helper case");
      for N in 1 .. 60 loop
         declare
            Values : constant Fraction_Array := Farey (N);
         begin
            Assert (Farey_Len (U64 (N)).Value = U64 (Values'Length),
                    "farey length matches array");
            for I in Values'Range loop
               Assert (Farey_Nth (U64 (N), U64 (I - 1)) = Values (I),
                       "farey nth order" & N'Image & " index" & I'Image);
            end loop;
         end;
      end loop;
      Assert (not Farey_Len (7_790_208_951).Defined, "farey overflow");
      Assert (not Farey_Len (U64'Last).Defined, "farey huge order");
      Assert (Farey_Nth (1_000_000, 0) = (0, 1, True),
              "maximum order zero index");
      Assert (Farey_Nth (1_000_000, 1) = (1, 1_000_000, True),
              "maximum order first positive member");
   end Farey_Members;

   procedure Check_Roots (N : U64) is
      R, Power : Optional_U64;
      Root : U64;
   begin
      R := Is_Square_Root (N);
      Root := Sqrtint (N);
      Assert (R.Defined = (Root * Root = N), "square root defined");
      if R.Defined then
         Assert (R.Value = Root, "square root value");
      end if;
      for K in U64 range 1 .. 8 loop
         Root := Rootint (N, K);
         Power := Powint (Root, K);
         R := Is_Power_Root (N, K);
         Assert (R.Defined = (Power.Defined and then Power.Value = N),
                 "power root defined N" & N'Image & " K" & K'Image);
         if R.Defined then
            Assert (R.Value = Root, "power root value");
         end if;
      end loop;
   end Check_Roots;

   procedure Roots (T : in out Test_Case'Class) is
      Inputs : constant array (Positive range <>) of U64 :=
        [2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1,
         (2 ** 32 - 1) ** 2 - 1, (2 ** 32 - 1) ** 2,
         (2 ** 32 - 1) ** 2 + 1, U64'Last];
   begin
      Assert (T.Name /= null, "named helper case");
      for N in U64 range 0 .. 5000 loop
         Check_Roots (N);
      end loop;
      for N of Inputs loop
         Check_Roots (N);
      end loop;
      Assert (Is_Power_Root (0, U64'Last).Value = 0, "zero huge power");
      Assert (Is_Power_Root (1, U64'Last).Value = 1, "one huge power");
      Assert (not Is_Power_Root (2, U64'Last).Defined, "huge power");
      Assert (Is_Power_Root (2 ** 63, 63).Value = 2, "largest exponent");
      Assert (not Is_Power_Root (2 ** 63, 64).Defined, "exponent limit");
   end Roots;

   procedure Ranges (T : in out Test_Case'Class) is
      use Math_Prime_Util.Arith;
      Inputs : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 2 ** 32 - 1, 2 ** 63 - 1, U64'Last - 20];
   begin
      Assert (T.Name /= null, "named helper case");
      for Low of Inputs loop
         declare
            Phi : constant U64_Vectors.Vector :=
              Euler_Phi_Range (Low, Low + 20);
            Mu : constant Sign_Vectors.Vector :=
              Moebius_Range (Low, Low + 20);
         begin
            Assert (Natural (Phi.Length) = 21 and then
                    Natural (Mu.Length) = 21, "inclusive range length");
            for I in 0 .. 20 loop
               Assert (Phi.Element (I) = Euler_Phi
                         (Math_Prime_Util.Int.I128 (Low + U64 (I))),
                       "range phi agrees with scalar");
               Assert (Mu.Element (I) = Moebius
                         (Math_Prime_Util.Int.I128 (Low + U64 (I))),
                       "range mu agrees with scalar");
            end loop;
         end;
      end loop;
   end Ranges;

   procedure Contracts (T : in out Test_Case'Class) is
      Raised : Boolean;
      R : Optional_U64;
      F : Fraction;
      Phi : Math_Prime_Util.Arith.U64_Vectors.Vector;
      Mu : Math_Prime_Util.Arith.Sign_Vectors.Vector;
   begin
      Assert (T.Name /= null, "named helper case");
      for I in 1 .. 6 loop
         Raised := False;
         begin
            case I is
               when 1 => R := Is_Power_Root (16, 0);
               when 2 => F := Farey_Nth (0, 0);
               when 3 => F := Farey_Nth (1_000_001, 0);
               when 4 => F := Farey_Nth (3, 5);
               when 5 =>
                  Phi := Math_Prime_Util.Arith.Euler_Phi_Range (2, 1);
               when 6 =>
                  Mu := Math_Prime_Util.Arith.Moebius_Range
                    (0, 100_000_000);
            end case;
         exception
            when Ada.Assertions.Assertion_Error => Raised := True;
         end;
         Assert (Raised, "invalid helper input accepted" & I'Image &
                 R.Defined'Image & F.Defined'Image &
                 Phi.Length'Image & Mu.Length'Image);
      end loop;
   end Contracts;

   procedure All_Helpers (T : in out Test_Case'Class) is
      use type Ada.Real_Time.Time;
      Start : constant Ada.Real_Time.Time := Ada.Real_Time.Clock;
      Elapsed : Duration;
   begin
      Fixtures (T);
      Farey_Members (T);
      Roots (T);
      Ranges (T);
      Contracts (T);
      Elapsed := Ada.Real_Time.To_Duration (Ada.Real_Time.Clock - Start);
      Ada.Text_IO.Put_Line ("range helpers seconds=" & Elapsed'Image);
      Assert (Elapsed < 60.0, "helper unit must run in under 60 seconds");
   end All_Helpers;

   overriding function Name (T : Helper_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_Range_Helpers"));

   overriding procedure Register_Tests (T : in out Helper_Case) is
   begin
      Registration.Register_Routine (T, All_Helpers'Access, "all helpers");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
      Item : constant Helper_Access := new Helper_Case;
   begin
      Result.Add_Test (Item);
      return Result;
   end Suite;
end Compat_Range_Helpers;
