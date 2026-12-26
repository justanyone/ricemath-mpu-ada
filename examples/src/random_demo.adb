with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Random;

procedure Random_Demo is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Gen   : Random.Generator;
   Value : U64;
begin
   Random.Srand (Gen, 42, Value);
   Random.Urandomr (Gen, 0, 0, Value);
   Put_Line ("singleton range:" & U64'Image (Value));
   for Roll in 1 .. 3 loop
      Random.Urandomr (Gen, 1, 6, Value);
      Put_Line ("die roll" & Natural'Image (Roll) & " is between 1 and 6: "
                & Boolean'Image (Value in 1 .. 6));
   end loop;
end Random_Demo;
