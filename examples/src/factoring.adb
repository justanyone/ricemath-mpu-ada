with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;

procedure Factoring is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Factors_360 : constant Factor.Factor_List := Factor.Factor (360);
   Factors_1   : constant Factor.Factor_List := Factor.Factor (1);
begin
   Put ("360 =");
   for I in 1 .. Factors_360.Count loop
      Put (" " & U64'Image (Factors_360.Value (I)));
   end loop;
   New_Line;
   Put_Line ("factor count of 1:" & Natural'Image (Factors_1.Count));
   Put_Line ("Omega(360):" & Factor.Factor_Count'Image (Factor.Prime_Omega (360)));
   Put_Line ("Bigomega(360):" & Factor.Factor_Count'Image (Factor.Prime_Bigomega (360)));
   Put_Line ("360 is square-free: " & Boolean'Image (Factor.Is_Square_Free (360)));
   Put_Line ("15 is semiprime: " & Boolean'Image (Factor.Is_Semiprime (15)));
end Factoring;
