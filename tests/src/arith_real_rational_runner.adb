with Ada.Command_Line;
with AUnit.Options;
with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Filters;
with AUnit.Test_Suites;
with Compat_Arith;
with Compat_Real;
with Compat_Rational;

--  Focused checked runner for the three leftover inventories and their suites.
procedure Arith_Real_Rational_Runner is
   function Suite return AUnit.Test_Suites.Access_Test_Suite;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        AUnit.Test_Suites.New_Suite;
   begin
      Result.Add_Test (Compat_Arith.Suite);
      Result.Add_Test (Compat_Real.Suite);
      Result.Add_Test (Compat_Rational.Suite);
      return Result;
   end Suite;
   procedure Run is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
   Filter : aliased AUnit.Test_Filters.Name_Filter;
   Options : AUnit.Options.AUnit_Options := AUnit.Options.Default_Options;
begin
   if Ada.Command_Line.Argument_Count = 1 then
      Filter.Set_Name (Ada.Command_Line.Argument (1));
      Options.Filter := Filter'Unchecked_Access;
   end if;
   Run (Reporter, Options);
end Arith_Real_Rational_Runner;
