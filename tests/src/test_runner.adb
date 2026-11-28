with Ada.Command_Line;
with AUnit.Options;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Filters;
with All_Suites;

procedure Test_Runner is
   procedure Run is new AUnit.Run.Test_Runner (All_Suites.Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
   Options : AUnit.Options.AUnit_Options;
begin
   if Ada.Command_Line.Argument_Count = 1 then
      Options.Filter := new AUnit.Test_Filters.Name_Filter;
      AUnit.Test_Filters.Set_Name
        (AUnit.Test_Filters.Name_Filter (Options.Filter.all),
         Ada.Command_Line.Argument (1));
   end if;
   Run (Reporter, Options);
end Test_Runner;
