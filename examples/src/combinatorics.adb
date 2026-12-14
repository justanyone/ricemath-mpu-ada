with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Int;

procedure Combinatorics is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Fact_30 : constant Int.Optional_U64 := Combinat.Factorial (30);
begin
   Put_Line ("factorial(5):" & U64'Image (Combinat.Factorial (5).Value));
   Put_Line ("binomial(10, 3):" & U64'Image (Combinat.Binomial (10, 3).Value));
   Put_Line ("catalan(5):" & U64'Image (Combinat.Catalan_Number (5).Value));
   Put_Line ("partitions(5):" & U64'Image (Combinat.Partitions (5).Value));
   Put_Line ("factorial(30) defined: " & Boolean'Image (Fact_30.Defined));
end Combinatorics;
