with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Calendar;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util.Count;

package body Prop_Count_Lmo is
   use AUnit.Test_Cases;
   use type Math_Prime_Util.U64;

   type Lmo_Case is new Test_Case with null record;
   type Lmo_Case_Access is access all Lmo_Case;
   overriding function Name (T : Lmo_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Lmo_Case);

   overriding function Name (T : Lmo_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Count lmo small stack");
   end Name;

   --  The Lmo method of Prime_Count (N >= 216**3) must not keep tables that
   --  grow with N on the stack. A task of 512 KB runs the fixture row of
   --  N = 2 * 10**13 (the generator makes the row).
   procedure Prime_Count_In_Small_Task (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("count"), "prime_count");
      Last_Row : constant Natural := Natural (Cases.Length);
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Replayed : Natural := 0;
      Failed_Row : Natural := 0;
      Overflowed : Boolean := False;
      task type Worker with Storage_Size => 512 * 1024;
      task body Worker is
         N, Expected : Math_Prime_Util.U64;
      begin
         for I in 1 .. Last_Row loop
            declare
               C : constant Fixture_Support.Case_Record := Cases.Element (I);
            begin
               if C.Args.Last_Index = 1 and then not C.Undef
                 and then Fixture_Support.Parse_U64
                   (Ada.Strings.Unbounded.To_String (C.Args.Element (1)), N)
                 and then N = 20_000_000_000_000
                 and then Fixture_Support.Parse_U64
                   (Ada.Strings.Unbounded.To_String (C.Result), Expected)
               then
                  Replayed := Replayed + 1;
                  if Math_Prime_Util.Count.Prime_Count (N) /= Expected then
                     Failed_Row := C.Line_Number;
                  end if;
               end if;
            end;
         end loop;
      exception
         when Storage_Error =>
            Overflowed := True;
      end Worker;
   begin
      declare
         Run : Worker;
      begin
         null;
      end;
      Ada.Text_IO.Put_Line
        ("prime_count 2*10**13 in a 512 KB task rows="
         & Natural'Image (Replayed) & " seconds="
         & Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
      AUnit.Assertions.Assert
        (not Overflowed, "no stack overflow in a task of 512 KB");
      AUnit.Assertions.Assert (Replayed = 1, "the 2*10**13 row was replayed");
      AUnit.Assertions.Assert (Failed_Row = 0, "fixture row failed");
   end Prime_Count_In_Small_Task;

   overriding procedure Register_Tests (T : in out Lmo_Case) is
   begin
      Registration.Register_Routine
        (T, Prime_Count_In_Small_Task'Access, "prime_count in a small task");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Lmo_Case_Access'(new Lmo_Case));
      return Result;
   end Suite;
end Prop_Count_Lmo;
