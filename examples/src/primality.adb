with Ada.Text_IO;
with Interfaces;
with Math_Prime_Util;
with Math_Prime_Util.Primality;

procedure Primality is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Mersenne_61 : constant U128 := 2 ** 61 - 1;
begin
   Put_Line ("is_prime(2): "
             & Boolean'Image (Primality.Is_Prime (U128 (2))));
   Put_Line ("is_prime(1): "
             & Boolean'Image (Primality.Is_Prime (U128 (1))));
   Put_Line ("is_prime(2^61-1): "
             & Boolean'Image (Primality.Is_Prime (Mersenne_61)));
   Put_Line ("is_prime(2^61+1) code:"
             & Interfaces.Unsigned_8'Image
                 (Primality.Is_Prime (U64 (2 ** 61 + 1))));
   Put_Line ("is_prime(91) code:"
             & Interfaces.Unsigned_8'Image (Primality.Is_Prime (U64 (91))));
end Primality;
