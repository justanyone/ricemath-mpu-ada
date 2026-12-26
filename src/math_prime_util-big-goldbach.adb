with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Goldbach;
package body Math_Prime_Util.Big.Goldbach is
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nat renames Math_Prime_Util.Goldbach;
   use type Pr.Prime_Result;

   function Supported (N : BI.Big_Integer) return Boolean is
     (N >= 0 and then (N mod 2 = 1 or else Fits_U64 (N)));

   --  Four and the odd N: the only pair is (2, N - 2).
   function Two_Pair (N : BI.Big_Integer) return Boolean is
     (N >= 4 and then (N = 4 or else N mod 2 = 1)
      and then Pr.Is_Prime (N - 2) /= 0);

   function Goldbach_Pair_Count (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if N < 4 then
         return 0;
      elsif N = 4 or else N mod 2 = 1 then
         return (if Two_Pair (N) then 1 else 0);
      end if;
      return To_Big (Nat.Goldbach_Pair_Count (To_U64 (N)));
   end Goldbach_Pair_Count;

   function Goldbach_Pairs (N : BI.Big_Integer) return Int_Vector is
      Result : Int_Vector;
   begin
      if N < 4 then
         return Result;
      elsif N = 4 or else N mod 2 = 1 then
         if Two_Pair (N) then
            Result.Append (2);
         end if;
         return Result;
      end if;
      declare
         Pairs : constant Nat.Pair_Vectors.Vector :=
           Nat.Goldbach_Pairs (To_U64 (N));
      begin
         for I in Pairs.First_Index .. Pairs.Last_Index loop
            Result.Append (To_Big (Pairs.Element (I)));
         end loop;
      end;
      return Result;
   end Goldbach_Pairs;
end Math_Prime_Util.Big.Goldbach;
