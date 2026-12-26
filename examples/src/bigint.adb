with Ada.Text_IO;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Primality;

procedure Bigint is
   use Ada.Text_IO;
   use type Math_Prime_Util.Big.Primality.Prime_Result;

   Mersenne_89 : constant Math_Prime_Util.Big.BI.Big_Integer :=
     Math_Prime_Util.Big.Value ("618970019642690137449562111");
   Ten_Pow_20  : constant Math_Prime_Util.Big.BI.Big_Integer :=
     Math_Prime_Util.Big.Value ("100000000000000000000");
begin
   Put_Line ("value: " & Math_Prime_Util.Big.Image (Mersenne_89));
   Put_Line ("2^89-1 is probable prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime (Mersenne_89) /= 0));
   Put_Line ("10^20 is prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime (Ten_Pow_20) = 2));
   Put_Line ("10^20 + 1 is prime: "
             & Boolean'Image (Math_Prime_Util.Big.Primality.Is_Prime
                 (Math_Prime_Util.Big.Value ("100000000000000000001")) = 2));
end Bigint;
