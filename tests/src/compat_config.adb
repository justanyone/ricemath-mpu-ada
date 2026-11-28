with Ada.Assertions;
with Ada.Tags;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Ada.Characters.Handling;
with Math_Prime_Util.Config;
with Ada.Strings;
with Ada.Strings.Fixed;

package body Compat_Config is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   type Fixture_Case is new Test_Case with null record;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Fixture_Case);
   procedure Replay (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Saved : constant Config_Record := Prime_Get_Config;
      Count : Natural := 0;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      --  Given each config.tsv key/value, when Set is called, then Get
      --  agrees or the documented precondition rejects the ERROR row.
      for C of Load ("config") loop
         declare
            Key : constant String := To_String (C.Func);
            Val : constant String := To_String (C.Args (1));
            Before : constant Config_Record := Prime_Get_Config;
         begin
            AUnit.Assertions.Assert
              (Is_Known_Key (Key) = not C.Error, "known key " & Key);
            AUnit.Assertions.Assert
              (Is_Valid_Value (Key, Val) = not C.Error, "valid " & Key);
            Raised := False;
            begin
               Prime_Set_Config (Key, Val);
            exception
               when Constraint_Error | Ada.Assertions.Assertion_Error =>
                  Raised := True;
            end;
            AUnit.Assertions.Assert (Raised = C.Error, "config error " & Key);
            declare
               Got : constant Config_Record := Prime_Get_Config;
            begin
               if C.Error then
                  AUnit.Assertions.Assert
                    (Got = Before, "error changed config");
               elsif Ada.Characters.Handling.To_Lower (Key) = "verbose" then
                  AUnit.Assertions.Assert
                    (Got.Verbose = Natural'Value (To_String (C.Result))
                     and then Got.Assume_RH = Before.Assume_RH,
                     "verbose round trip");
               else
                  AUnit.Assertions.Assert
                    (Got.Assume_RH = (C.Result = "1")
                     and then Got.Verbose = Before.Verbose,
                     "RH round trip");
               end if;
            end;
            Count := Count + 1;
         end;
      end loop;
      Prime_Set_Config ("verbose", Ada.Strings.Fixed.Trim
                        (Natural'Image (Saved.Verbose), Ada.Strings.Both));
      Prime_Set_Config ("rh", (if Saved.Assume_RH then "1" else "0"));
      Ada.Text_IO.Put_Line ("replay compat_config replayed=23 skipped=0");
      AUnit.Assertions.Assert (Count = 23, "config fixture accounting");
   end Replay;
   overriding function Name (T : Fixture_Case) return AUnit.Message_String is
     (AUnit.Format (Ada.Tags.Expanded_Name (Test_Case'Class (T)'Tag)));
   overriding procedure Register_Tests (T : in out Fixture_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "fixtures");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      type Case_Access is access all Fixture_Case;
      Item : constant Case_Access := new Fixture_Case;
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Item);
      return Result;
   end Suite;
end Compat_Config;
