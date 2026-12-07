with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;

procedure Sieve_And_Counts is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Primes_To_10 : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (10);
   Next_After_10 : constant Int.Optional_U64 := Sieve.Next_Prime (10);
   Sum_To_100    : constant Int.Optional_U64 := Sieve.Sum_Primes (2, 100);
begin
   Put_Line ("count of primes up to 10:" & Natural'Image (Natural (Primes_To_10.Length)));
   for I in Primes_To_10.First_Index .. Primes_To_10.Last_Index loop
      Put_Line ("prime:" & U64'Image (Primes_To_10.Element (I)));
   end loop;
   if Next_After_10.Defined then
      Put_Line ("next prime after 10:" & U64'Image (Next_After_10.Value));
   end if;
   if Sum_To_100.Defined then
      Put_Line ("sum of primes up to 100:" & U64'Image (Sum_To_100.Value));
   end if;
end Sieve_And_Counts;
