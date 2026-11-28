with AUnit;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Suites;
with Ada.Command_Line;
with Compat_Config;
with Compat_Iter;
with Compat_Modular;
with Compat_Top_Lucky;
with Random_Suite;

--  Run the affected suites together for the fixture replay time budget.
procedure Replay_Runner is
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Compat_Config.Suite);
      Result.Add_Test (Compat_Top_Lucky.Suite);
      Result.Add_Test (Compat_Iter.Suite);
      Result.Add_Test (Compat_Modular.Suite);
      Result.Add_Test (Random_Suite.Suite);
      return Result;
   end Suite;
   function Run is new AUnit.Run.Test_Runner_With_Status (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
   use type AUnit.Status;
begin
   if Run (Reporter) /= AUnit.Success then
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Replay_Runner;
