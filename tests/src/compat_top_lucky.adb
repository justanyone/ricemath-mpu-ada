with Ada.Assertions;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;

package body Compat_Top_Lucky is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   type Fixture_Case is new Test_Case with null record;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Fixture_Case);
   procedure Replay (T : in out Test_Case'Class) is
      use Math_Prime_Util;
      use Math_Prime_Util.Families;
      Count : Natural := 0;
      Raised, B : Boolean;
      V : Int.Optional_U64;
   begin
      --  Given native_top_lucky.tsv, when the named function runs, then
      --  its boundary result or documented input error matches the row.
      for C of Load ("native_top_lucky") loop
         declare
            F : constant String := To_String (C.Func);
            N : constant U64 := U64'Value (To_String (C.Args (1)));
         begin
            Raised := False;
            B := False;
            V := (Defined => False);
            begin
               if F = "is_lucky" then
                  B := Is_Lucky (N);
               elsif F = "is_ramanujan_prime" then
                  B := Is_Ramanujan_Prime (N);
               elsif F = "nth_twin_prime" then
                  V := Nth_Twin_Prime (N);
               else
                  V := Nth_Ramanujan_Prime (N);
               end if;
            exception
               when Constraint_Error | Ada.Assertions.Assertion_Error =>
                  Raised := True;
            end;
            AUnit.Assertions.Assert
              ((Raised or else (F in "nth_twin_prime" | "nth_ramanujan_prime"
                 and then not V.Defined)) = C.Error and then
               (C.Error or else (if F in "is_lucky" | "is_ramanujan_prime"
                  then B = (C.Result = "1")
                  else V.Defined and then
                    V.Value = U64'Value (To_String (C.Result)))),
               F & " row" & Positive'Image (C.Line_Number));
            Count := Count + 1;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("replay compat_top_lucky replayed=10 skipped=0");
      AUnit.Assertions.Assert (Count = 10, "top lucky fixture accounting");
   end Replay;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_Top_Lucky"));
   overriding procedure Register_Tests (T : in out Fixture_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "fixtures");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (new Fixture_Case);
      return Result;
   end Suite;
end Compat_Top_Lucky;
