with Ada.Text_IO;
with Math_Prime_Util.Count;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Test_Files;

package body Readme_Example is
   use AUnit.Test_Cases;

   --  README example begin
   procedure Run is
      use Ada.Text_IO;
      package Count renames Math_Prime_Util.Count;
      package Factor renames Math_Prime_Util.Factor;
      package Primality renames Math_Prime_Util.Primality;
      subtype U64 is Math_Prime_Util.U64;
      F : constant Factor.Factor_List := Factor.Factor (600_851_475_143);
   begin
      Put_Line ("97 is prime: " & Boolean'Image (Primality.Is_Prime (97)));
      Put_Line ("primes up to a million:"
                & U64'Image (Count.Prime_Count (1_000_000)));
      Put_Line ("the 1000th prime:" & U64'Image (Count.Nth_Prime (1_000)));
      Put ("600851475143 =");
      for I in 1 .. F.Count loop
         Put (U64'Image (F.Value (I)));
      end loop;
      New_Line;
   end Run;
   --  README example end

   Output_Path : constant String :=
     Test_Files.Process_Path ("readme_example", ".txt");

   type Example_Case is new Test_Case with null record;
   type Example_Case_Access is access all Example_Case;
   overriding function Name (T : Example_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Example_Case);

   procedure Test_Output (Unused : in out Test_Case'Class);

   overriding function Name (T : Example_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("README example");
   end Name;

   procedure Test_Output (Unused : in out Test_Case'Class) is
      File : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Create (File, Ada.Text_IO.Out_File, Output_Path);
      Ada.Text_IO.Set_Output (File);
      Run;
      Ada.Text_IO.Set_Output (Ada.Text_IO.Standard_Output);
      Ada.Text_IO.Close (File);
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Output_Path);
      AUnit.Assertions.Assert
        (Ada.Text_IO.Get_Line (File) = "97 is prime: TRUE", "line 1 differs");
      AUnit.Assertions.Assert
        (Ada.Text_IO.Get_Line (File) = "primes up to a million: 78498",
         "line 2 differs");
      AUnit.Assertions.Assert
        (Ada.Text_IO.Get_Line (File) = "the 1000th prime: 7919",
         "line 3 differs");
      AUnit.Assertions.Assert
        (Ada.Text_IO.Get_Line (File) = "600851475143 = 71 839 1471 6857",
         "line 4 differs");
      AUnit.Assertions.Assert
        (Ada.Text_IO.End_Of_File (File), "extra output");
      Ada.Text_IO.Delete (File);
   end Test_Output;

   overriding procedure Register_Tests (T : in out Example_Case) is
   begin
      Registration.Register_Routine
        (T, Test_Output'Access, "Run prints the README output");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Example_Case_Access'(new Example_Case));
      return Result;
   end Suite;
end Readme_Example;
