with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
package body Math_Prime_Util.Big.Functions is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting
     (BI."<");
   subtype Big is BI.Big_Integer;
   use type Pr.Prime_Result;

   function To_Count (X : Big) return Natural is
     (Natural (BI.To_Integer (X)))
   with Pre => X >= 0 and then X <= BI.To_Big_Integer (Natural'Last);

   function Is_Prime (X : Big) return Boolean is (Pr.Is_Prime (X) /= 0);

   function Aliquot_Sum (N : BI.Big_Integer) return BI.Big_Integer is
     (if N <= 1 then 0 else Fa.Divisor_Sum (N) - N);

   function Abundance (N : BI.Big_Integer) return BI.Big_Integer is
     (Aliquot_Sum (N) - N);

   function Crootint (N, K : BI.Big_Integer) return BI.Big_Integer is
      Root : Big;
   begin
      if N <= 1 or else K = 1 then
         return N;
      end if;
      --  A root beyond the bit length of N is one, and N is no such power.
      if K > BI.To_Big_Integer (Ar.Logint (N, 2)) then
         return 2;
      end if;
      Root := Ar.Rootint (N, K);
      if Root ** To_Count (K) = N then
         return Root;
      end if;
      return Root + 1;
   end Crootint;

   function Dedekind_Psi (N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 1;
   begin
      if N <= 0 then
         return 0;
      end if;
      for Item of Fa.Factor_Exp (N) loop
         Result := Result * Item.Prime ** (Item.Exponent - 1)
           * (Item.Prime + 1);
      end loop;
      return Result;
   end Dedekind_Psi;

   function Exp_Mangoldt (N : BI.Big_Integer) return BI.Big_Integer is
      Power : Natural;
      Root : Big;
   begin
      if N <= 1 then
         return 1;
      end if;
      Power := Ar.Is_Power_Exp (N);
      Root := (if Power = 0 then N
               else Ar.Rootint (N, BI.To_Big_Integer (Power)));
      return (if Is_Prime (Root) then Root else 1);
   end Exp_Mangoldt;

   function Inverse_Totient (N : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
   is
      Result : Math_Prime_Util.Vec.Int_Vector;
      Primes : Math_Prime_Util.Vec.Int_Vector;

      --  Choose primes of Primes (index From and later, descending) whose
      --  totients divide what is left; Product is the number built so far.
      procedure Walk (Left : Big; From : Positive; Product : Big);

      procedure Walk (Left : Big; From : Positive; Product : Big) is
      begin
         if Left = 1 then
            Result.Append (Product);
         end if;
         for I in From .. Primes.Last_Index loop
            declare
               P : constant Big := Primes.Element (I);
               Rest : Big := Left;
               Built : Big := Product * P;
            begin
               if Left mod (P - 1) = 0 then
                  Rest := Left / (P - 1);
                  Walk (Rest, I + 1, Built);
                  while Rest mod P = 0 loop
                     Rest := Rest / P;
                     Built := Built * P;
                     Walk (Rest, I + 1, Built);
                  end loop;
               end if;
            end;
         end loop;
      end Walk;
   begin
      if N = 0 or else (N > 1 and then N mod 2 = 1) then
         return Result;
      end if;
      --  The prime P has a totient P - 1 dividing N: P - 1 is a divisor.
      for D of Fa.Divisors (N) loop
         if Is_Prime (D + 1) then
            Primes.Prepend (D + 1);
         end if;
      end loop;
      Walk (N, 1, 1);
      Sorting.Sort (Result);
      return Result;
   end Inverse_Totient;

   function Jordan_Totient (K, N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 1;
   begin
      if K = 0 or else N <= 1 then
         return (if N = 1 then 1 else 0);
      elsif K = 1 then
         return Fa.Euler_Phi (N);
      end if;
      for Item of Fa.Factor_Exp (N) loop
         declare
            Power : constant Big := Item.Prime ** To_Count (K);
         begin
            Result := Result * (Power - 1) * Power ** (Item.Exponent - 1);
         end;
      end loop;
      return Result;
   end Jordan_Totient;

   function Liouville (N : BI.Big_Integer) return Liouville_Value is
     (if Fa.Prime_Bigomega (N) mod 2 = 1 then -1 else 1);

   function Powerfree_Part
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
   is
      Magnitude : constant Big := abs N;
      Result : Big;
   begin
      if Magnitude = 1 then
         return N;
      elsif K < 2 or else Magnitude = 0 then
         return 0;
      elsif K > BI.To_Big_Integer (Ar.Logint (Magnitude, 2)) then
         return N;
      end if;
      Result := Magnitude;
      for Item of Fa.Factor_Exp (Magnitude) loop
         if BI.To_Big_Integer (Item.Exponent) >= K then
            Result := Result / Item.Prime ** (Item.Exponent
              - Item.Exponent mod To_Count (K));
         end if;
      end loop;
      return (if N < 0 then -Result else Result);
   end Powerfree_Part;

   function Prime_Signature_Value (N : BI.Big_Integer) return BI.Big_Integer
   is
      Result : BI.Big_Integer := BI.To_Big_Integer (1);
      Prime : BI.Big_Integer := BI.To_Big_Integer (2);
   begin
      if N = 1 then
         return 0;
      end if;
      --  Util.pm prime_signature: largest exponent on the smallest prime.
      for Exponent of Prime_Signature (N) loop
         Result := Result * Prime ** To_Count (Exponent);
         Prime := Pr.Next_Prime (Prime);
      end loop;
      return Result;
   end Prime_Signature_Value;

   function Prime_Signature (N : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
   is
      Result : Math_Prime_Util.Vec.Int_Vector;
   begin
      if N < 4 then
         if N /= 1 then
            Result.Append (1);
         end if;
         return Result;
      end if;
      for Item of Fa.Factor_Exp (N) loop
         Result.Append (BI.To_Big_Integer (Item.Exponent));
      end loop;
      Sorting.Sort (Result);
      Result.Reverse_Elements;
      return Result;
   end Prime_Signature;

   function Ramanujan_Sum (K, N : BI.Big_Integer) return BI.Big_Integer is
      G : Big;
      Sign : Integer;
   begin
      if K < 1 or else N < 1 then
         return 0;
      end if;
      G := K / Ar.Gcd (K, N);
      Sign := Fa.Moebius (G);
      if Sign = 0 or else G = K then
         return BI.To_Big_Integer (Sign);
      end if;
      return BI.To_Big_Integer (Sign)
        * (Fa.Euler_Phi (K) / Fa.Euler_Phi (G));
   end Ramanujan_Sum;

   function Remove_Factors_Exp (N, K : BI.Big_Integer) return Removal is
      Magnitude : Big := abs N;
      Count : Natural := 0;
   begin
      if N = 0 then
         return (Defined => False);
      end if;
      while Magnitude mod K = 0 loop
         Magnitude := Magnitude / K;
         Count := Count + 1;
      end loop;
      return (Defined => True,
              Remaining => (if N < 0 then -Magnitude else Magnitude),
              Count => Count);
   end Remove_Factors_Exp;

   function Remove_Factors (N, K : BI.Big_Integer) return Optional_Big is
      Done : constant Removal := Remove_Factors_Exp (N, K);
   begin
      if not Done.Defined then
         return Undefined;
      end if;
      return (Defined => True, Value => Done.Remaining);
   end Remove_Factors;

   function Sopf (N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 0;
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Fa.Factor_Exp (N) loop
         Result := Result + Item.Prime;
      end loop;
      return Result;
   end Sopf;

   function Sopfr (N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 0;
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Fa.Factor_Exp (N) loop
         Result := Result + Item.Prime * BI.To_Big_Integer (Item.Exponent);
      end loop;
      return Result;
   end Sopfr;

   function Squarefree_Kernel (N : BI.Big_Integer) return BI.Big_Integer is
      Magnitude : constant Big := abs N;
      Result : Big := 1;
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Fa.Factor_Exp (Magnitude) loop
         Result := Result * Item.Prime;
      end loop;
      return (if N < 0 then -Result else Result);
   end Squarefree_Kernel;
end Math_Prime_Util.Big.Functions;
