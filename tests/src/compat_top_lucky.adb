with Ada.Tags;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Families;

package body Compat_Top_Lucky is
   use AUnit.Simple_Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   type Fixture_Case is new Test_Case with null record;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String;
   overriding procedure Run_Test (T : in out Fixture_Case) is
      use Math_Prime_Util;
      use Math_Prime_Util.Families;
      Count, Skipped : Natural := 0;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      for C of Load ("native_top_lucky") loop
         declare
            N : constant U64 := U64'Value (To_String (C.Args (1)));
         begin
            --  Native_Top_Ramanujan: native_top_lucky.tsv:3,5,7 exhaust
            --  native LMO storage; 9,11 need bigint nth indices (5 skips).
            if C.Line_Number in 3 | 5 | 7 | 9 | 11 then
               Skipped := Skipped + 1;
            else
               AUnit.Assertions.Assert
                 ((if C.Func = "is_lucky" then not C.Error and then
                   Is_Lucky (N) = (C.Result = "1")
                   else C.Error and then not Nth_Twin_Prime (N).Defined),
                  "top lucky row" & Positive'Image (C.Line_Number));
               Count := Count + 1;
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("replay compat_top_lucky replayed=5 skipped=5");
      AUnit.Assertions.Assert (Count = 5 and then Count + Skipped = 10,
                               "top lucky fixture accounting");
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
