with Test_Timing;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Primality;

package body Compat_Catalan_Scale is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use type AUnit.Message_String;

   --  The design budget of the row is under 60 s for 100003 ** 2 on an
   --  idle box (about 45 s; the code before the row needed 188 s and
   --  7.1 GB). The budget is a comment and the printed measure only. The
   --  assertion is a guard against a hang: a limit on the processor time of
   --  the test process (Test_Timing.Limit_Seconds), because the wall-clock
   --  time of a loaded gate box has been 55 s for the prime square.

   type Scale_Case is new Test_Case with null record;
   type Scale_Access is access all Scale_Case;
   overriding function Name (T : Scale_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Scale_Case);

   --  The fixture result of is_catalan_pseudoprime for the decimal text.
   function Fixture_Result (Text : String) return Boolean is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("primality"), "is_catalan_pseudoprime");
   begin
      for I in 1 .. Natural (Cases.Length) loop
         if To_String (Cases.Element (I).Args.Element (1)) = Text then
            return To_String (Cases.Element (I).Result) = "1";
         end if;
      end loop;
      Assert (False, "missing fixture row " & Text);
      return False;
   end Fixture_Result;

   --  Run the function on the decimal text, print the time, compare.
   procedure Check (Text : String) is
      N : U64;
      Start : Test_Timing.Stopwatch;
      Result : Boolean;
   begin
      Assert (Parse_U64 (Text, N), "parse " & Text);
      Start := Test_Timing.Start_Watch;
      Result := Primality.Is_Catalan_Pseudoprime (N);
      Ada.Text_IO.Put_Line
        ("catalan scale " & Text & " seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start))
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              Text & " ends under the hang guard");
      Assert (Result = Fixture_Result (Text), Text & " equals the fixture");
   end Check;

   --  Criterion 1: 100003 ** 2.
   procedure Prime_Square (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named prime square");
      Check ("10000600009");
   end Prime_Square;

   --  Criterion 2: 4294967291 * 4294967279.
   procedure Large_Semiprime (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named semiprime");
      Check ("18446743979220271189");
   end Large_Semiprime;

   overriding function Name (T : Scale_Case) return AUnit.Message_String
   is (AUnit.Format ("Compat_Catalan_Scale"));

   overriding procedure Register_Tests (T : in out Scale_Case) is
   begin
      Registration.Register_Routine
        (T, Prime_Square'Access, "prime square 100003 ** 2");
      Registration.Register_Routine
        (T, Large_Semiprime'Access, "semiprime near 2**64");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Scale_Access'(new Scale_Case));
      return Result;
   end Suite;
end Compat_Catalan_Scale;
