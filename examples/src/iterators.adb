with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Iter;

procedure Iterators is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Cursor : Iter.Prime_Cursor := Iter.Prime_Iterator (2);
   Current : Int.Optional_U64;
begin
   for Step in 1 .. 5 loop
      Current := Iter.Value (Cursor);
      Put_Line ("prime #" & Natural'Image (Step) & ":" & U64'Image (Current.Value));
      Iter.Next (Cursor);
   end loop;
   Put_Line ("next value after the fifth prime:" & U64'Image (Iter.Value (Cursor).Value));
end Iterators;
