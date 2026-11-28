with Ada.Assertions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;

package body Big_Fixture_Support is
   use Ada.Strings.Unbounded;

   function Big_Arg (C : Fixture_Support.Case_Record; Index : Positive)
      return B.BI.Big_Integer is
     (B.Value (To_String (C.Args (Index))));

   function Result_Words (C : Fixture_Support.Case_Record)
      return Fixture_Support.String_Vectors.Vector
   is
      Text : constant String := To_String (C.Result);
      Words : Fixture_Support.String_Vectors.Vector;
      First : Positive := 1;
   begin
      for I in Text'Range loop
         if Text (I) = ' ' then
            if I = First then
               raise Constraint_Error with "empty result word";
            end if;
            Words.Append (To_Unbounded_String (Text (First .. I - 1)));
            First := I + 1;
         end if;
      end loop;
      if First <= Text'Last then
         Words.Append (To_Unbounded_String (Text (First .. Text'Last)));
      elsif Text'Length > 0 then
         raise Constraint_Error with "trailing result space";
      end if;
      return Words;
   end Result_Words;

   procedure Check_Row
     (File : String; C : Fixture_Support.Case_Record; Actual : String)
   is
      Expected : constant String :=
        (if C.Error then "ERROR" elsif C.Undef then "undef"
         else To_String (C.Result));
   begin
      AUnit.Assertions.Assert
        (Actual = Expected,
         File & ":" & Ada.Strings.Fixed.Trim
           (C.Line_Number'Image, Ada.Strings.Both) & " " &
         To_String (C.Func) & ": got " & Actual & " expected " & Expected);
   end Check_Row;

   function Error_Or_Image
     (Compute : not null access function return B.BI.Big_Integer)
      return String is
   begin
      return B.Image (Compute.all);
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Error_Or_Image;

   procedure Report (Unit : String; Replayed, Skipped, Expected : Natural) is
      function Img (N : Natural) return String is
        (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   begin
      Ada.Text_IO.Put_Line
        ("replay " & Unit & " replayed=" & Img (Replayed) &
         " skipped=" & Img (Skipped));
      AUnit.Assertions.Assert
        (Replayed <= Expected and then Skipped = Expected - Replayed,
         Unit & ": incomplete replay accounting");
   end Report;
end Big_Fixture_Support;
