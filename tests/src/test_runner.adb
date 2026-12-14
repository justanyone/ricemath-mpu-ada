with Ada.Command_Line;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with AUnit;
with AUnit.Options;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Filters;
with All_Suites;
with Part_Filter;
with Test_Timing;

--  Run all tests, or the AUnit name prefix in the first argument.
--  `--part I N` (1 <= I <= N <= 64) runs only the test routines of part I
--  of N (Part_Filter.Part_Of of the full name) and then prints its
--  processor and wall-clock seconds. `--list-parts N` prints one
--  line `<part> <full name>` for each test routine, runs no test and exits
--  0. A bad part argument prints one line on standard error and exits 1.
--  Report failed assertions and errors through the process exit status.
procedure Test_Runner is
   package CL renames Ada.Command_Line;
   use type AUnit.Status;
   function Run is new AUnit.Run.Test_Runner_With_Status (All_Suites.Suite);

   --  The value of a part argument, or 0 when it is not a number from 1 to
   --  Part_Filter.Max_Parts written without a leading zero.
   function Part_Value (Image : String) return Natural is
      Value : Natural := 0;
   begin
      if Image'Length not in 1 .. 2 or else Image (Image'First) = '0' then
         return 0;
      end if;
      for C of Image loop
         if C not in '0' .. '9' then
            return 0;
         end if;
         Value := Value * 10 + (Character'Pos (C) - Character'Pos ('0'));
      end loop;
      return (if Value <= Part_Filter.Max_Parts then Value else 0);
   end Part_Value;

   procedure Fail (Message : String) is
   begin
      Ada.Text_IO.Put_Line
        (Ada.Text_IO.Standard_Error, "test_runner: " & Message);
      CL.Set_Exit_Status (CL.Failure);
   end Fail;

   procedure Run_Tests (Options : AUnit.Options.AUnit_Options) is
      Reporter : AUnit.Reporter.Text.Text_Reporter;
   begin
      if Run (Reporter, Options) /= AUnit.Success then
         CL.Set_Exit_Status (CL.Failure);
      end if;
   end Run_Tests;

   procedure Run_Part (I, N : Part_Filter.Part_Count) is
      Filter : aliased Part_Filter.Filter;
      Options : AUnit.Options.AUnit_Options := AUnit.Options.Default_Options;
      Watch : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
   begin
      Filter.Part := I;
      Filter.Count := N;
      Options.Filter := Filter'Unchecked_Access;
      Run_Tests (Options);
      Ada.Text_IO.Put_Line
        ("test_runner part" & I'Image & " of" & N'Image
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Watch))
         & " wall seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Watch)));
   end Run_Part;

   procedure List_Parts (N : Part_Filter.Part_Count) is
      Names : aliased Part_Filter.Name_Lists.Vector;
      Lister : aliased Part_Filter.List_Filter (Names'Access);
      Silent : Part_Filter.Silent_Reporter;
      Options : AUnit.Options.AUnit_Options := AUnit.Options.Default_Options;
   begin
      Options.Filter := Lister'Unchecked_Access;
      if Run (Silent, Options) /= AUnit.Success then
         Fail ("--list-parts: the walk over the tests failed");
      end if;
      for Name of Names loop
         Ada.Text_IO.Put_Line
           (Ada.Strings.Fixed.Trim
              (Part_Filter.Part_Count'Image (Part_Filter.Part_Of (Name, N)),
               Ada.Strings.Left)
            & " " & Name);
      end loop;
   end List_Parts;

   Prefix : aliased AUnit.Test_Filters.Name_Filter;
   Options : AUnit.Options.AUnit_Options := AUnit.Options.Default_Options;
begin
   if CL.Argument_Count > 0 and then CL.Argument (1) = "--part" then
      if CL.Argument_Count /= 3
        or else Part_Value (CL.Argument (2)) = 0
        or else Part_Value (CL.Argument (3)) = 0
        or else Part_Value (CL.Argument (2)) > Part_Value (CL.Argument (3))
      then
         Fail ("--part needs two numbers I N with 1 <= I <= N <= 64");
      else
         Run_Part
           (Part_Value (CL.Argument (2)), Part_Value (CL.Argument (3)));
      end if;
   elsif CL.Argument_Count > 0 and then CL.Argument (1) = "--list-parts" then
      if CL.Argument_Count /= 2 or else Part_Value (CL.Argument (2)) = 0 then
         Fail ("--list-parts needs one number N with 1 <= N <= 64");
      else
         List_Parts (Part_Value (CL.Argument (2)));
      end if;
   else
      if CL.Argument_Count > 0 then
         AUnit.Test_Filters.Set_Name (Prefix, CL.Argument (1));
         Options.Filter := Prefix'Unchecked_Access;
      end if;
      Run_Tests (Options);
   end if;
end Test_Runner;
