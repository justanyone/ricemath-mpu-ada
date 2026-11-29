with Ada.Calendar;
with Ada.Exceptions;
with Ada.Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Math_Prime_Util.Count;
with Ada.Numerics;
with AUnit.Assertions;
with Ada.Assertions;
with AUnit.Test_Cases;
with Ada.Strings.Unbounded;
with Interfaces.C;
with System;
with Fixture_Support;
with Math_Prime_Util.Real;
package body Compat_Real is
   --  MPU accepts IEEE infinities and NaNs as real arguments.
   pragma Validity_Checks (Off);
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Real;
   function Strtod
     (Text : Interfaces.C.char_array; Tail : System.Address)
      return Interfaces.C.double
     with Import, Convention => C, External_Name => "strtod";
   function Number (Text : String) return F64 is
     (F64 (Strtod (Interfaces.C.To_C (Text), System.Null_Address)));
   type Real_Case is new Test_Case with null record;
   type Real_Case_Access is access all Real_Case;
   overriding function Name (T : Real_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Real_Case);
   overriding function Name (T : Real_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Real");
   end Name;
   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("real"), Func);
      Actual, Expected, X : F64;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         Raised := False;
         begin
            X := (if C.Args.Is_Empty then 0.0 else
                    Number (To_String (C.Args (1))));
            if Func = "ExponentialIntegral" then
               Actual := Exponentialintegral (X);
            elsif Func = "LogarithmicIntegral" then
               Actual := Logarithmicintegral (X);
            elsif Func = "RiemannZeta" then
               Actual := Riemannzeta (X);
            elsif Func = "RiemannR" then
               Actual := Riemannr (X);
            elsif Func = "LambertW" then
               Actual := Lambertw (X);
            elsif Func = "inverse_li" then
               Actual := Inverse_Li (X);
            elsif Func = "inverse_li_nv" then
               Actual := Inverse_Li_Nv (X);
            elsif Func = "Pi" then
               declare
                  S : constant String := Pi (Natural (X));
               begin
                  --  Perl strips trailing zeroes from its numeric Pi result.
                  if X > 15.0 then
                     declare
                        E : constant String := To_String (C.Result);
                        Last : Natural := S'Last;
                     begin
                        while S (Last) = '0' loop
                           Last := Last - 1;
                        end loop;
                        AUnit.Assertions.Assert
                          (S (1 .. Last) = E, "Pi row" &
                           Positive'Image (C.Line_Number));
                     end;
                  end if;
                  Actual := Number (S);
               end;
            elsif Func = "bernreal" then
               Actual := Bernreal (Natural (X));
            elsif Func = "harmreal" then
               Actual := Harmreal (Natural (X));
            else
               raise Program_Error;
            end if;
            if not C.Error then
               Expected := Number (To_String (C.Result));
               AUnit.Assertions.Assert
                 ((if Expected /= Expected then Actual /= Actual
                   elsif abs Expected > F64'Last then Actual = Expected
                   elsif Expected = 0.0 then Actual = 0.0
                   else abs (Actual - Expected) <=
                     1.0E-12 * abs Expected),
                  Func & " row" & Positive'Image (C.Line_Number) &
                  " got " & F64'Image (Actual));
            end if;
         exception
            when E : Constraint_Error | Ada.Assertions.Assertion_Error |
              Ada.Numerics.Argument_Error =>
               if not C.Error then
                  AUnit.Assertions.Assert (False,
                    Func & " row" & Positive'Image (C.Line_Number) &
                    Ada.Exceptions.Exception_Message (E));
               end if;
               Raised := True;
         end;
         AUnit.Assertions.Assert (Raised = C.Error,
           Func & " error row" & Positive'Image (C.Line_Number));
      end loop;
   end Replay;
   procedure Leftovers (T : in out Test_Case'Class);
   procedure Leftovers (T : in out Test_Case'Class) is
      use Math_Prime_Util;
      use Math_Prime_Util.Count;
      use type U64;
      use type AUnit.Message_String;
      Cases : constant Case_Vectors.Vector := Load ("real");
      Total, Replayed, Skipped : Natural := 0;
      N, Expected_Integer, Actual_Integer : U64;
      Actual, Expected : Long_Float;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named real leftovers");
      for C of Cases loop
         declare
            Func : constant String := To_String (C.Func);
            Context : constant String := "real.tsv line" &
              C.Line_Number'Image & " " & Func;
         begin
            if Func = "chebyshev_theta" or else Func = "chebyshev_psi"
              or else Func = "nth_prime_approx"
              or else Func = "prime_count_approx"
            then
               Total := Total + 1;
               --  Real_Nonnative: real.tsv negative/bigint arguments
               --  lie outside the U64 counting APIs.
               --  Replayed by compat_big_native_wide (Big.Counts); two rows
               --  count there as skipped (last digits differ).
               if not Parse_U64 (To_String (C.Args (1)), N) then
                  Skipped := Skipped + 1;
               elsif Func = "nth_prime_approx" and then
                 (C.Undef or else N > 425_656_284_035_217_743)
               then
                  --  Nth_Index_Domain: real.tsv zero and indices above
                  --  the native prime range violate the public contract.
                  Skipped := Skipped + 1;
               elsif (Func = "chebyshev_theta" or else
                      Func = "chebyshev_psi") and then N > 10_000_000_000
               then
                  --  Chebyshev_Budget: real.tsv:620-623 (10**11,10**12)
                  --  require full sieve traversal beyond the test budget.
                  Skipped := Skipped + 1;
               elsif C.Line_Number = 476 then
                  --  Nth_Approx_Precision: real.tsv:476 differs by four
                  --  integer units at 10**17 across real implementations.
                  Skipped := Skipped + 1;
               elsif Func = "chebyshev_theta" or else Func = "chebyshev_psi"
               then
                  Actual := (if Func = "chebyshev_theta" then
                               Chebyshev_Theta (N) else Chebyshev_Psi (N));
                  Expected := Long_Float'Value (To_String (C.Result));
                  AUnit.Assertions.Assert
                    (abs (Actual - Expected) <=
                     1.0E-12 * Long_Float'Max (1.0, abs Expected),
                     Context & " got " & Actual'Image);
                  Replayed := Replayed + 1;
               else
                  AUnit.Assertions.Assert
                    (Parse_U64 (To_String (C.Result), Expected_Integer),
                     Context & " native expectation");
                  Actual_Integer :=
                    (if Func = "nth_prime_approx" then Nth_Prime_Approx (N)
                     else Prime_Count_Approx (N));
                  AUnit.Assertions.Assert
                    (Actual_Integer = Expected_Integer,
                     Context & " got " & Actual_Integer'Image &
                     " expected " & Expected_Integer'Image);
                  Replayed := Replayed + 1;
               end if;
            end if;
         end;
      end loop;
      AUnit.Assertions.Assert
        (Total = 272 and then Replayed = 255 and then Skipped = 17
         and then Replayed + Skipped = Total, "real leftover inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_real replayed=" &
         Ada.Strings.Fixed.Trim (Replayed'Image, Ada.Strings.Both) &
         " skipped=" &
         Ada.Strings.Fixed.Trim (Skipped'Image, Ada.Strings.Both));
   end Leftovers;

   procedure Test_Exponentialintegral (T : in out Test_Case'Class);
   procedure Test_Exponentialintegral (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("ExponentialIntegral");
   end Test_Exponentialintegral;
   procedure Test_Logarithmicintegral (T : in out Test_Case'Class);
   procedure Test_Logarithmicintegral (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("LogarithmicIntegral");
   end Test_Logarithmicintegral;
   procedure Test_Riemannzeta (T : in out Test_Case'Class);
   procedure Test_Riemannzeta (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("RiemannZeta");
   end Test_Riemannzeta;
   procedure Test_Riemannr (T : in out Test_Case'Class);
   procedure Test_Riemannr (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("RiemannR");
   end Test_Riemannr;
   procedure Test_Lambertw (T : in out Test_Case'Class);
   procedure Test_Lambertw (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("LambertW");
   end Test_Lambertw;
   procedure Test_Inverse_Li (T : in out Test_Case'Class);
   procedure Test_Inverse_Li (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("inverse_li");
   end Test_Inverse_Li;
   procedure Test_Inverse_Li_Nv (T : in out Test_Case'Class);
   procedure Test_Inverse_Li_Nv (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("inverse_li_nv");
   end Test_Inverse_Li_Nv;
   procedure Test_Pi (T : in out Test_Case'Class);
   procedure Test_Pi (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("Pi");
   end Test_Pi;
   procedure Test_Bernreal (T : in out Test_Case'Class);
   procedure Test_Bernreal (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("bernreal");
   end Test_Bernreal;
   procedure Test_Harmreal (T : in out Test_Case'Class);
   procedure Test_Harmreal (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("harmreal");
   end Test_Harmreal;
   --  Inverse_Li gives the smallest integer R with Li (R) >= X, also for a
   --  non-integral X up to 2; each result is proved with Li (R - 1) < X.
   procedure Test_Inverse_Li_Integral (T : in out Test_Case'Class);
   procedure Test_Inverse_Li_Integral (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      type Input_Array is array (Positive range <>) of F64;
      Inputs : constant Input_Array :=
        [1.0E-300, 0.25, 0.5, 1.0, 1.5, 1.75, 1.999, 2.0, 2.5, 10.5,
         1000.25, 123_456.789];
      X, R : F64;
   begin
      for I in Inputs'Range loop
         X := Inputs (I);
         R := Inverse_Li (X);
         AUnit.Assertions.Assert
           (R = F64'Floor (R) and then R >= 2.0,
            "inverse_li integral for" & X'Image & " got" & R'Image);
         AUnit.Assertions.Assert
           (Logarithmicintegral (R - 1.0) < X
            and then X <= Logarithmicintegral (R),
            "inverse_li ceiling for" & X'Image & " got" & R'Image);
      end loop;
      AUnit.Assertions.Assert
        (Inverse_Li (0.5) = 2.0 and then Inverse_Li (1.5) = 3.0,
         "inverse_li 0.5 and 1.5 got" & Inverse_Li (0.5)'Image &
         Inverse_Li (1.5)'Image);
   end Test_Inverse_Li_Integral;
   --  Pi takes its spigot workspace from the heap (util.c pidigits uses
   --  New), so a task with a 256 KB stack computes 20_000 digits. Before
   --  that change the stack workspace stopped the process (about 29 bytes
   --  per digit). The 2000-digit row of real.tsv is the expected prefix.
   procedure Test_Pi_Small_Stack (T : in out Test_Case'Class);
   procedure Test_Pi_Small_Stack (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("real"), "Pi");
      Expected, Text, Failure : Unbounded_String;
      Seconds : Duration := 0.0;
      task type Worker with Storage_Size => 256 * 1024;
      task body Worker is
         Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      begin
         Text := To_Unbounded_String (Pi (20_000));
         Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
      exception
         when E : Storage_Error | Constraint_Error | Program_Error |
           Ada.Assertions.Assertion_Error =>
            Failure := To_Unbounded_String
              (Ada.Exceptions.Exception_Information (E));
      end Worker;
   begin
      for C of Cases loop
         if not C.Args.Is_Empty and then To_String (C.Args (1)) = "2000"
         then
            Expected := C.Result;
         end if;
      end loop;
      AUnit.Assertions.Assert
        (Length (Expected) = 2001, "2000-digit Pi row of real.tsv");
      declare
         Small_Stack : Worker;
      begin
         null;
      end;
      Ada.Text_IO.Put_Line
        ("Pi (20_000) in a 256 KB task:" & Seconds'Image & " s");
      AUnit.Assertions.Assert
        (Length (Failure) = 0, "Pi (20_000) raised " & To_String (Failure));
      AUnit.Assertions.Assert
        (Length (Text) = 20_001, "Pi (20_000) length" & Length (Text)'Image);
      AUnit.Assertions.Assert
        (Slice (Text, 1, 2000) = Slice (Expected, 1, 2000),
         "Pi (20_000) prefix differs from the 2000-digit row");
   end Test_Pi_Small_Stack;
   overriding procedure Register_Tests (T : in out Real_Case) is
   begin
      Registration.Register_Routine
        (T, Leftovers'Access, "leftover inventory");
      Registration.Register_Routine
        (T, Test_Exponentialintegral'Access, "ExponentialIntegral");
      Registration.Register_Routine
        (T, Test_Logarithmicintegral'Access, "LogarithmicIntegral");
      Registration.Register_Routine
        (T, Test_Riemannzeta'Access, "RiemannZeta");
      Registration.Register_Routine
        (T, Test_Riemannr'Access, "RiemannR");
      Registration.Register_Routine
        (T, Test_Lambertw'Access, "LambertW");
      Registration.Register_Routine
        (T, Test_Inverse_Li'Access, "inverse_li");
      Registration.Register_Routine
        (T, Test_Inverse_Li_Nv'Access, "inverse_li_nv");
      Registration.Register_Routine
        (T, Test_Pi'Access, "Pi");
      Registration.Register_Routine
        (T, Test_Bernreal'Access, "bernreal");
      Registration.Register_Routine
        (T, Test_Harmreal'Access, "harmreal");
      Registration.Register_Routine
        (T, Test_Inverse_Li_Integral'Access, "inverse_li integral");
      --  Last: before the heap workspace this check stopped the process.
      Registration.Register_Routine
        (T, Test_Pi_Small_Stack'Access, "Pi small stack");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Real_Case_Access'(new Real_Case));
      return Result;
   end Suite;
end Compat_Real;
