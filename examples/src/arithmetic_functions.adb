with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Arith;

procedure Arithmetic_Functions is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Sigma_12 : constant Arith.Optional_U64 := Arith.Divisor_Sum (12);
begin
   Put_Line ("euler_phi(10):" & U64'Image (Arith.Euler_Phi (10)));
   Put_Line ("moebius(6):" & Integer'Image (Arith.Moebius (6)));
   Put_Line ("moebius(12):" & Integer'Image (Arith.Moebius (12)));
   Put_Line ("mertens(10):" & Arith.I128'Image (Arith.Mertens (10)));
   if Sigma_12.Defined then
      Put_Line ("sigma(12):" & U64'Image (Sigma_12.Value));
   end if;
end Arithmetic_Functions;
