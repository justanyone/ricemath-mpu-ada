with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Suites;
with Prop_Modular;
with Prop_Arith;

--  Bounded acceptance bridge: the ordinary runner still uses All_Suites.
procedure Prop_Modular_Arith_Runner is
   function Suite return AUnit.Test_Suites.Access_Test_Suite;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        Prop_Modular.Suite;
   begin
      Result.Add_Test (Prop_Arith.Suite);
      return Result;
   end Suite;
   procedure Run is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Run (Reporter);
end Prop_Modular_Arith_Runner;
