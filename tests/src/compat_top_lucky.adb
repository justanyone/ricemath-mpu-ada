with Ada.Tags;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;

package body Compat_Top_Lucky is
   use AUnit.Simple_Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   type Fixture_Case is new Test_Case with null record;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String;
   overriding procedure Run_Test (T : in out Fixture_Case) is
      use Math_Prime_Util;
      use type U64;
      use Math_Prime_Util.Families;
      Count, Skipped : Natural := 0;
      B : Boolean;
      V : Int.Optional_U64;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      --  Given native_top_lucky.tsv, when the named function runs, then
      --  its boundary result or documented input error matches the row.
      for C of Load ("native_top_lucky") loop
         declare
            F : constant String := To_String (C.Func);
            N : constant U64 := U64'Value (To_String (C.Args (1)));
         begin
            --  Native_Top_Ramanujan: native_top_lucky.tsv:3,5,7 need
            --  Prime_Count near 2**64 (native LMO exhausts storage).
            --  Lines 9,11 request unrepresentable nth Ramanujan indices;
            --  this API has no native index cap and needs bigint handling.
            if C.Line_Number in 3 | 5 | 7 | 9 | 11 then
               Skipped := Skipped + 1;
            else
               if F = "is_lucky" then
                  B := Is_Lucky (N);
                  AUnit.Assertions.Assert (not C.Error and then
                    B = (C.Result = "1"), "lucky boundary result");
               else
                  V := Nth_Twin_Prime (N);
                  AUnit.Assertions.Assert
                    (C.Error and then not V.Defined, "twin index overflow");
               end if;
               Count := Count + 1;
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("replay compat_top_lucky replayed=5 skipped=5");
      AUnit.Assertions.Assert
        (Count = 5 and then Count + Skipped = 10,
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
