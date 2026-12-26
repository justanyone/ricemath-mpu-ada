with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Powers;

procedure Families is
   use Ada.Text_IO;
   use Math_Prime_Util;

begin
   Put_Line ("prime powers up to 100:" & U64'Image (Powers.Prime_Power_Count (100)));
   Put_Line ("prime powers up to 10:" & U64'Image (Powers.Prime_Power_Count (10)));
   Put_Line ("8 is a prime power: " & Boolean'Image (Powers.Is_Prime_Power (8) /= 0));
   Put_Line ("6 is a prime power: " & Boolean'Image (Powers.Is_Prime_Power (6) /= 0));
   Put_Line ("27 is a perfect power: " & Boolean'Image (Powers.Is_Perfect_Power (27)));
end Families;
