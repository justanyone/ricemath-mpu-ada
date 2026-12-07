with Ada.Tags;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Families;
with Test_Timing;
package body Compat_Top_Lucky is
   use AUnit.Simple_Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   type Fixture_Case is new Test_Case with null record;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String;
   overriding procedure Run_Test (T : in out Fixture_Case) is
      use Math_Prime_Util;
      use Math_Prime_Util.Families;
      Count : Natural := 0;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      for C of Load ("native_top_lucky") loop
         declare
            Name : constant String := To_String (C.Func);
            Arg : constant U64 := U64'Value (To_String (C.Args (1)));
            Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
            Elapsed : Duration;
         begin
            AUnit.Assertions.Assert
              ((if Name = "is_lucky" then not C.Error and then
                Is_Lucky (Arg) = (C.Result = "1")
                elsif Name = "is_ramanujan_prime" then not C.Error and then
                Is_Ramanujan_Prime (Arg) = (C.Result = "1")
                elsif Name = "nth_ramanujan_prime" then C.Error and then
                not Nth_Ramanujan_Prime (Arg).Defined
                else C.Error and then not Nth_Twin_Prime (Arg).Defined),
               "top lucky row" & Positive'Image (C.Line_Number));
            Elapsed := Test_Timing.Wall_Seconds (Start);
            --  The design budget of a Ramanujan row is a few seconds;
            --  the test only asserts the processor time limit.
            Ada.Text_IO.Put_Line
              ("top lucky row" & Positive'Image (C.Line_Number) & " " &
               Name & " seconds=" & Duration'Image (Elapsed));
            Ada.Text_IO.Put_Line
              ("processor seconds="
               & Duration'Image (Test_Timing.Processor_Seconds (Start)));
            AUnit.Assertions.Assert
              (Test_Timing.Processor_Seconds (Start)
               < Test_Timing.Limit_Seconds,
               "top lucky row time" & Positive'Image (C.Line_Number));
            Count := Count + 1;
         end;
      end loop;
      AUnit.Assertions.Assert (Count = 10, "top lucky fixture accounting");
      Ada.Text_IO.Put_Line ("replay compat_top_lucky replayed=10 skipped=0");
   end Run_Test;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String is
     (AUnit.Format (Ada.Tags.Expanded_Name (Fixture_Case'Class (T)'Tag)));
   type Case_Access is access all Fixture_Case;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Case_Access'(new Fixture_Case));
      return Result;
   end Suite;
end Compat_Top_Lucky;
