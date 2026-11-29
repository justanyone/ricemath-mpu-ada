with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
package body Math_Prime_Util.Big.Predicates is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   subtype Big is BI.Big_Integer;
   use type Pr.Prime_Result;

   function Is_Prime (X : Big) return Boolean is (Pr.Is_Prime (X) /= 0);

   function To_Count (X : Big) return Natural is
     (Natural (BI.To_Integer (X)))
   with Pre => X >= 0 and then X <= BI.To_Big_Integer (Natural'Last);

   --  Number of times two divides N (positive).
   function Twos (N : Big) return Natural
     with Pre => N > 0;

   function Twos (N : Big) return Natural is
      Count : Natural := 0;
      Rest : Big := N;
   begin
      while Rest mod 2 = 0 loop
         Rest := Rest / 2;
         Count := Count + 1;
      end loop;
      return Count;
   end Twos;

   function Is_Semiprime (N : BI.Big_Integer) return Boolean is
   begin
      if N < 6 then
         return N = 4;
      end if;
      if N mod 2 = 0 then
         return Is_Prime (N / 2);
      elsif N mod 3 = 0 then
         return Is_Prime (N / 3);
      elsif N mod 5 = 0 then
         return Is_Prime (N / 5);
      end if;
      return Fa.Prime_Bigomega (N) = 2;
   end Is_Semiprime;

   function Is_Almost_Prime (K, N : BI.Big_Integer) return Boolean is
   begin
      if N <= 0 then
         return False;
      elsif K = 0 then
         return N = 1;
      elsif K = 1 then
         return Is_Prime (N);
      elsif K = 2 then
         return Is_Semiprime (N);
      elsif K > BI.To_Big_Integer (Ar.Logint (N, 2)) then
         return False;
      end if;
      return Fa.Prime_Bigomega (N) = To_Count (K);
   end Is_Almost_Prime;

   function Is_Omega_Prime (K, N : BI.Big_Integer) return Boolean is
   begin
      if N <= 0 then
         return False;
      elsif K = 0 then
         return N = 1;
      elsif K > BI.To_Big_Integer (Ar.Logint (N, 2)) then
         return False;
      end if;
      return Fa.Prime_Omega (N) = To_Count (K);
   end Is_Omega_Prime;

   function Is_Cyclic (N : BI.Big_Integer) return Boolean is
   begin
      if N < 4 then
         return N > 0;
      elsif N mod 2 = 0 then
         return False;
      end if;
      return Ar.Gcd (N, Fa.Euler_Phi (N)) = 1;
   end Is_Cyclic;

   function Is_Fundamental (N : BI.Big_Integer) return Boolean is
      Negative : constant Boolean := N < 0;
      M : constant Big := abs N;
      R : constant Natural := Natural (BI.To_Integer (M mod 16));
   begin
      if R = 0 then
         return False;
      elsif R mod 4 = 0 then
         --  Four times a squarefree number which is not 1 mod 4 (or 3 mod 4
         --  when negative), so the multiple of four is not 4 (12) mod 16.
         return R /= (if Negative then 12 else 4)
           and then Fa.Is_Square_Free (M / 4);
      elsif R mod 4 = (if Negative then 3 else 1) then
         return Fa.Is_Square_Free (M);
      end if;
      return False;
   end Is_Fundamental;

   function Is_Perfect_Number (N : BI.Big_Integer) return Boolean is
      V : Natural;
      M : Big;
   begin
      if N <= 0 then
         return False;
      elsif N mod 2 = 0 then
         V := Twos (N);
         M := N / 2 ** V;
         --  N = 2**V * (2**(V+1) - 1) with the second factor a prime.
         return M = 2 ** (V + 1) - 1
           and then Pr.Is_Mersenne_Prime (BI.To_Big_Integer (V + 1));
      end if;
      --  Odd N: PP.pm answers False below 2200 digits (the open search
      --  bound of the odd perfect number problem). Big_Integers values stop
      --  near 1937 digits, so every odd N that exists is covered.
      return False;
   end Is_Perfect_Number;

   function Is_Perfect_Power (N : BI.Big_Integer) return Boolean is
      E : Natural;
   begin
      if N < 0 then
         --  A negative power needs an odd exponent: the largest exponent of
         --  the magnitude must have an odd factor, and -1 counts.
         E := Ar.Is_Power_Exp (-N);
         return N = -1
           or else (E > 2 and then E / 2 ** Twos (BI.To_Big_Integer (E)) > 1);
      elsif N <= 9 then
         return N = 0 or else N = 1 or else N = 4 or else N = 8
           or else N = 9;
      end if;
      return Ar.Is_Power_Exp (N) > 1;
   end Is_Perfect_Power;

   function Is_Powerfree
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean
   is
      M : constant Big := abs N;
   begin
      if K < 2 or else M <= 1 then
         return M = 1;
      elsif M < 4 or else K > BI.To_Big_Integer (Ar.Logint (M, 2)) then
         return True;
      end if;
      for Item of Fa.Factor_Exp (M) loop
         if BI.To_Big_Integer (Item.Exponent) >= K then
            return False;
         end if;
      end loop;
      return True;
   end Is_Powerfree;

   function Is_Powerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean is
   begin
      if N <= 1 then
         return N = 1;
      elsif K <= 1 then
         return True;
      end if;
      --  PP.pm is_powerful: every prime divisor must occur at least K
      --  times. Such a prime is at most the K-th root. For a small root,
      --  trial division decides this without factoring a large cofactor.
      declare
         Root : constant Big := Ar.Rootint (N, K);
         Remaining : Big := N;
         Divisor : Big := 2;
         Exponent : Big;
      begin
         if Root <= 1_000 then
            while Divisor <= Root loop
               Exponent := 0;
               while Remaining mod Divisor = 0 loop
                  Remaining := Remaining / Divisor;
                  Exponent := Exponent + 1;
               end loop;
               if Exponent > 0 and then Exponent < K then
                  return False;
               end if;
               Divisor := Divisor + 1;
            end loop;
            --  Any leftover prime exceeds Root, so its K-th power is > N.
            return Remaining = 1;
         end if;
      end;
      for Item of Fa.Factor_Exp (N) loop
         if BI.To_Big_Integer (Item.Exponent) < K then
            return False;
         end if;
      end loop;
      return True;
   end Is_Powerful;

   function Is_Practical (N : BI.Big_Integer) return Boolean is
      Factors : Fa.Prime_Power_Vector;
      Sigma : Big := 1;
   begin
      if N <= 0 then
         return False;
      elsif N mod 2 /= 0 then
         return N = 1;
      end if;
      Factors := Fa.Factor_Exp (N);
      --  Each prime must not exceed one plus the divisor sum of the part
      --  of N below it (Stewart's criterion, ascending primes).
      for I in Factors.First_Index .. Factors.Last_Index - 1 loop
         declare
            P : constant Big := Factors.Element (I).Prime;
            E : constant Positive := Factors.Element (I).Exponent;
         begin
            Sigma := Sigma * ((P ** (E + 1) - 1) / (P - 1));
            if Factors.Element (I + 1).Prime > 1 + Sigma then
               return False;
            end if;
         end;
      end loop;
      return True;
   end Is_Practical;

   function Is_Prime_Power (N : BI.Big_Integer) return Natural is
      E : Natural;
   begin
      if N <= 1 then
         return 0;
      elsif Is_Prime (N) then
         return 1;
      end if;
      E := Ar.Is_Power_Exp (N);
      if E > 0 and then Is_Prime (Ar.Rootint (N, BI.To_Big_Integer (E))) then
         return E;
      end if;
      return 0;
   end Is_Prime_Power;

   function Is_Rough (N, K : BI.Big_Integer) return Boolean is
      M : constant Big := abs N;
   begin
      if M = 0 then
         return K = 0;
      elsif M = 1 or else K <= 2 then
         return True;
      elsif K > M then
         return False;
      end if;
      return Fa.Factor (M).First_Element >= K;
   end Is_Rough;

   function Is_Smooth (N, K : BI.Big_Integer) return Boolean is
      M : constant Big := abs N;
   begin
      if M <= 1 then
         return True;
      elsif K <= 1 then
         return False;
      elsif M <= K then
         return True;
      end if;
      return Fa.Factor (M).Last_Element <= K;
   end Is_Smooth;

   function Is_Sum_Of_Squares
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean
   is
      M : Big := abs N;
   begin
      if K = 0 then
         return M = 0;
      elsif K > 3 then
         return True;
      elsif K = 1 then
         return Ar.Is_Square (M);
      elsif M < 3 then
         return True;
      end if;
      M := M / 2 ** Twos (M);
      if K = 3 then
         --  Legendre: a sum of three squares unless 4**a * (8b + 7).
         return Twos (abs N) mod 2 = 1 or else M mod 8 /= 7;
      elsif M mod 4 = 3 then
         return False;
      end if;
      --  Two squares: no prime 3 mod 4 with an odd exponent.
      for Item of Fa.Factor_Exp (M) loop
         if Item.Exponent mod 2 = 1 and then Item.Prime mod 4 = 3 then
            return False;
         end if;
      end loop;
      return True;
   end Is_Sum_Of_Squares;

   --  PP.pm: _totpred. N is a totient value using primes whose P - 1 is
   --  a divisor below Max_D.
   function Totient_Predicate (N, Max_D : Big) return Boolean;

   function Totient_Predicate (N, Max_D : Big) return Boolean is
      Half : Big;
   begin
      if Max_D <= 1 or else N mod 2 = 1 then
         return False;
      elsif N / 2 ** Twos (N) = 1 then
         return True;
      end if;
      Half := N / 2;
      if Half = 1 or else (Half < Max_D and then Is_Prime (2 * Half + 1)) then
         return True;
      end if;
      for D of Fa.Divisors (Half) loop
         exit when D >= Max_D;
         declare
            P : constant Big := 2 * D + 1;
            R : Big := Half / D;
         begin
            if Is_Prime (P) then
               loop
                  if R = P or else Totient_Predicate (R, D) then
                     return True;
                  end if;
                  exit when R mod P /= 0;
                  R := R / P;
               end loop;
            end if;
         end;
      end loop;
      return False;
   end Totient_Predicate;

   function Is_Totient (N : BI.Big_Integer) return Boolean is
     (if N <= 1 then N = 1 else Totient_Predicate (N, N));
end Math_Prime_Util.Big.Predicates;
