with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

procedure Getting_Started is
   use Ada.Text_IO;

   Small_Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
     Math_Prime_Util.Sieve.Primes (30);
   Factors      : constant Math_Prime_Util.Factor.Factor_List :=
     Math_Prime_Util.Factor.Factor (360);
begin
   Put_Line ("primes up to 30:" & Natural'Image (Natural (Small_Primes.Length)));
   Put_Line ("97 is prime: "
             & Boolean'Image (Math_Prime_Util.Primality.Is_Prime (Math_Prime_Util.U128 (97))));
   for I in 1 .. Factors.Count loop
      Put_Line ("factor of 360:" & Math_Prime_Util.U64'Image (Factors.Value (I)));
   end loop;
end Getting_Started;
