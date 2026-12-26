with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Interfaces;
with Part_Filter;

package body Part_Filter_Tests is
   use AUnit.Simple_Test_Cases;
   use type Interfaces.Unsigned_32;
   type Part_Case is new Test_Case with null record;
   overriding function Name (T : Part_Case) return AUnit.Message_String;

   Name_Count : constant := 240;

   function Sample_Name (K : Positive) return String is
     ("Sample suite" & Natural'Image (K mod 17) & " : routine"
      & Positive'Image (K));

   overriding procedure Run_Test (T : in out Part_Case) is
      Counts : constant array (1 .. 4) of Part_Filter.Part_Count :=
        [1, 2, 4, 7];
   begin
      AUnit.Assertions.Assert
        (Part_Filter.Hash ("") = 16#811C_9DC5#, "FNV-1a of the empty name");
      AUnit.Assertions.Assert
        (Part_Filter.Hash ("a") = 16#E40C_292C#, "FNV-1a of ""a""");
      for Count of Counts loop
         declare
            Sizes : array (1 .. Count) of Natural := [others => 0];
         begin
            for K in 1 .. Name_Count loop
               declare
                  Hits : Natural := 0;
               begin
                  for P in Sizes'Range loop
                     if Part_Filter.Part_Of (Sample_Name (K), Count) = P then
                        Hits := Hits + 1;
                        Sizes (P) := Sizes (P) + 1;
                     end if;
                  end loop;
                  AUnit.Assertions.Assert
                    (Hits = 1, Sample_Name (K) & " is in one part of"
                     & Count'Image);
               end;
            end loop;
            for P in Sizes'Range loop
               Ada.Text_IO.Put_Line
                 ("part filter parts" & Count'Image & " part" & P'Image
                  & " names" & Sizes (P)'Image);
               AUnit.Assertions.Assert
                 (Sizes (P) > 0, "part" & P'Image & " of" & Count'Image
                  & " is not empty");
            end loop;
         end;
      end loop;
      AUnit.Assertions.Assert
        (Part_Filter.Full_Name (T) = T.Name.all,
         "a test with no routine name has the test name as full name");
      for P in 1 .. 4 loop
         declare
            F : Part_Filter.Filter;
         begin
            F.Part := P;
            F.Count := 4;
            AUnit.Assertions.Assert
              (F.Is_Active (T)
               = (Part_Filter.Part_Of (T.Name.all, 4) = P),
               "the filter of part" & P'Image & " follows Part_Of");
         end;
      end loop;
      declare
         Names : aliased Part_Filter.Name_Lists.Vector;
         Lister : Part_Filter.List_Filter (Names'Access);
      begin
         AUnit.Assertions.Assert
           (not Lister.Is_Active (T), "the list filter runs no test");
         AUnit.Assertions.Assert
           (Natural (Names.Length) = 1
            and then Names.First_Element = T.Name.all,
            "the list filter records the full name");
      end;
   end Run_Test;

   overriding function Name (T : Part_Case) return AUnit.Message_String is
     (AUnit.Format ("Part filter : parts of the full names"));
   type Case_Access is access all Part_Case;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Case_Access'(new Part_Case));
      return Result;
   end Suite;
end Part_Filter_Tests;
