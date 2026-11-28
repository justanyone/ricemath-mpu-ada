with AUnit.Reporter.Text;
with AUnit.Run;
with AUnit.Test_Suites;
with Prop_Modular;
with Prop_Arith;

procedure Prop_Modular_Arith_Runner is
   Result : constant AUnit.Test_Suites.Access_Test_Suite := Prop_Modular.Suite;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is (Result);
   procedure Run is new AUnit.Run.Test_Runner (Suite);
   Reporter : AUnit.Reporter.Text.Text_Reporter;
begin
   Result.Add_Test (Prop_Arith.Suite);
   Run (Reporter);
end Prop_Modular_Arith_Runner;
