with Ada.Assertions;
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
with Test_Timing;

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

   procedure Check_Roots (N : U64) is
      R, Power : Optional_U64;
      Root : U64;
   begin
      R := Is_Square_Root (N);
      Root := Sqrtint (N);
      Assert (R = (if Root * Root = N then (True, Root)
                   else (Defined => False)), "square root");
      for K in U64 range 1 .. 8 loop
         Root := Rootint (N, K);
         Power := Powint (Root, K);
         R := Is_Power_Root (N, K);
         Assert (R = (if Power.Defined and then Power.Value = N then
                        (True, Root) else (Defined => False)),
                 "power root N" & N'Image & " K" & K'Image);
      end loop;
   end Check_Roots;

   procedure All_Helpers (T : in out Test_Case'Class) is
      use Math_Prime_Util.Arith;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Rows : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), "farey_len");
      Count : Natural := 0;
      N : U64;
      R : Math_Prime_Util.Int.Optional_U64;
      F : Fraction;
      Phi : U64_Vectors.Vector;
      Mu : Sign_Vectors.Vector;
      Raised : Boolean;
      Inputs : constant array (Positive range <>) of U64 :=
        [2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1,
         (2 ** 32 - 1) ** 2 - 1, (2 ** 32 - 1) ** 2,
         (2 ** 32 - 1) ** 2 + 1, U64'Last];
      Range_Inputs : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 2 ** 32 - 1, 2 ** 63 - 1, U64'Last - 20];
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
            Assert (R.Defined and then
                    R.Value = U64'Value (To_String (C.Result)),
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
      declare
         Big_N : constant U64 := 1_000_000;
         Big_Len : constant U64 := Farey_Len (Big_N).Value;
         Mid_Index : constant U64 := 150_000_000_000;
         T0 : Test_Timing.Stopwatch;
         Mid : Fraction;
         Last : Fraction;
         Seconds : Duration;
      begin
         T0 := Test_Timing.Start_Watch;
         Mid := Farey_Nth (Big_N, Mid_Index);
         Seconds := Test_Timing.Wall_Seconds (T0);
         Ada.Text_IO.Put_Line
           ("farey_nth 150000000000 seconds=" & Duration'Image (Seconds));
         Assert (Mid.Defined and then Mid.Den in 1 .. Big_N and then
                 Mid.Num >= 0 and then Mid.Num <= Arith.I128 (Mid.Den),
                 "large index member is in range");
         Assert (Int.Gcd (U64 (Mid.Num), Mid.Den) = 1,
                 "large index member is reduced");
         Assert (Farey_Rank (Natural (Big_N), U64 (Mid.Num), Mid.Den) =
                   Mid_Index, "large index member has the asked rank");
         Ada.Text_IO.Put_Line
           ("processor seconds="
            & Duration'Image (Test_Timing.Processor_Seconds (T0)));
         Assert (Test_Timing.Processor_Seconds (T0)
                 < Test_Timing.Limit_Seconds, "large index time");
         T0 := Test_Timing.Start_Watch;
         Last := Farey_Nth (Big_N, Big_Len - 1);
         Seconds := Test_Timing.Wall_Seconds (T0);
         Ada.Text_IO.Put_Line
           ("farey_nth last seconds=" & Duration'Image (Seconds));
         Assert (Last = (1, 1, True), "last member of the maximum order");
         Ada.Text_IO.Put_Line
           ("processor seconds="
            & Duration'Image (Test_Timing.Processor_Seconds (T0)));
         Assert (Test_Timing.Processor_Seconds (T0)
                 < Test_Timing.Limit_Seconds, "last index time");
      end;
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
      for Low of Range_Inputs loop
         Phi := Euler_Phi_Range (Low, Low + 20);
         Mu := Moebius_Range (Low, Low + 20);
         for I in 0 .. 20 loop
            Assert (Phi.Element (I) = Euler_Phi (Arith.I128 (Low + U64 (I))),
                    "range phi agrees with scalar");
            Assert (Mu.Element (I) = Moebius (Arith.I128 (Low + U64 (I))),
                    "range mu agrees with scalar");
         end loop;
      end loop;
      for I in 1 .. 6 loop
         Raised := False;
         begin
            case I is
               when 1 => R := Is_Power_Root (16, 0);
               when 2 => F := Farey_Nth (0, 0);
               when 3 => F := Farey_Nth (1_000_001, 0);
               when 4 => F := Farey_Nth (3, 5);
               when 5 => Phi := Euler_Phi_Range (2, 1);
               when 6 => Mu := Moebius_Range (0, 100_000_000);
            end case;
         exception
            when Ada.Assertions.Assertion_Error => Raised := True;
         end;
         Assert (Raised, "invalid helper input accepted" & I'Image &
                 R.Defined'Image & F.Defined'Image &
                 Phi.Length'Image & Mu.Length'Image);
      end loop;
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "helper unit must run in under 60 seconds");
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
   begin
      Result.Add_Test (Helper_Access'(new Helper_Case));
      return Result;
   end Suite;
end Compat_Range_Helpers;
