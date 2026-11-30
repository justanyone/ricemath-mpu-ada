with AUnit.Simple_Test_Cases;

package body Part_Filter is
   use type Interfaces.Unsigned_32;

   function Hash (Name : String) return Interfaces.Unsigned_32 is
      H : Interfaces.Unsigned_32 := 16#811C_9DC5#;
   begin
      for C of Name loop
         H := (H xor Character'Pos (C)) * 16#0100_0193#;
      end loop;
      return H;
   end Hash;

   function Part_Of (Name : String; Count : Part_Count) return Part_Count is
     (Part_Count (Hash (Name) mod Interfaces.Unsigned_32 (Count) + 1));

   function Full_Name (T : AUnit.Tests.Test'Class) return String is
      use AUnit.Simple_Test_Cases;
      use type AUnit.Message_String;
   begin
      if T not in Test_Case'Class
        or else Name (Test_Case'Class (T)) = null
      then
         return "";
      elsif Routine_Name (Test_Case'Class (T)) = null then
         return Name (Test_Case'Class (T)).all;
      else
         return Name (Test_Case'Class (T)).all & " : "
           & Routine_Name (Test_Case'Class (T)).all;
      end if;
   end Full_Name;

   overriding function Is_Active
     (F : Filter; T : AUnit.Tests.Test'Class) return Boolean is
     (Part_Of (Full_Name (T), F.Count) = F.Part);

   overriding function Is_Active
     (F : List_Filter; T : AUnit.Tests.Test'Class) return Boolean is
   begin
      F.Names.Append (Full_Name (T));
      return False;
   end Is_Active;
end Part_Filter;
