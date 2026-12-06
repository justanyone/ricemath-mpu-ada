with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Sieve;

procedure Vectors_And_Sets is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Divisors_12 : constant Factor.U64_Vectors.Vector := Factor.Divisors (12);
   Primes_10_20 : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (10, 20);
begin
   Put ("divisors of 12:");
   for D of Divisors_12 loop
      Put (U64'Image (D));
   end loop;
   New_Line;
   Put ("primes from 10 to 20:");
   for P of Primes_10_20 loop
      Put (U64'Image (P));
   end loop;
   New_Line;
   Put_Line ("number of primes from 10 to 20:"
             & Natural'Image (Natural (Primes_10_20.Length)));
end Vectors_And_Sets;
