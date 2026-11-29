with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
package body Math_Prime_Util.Big.Modular is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   subtype Big is BI.Big_Integer;
   use type Pr.Prime_Result;
   --  Terms of the direct product that factorialmod accepts.
   Direct_Limit : constant := 1_000_000;
   --  Smallest N for which factorialmod tests the modulus first.
   Screen_Limit : constant := 10_000;
   --  Smallest K for which a bigint binomial is refused (PP.pm binomial).
   Binomial_Limit : constant := 100;
   --  Largest index for which binomialmod reduces the product on the way.
   Small_Index_Limit : constant := 2_000;
   --  PP.pm: negmod. Zero gives undef; the modulus is |N|.
   function Negmod (A, N : BI.Big_Integer) return Optional_Big is
     (if N = 0 then Undefined else (True, (-A) mod abs N));
   --  PP.pm: submod, through Arith.Addmod of the negated subtrahend.
   function Submod (A, B, N : BI.Big_Integer) return Optional_Big is
     (Ar.Addmod (A, -B, N));
   --  PP.pm: muladdmod; the product is reduced once with the sum.
   function Muladdmod (A, B, C, N : BI.Big_Integer) return Optional_Big is
     (Ar.Addmod (A * B, C, N));
   --  PP.pm: mulsubmod; the product is reduced once with the difference.
   function Mulsubmod (A, B, C, N : BI.Big_Integer) return Optional_Big is
     (Ar.Addmod (A * B, -C, N));
   --  PP.pm: chinese2; one congruence at a time with Arith.Gcdext.
   function Chinese2 (Pairs : Congruence_List) return Chinese_Result is
      Sum : Big := 0;
      Lcm : Big := 1;
   begin
      for C of Pairs loop
         if C.Modulus = 0 then
            return (Defined => False);
         end if;
      end loop;
      if Pairs'Length = 0 then
         return (True, 0, 0);
      end if;
      for C of Pairs loop
         declare
            N : constant Big := abs C.Modulus;
            A : constant Big := C.Residue mod N;
            E : constant Ar.Bezout_Result := Ar.Gcdext (Lcm, N);
         begin
            if (A - Sum) mod E.D /= 0 then
               return (Defined => False);
            end if;
            --  Lcm * X = D modulo N, so (Lcm / D) * X = 1 modulo N / D.
            Sum := Sum + Lcm * ((((A - Sum) / E.D) * E.X) mod (N / E.D));
            Lcm := Lcm / E.D * N;
         end;
      end loop;
      return (True, Sum, Lcm);
   end Chinese2;
   function Chinese (Pairs : Congruence_List) return Optional_Big is
      R : constant Chinese_Result := Chinese2 (Pairs);
   begin
      return (if R.Defined then (True, R.Remainder) else Undefined);
   end Chinese;
   --  The product 2 * 3 * ... * T modulo M, stopping early at zero.
   function Product_Mod (T : Natural; M : Big) return Big;
   function Product_Mod (T : Natural; M : Big) return Big is
      R : Big := 1 mod M;
   begin
      for I in 2 .. T loop
         R := (R * BI.To_Big_Integer (I)) mod M;
         exit when R = 0;
      end loop;
      return R;
   end Product_Mod;
   --  Largest p * e over the prime powers p ** e of M; N! is zero modulo M
   --  from that N on, since p ** e divides N! once N >= p * e.
   function Zero_Bound (M : Big) return Big;
   function Zero_Bound (M : Big) return Big is
      R : Big := 0;
   begin
      for F of Fa.Factor_Exp (M) loop
         R := BI.Max (R, F.Prime * BI.To_Big_Integer (F.Exponent));
      end loop;
      return R;
   end Zero_Bound;
   function Factorialmod (N, M : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs M;
      Top : Big := N;
      Prime : Boolean;
   begin
      if M = 0 then
         return Undefined;
      elsif N >= Md or else Md = 1 then
         return (True, 0);
      elsif N <= BI.To_Big_Integer (Screen_Limit) then
         return (True, Product_Mod (BI.To_Integer (N), Md));
      end if;
      Prime := Pr.Is_Prime (Md) /= 0;
      if Prime then
         --  Wilson: N! * (M-1-N)! = (-1) ** (N+1) modulo a prime M.
         if N > Md / 2 then
            Top := Md - N - 1;
         end if;
      elsif N >= Zero_Bound (Md) then
         return (True, 0);
      end if;
      if Top > BI.To_Big_Integer (Direct_Limit) then
         raise Constraint_Error with "factorialmod: N is out of reach";
      end if;
      declare
         F : Big := Product_Mod (BI.To_Integer (Top), Md);
      begin
         if Top /= N then
            if Top mod 2 = 0 then
               F := Md - F;
            end if;
            F := Ar.Invmod (F, Md).Value;
         end if;
         return (True, F);
      end;
   end Factorialmod;
   --  C(N, K) odd exactly when K and N - K share no bit (0 < K < N).
   function Binomial_Is_Odd (N, K : Big) return Boolean;
   function Binomial_Is_Odd (N, K : Big) return Boolean is
      A : Big := K;
      B : Big := N - K;
   begin
      while A > 0 and then B > 0 loop
         if A mod 2 = 1 and then B mod 2 = 1 then
            return False;
         end if;
         A := A / 2;
         B := B / 2;
      end loop;
      return True;
   end Binomial_Is_Odd;
   --  C(N, K) modulo Md for 0 < K < N and a small index I = min (K, N-K):
   --  the product of the I top factors is reduced modulo Md * I! and then
   --  divided exactly by I!, so no intermediate exceeds that size.
   function Small_Index_Binomial (N, K, Md : Big) return Big;
   function Small_Index_Binomial (N, K, Md : Big) return Big is
      Index : constant Natural :=
        BI.To_Integer (if N - K < K then N - K else K);
      Fact : constant Big := Ar.Factorial (BI.To_Big_Integer (Index));
      Wide : constant Big := Md * Fact;
      Top : constant Big := N - BI.To_Big_Integer (Index);
      Prod : Big := 1;
   begin
      for I in 1 .. Index loop
         Prod := (Prod * (Top + BI.To_Big_Integer (I))) mod Wide;
      end loop;
      return (Prod / Fact) mod Md;
   end Small_Index_Binomial;
   function Binomialmod (N, K, M : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs M;
   begin
      if M = 0 then
         return Undefined;
      elsif Md = 1 then
         return (True, 0);
      elsif K = 0 or else K = N then
         return (True, 1);
      elsif N >= 0 and then (K < 0 or else K > N) then
         return (True, 0);
      elsif N < 0 and then K < 0 and then K > N then
         return (True, 0);
      elsif Md = 2 and then N >= 0 then
         return (True, (if Binomial_Is_Odd (N, K) then 1 else 0));
      elsif N >= 0 and then not Fits_U64 (N)
        and then K >= BI.To_Big_Integer (Binomial_Limit) and then K < N - 1
      then
         raise Constraint_Error with "binomialmod: bigint binomial refused";
      elsif N >= 0
        and then BI.Min (K, N - K) <= BI.To_Big_Integer (Small_Index_Limit)
      then
         return (True, Small_Index_Binomial (N, K, Md));
      end if;
      return (True, Ar.Binomial (N, K) mod Md);
   end Binomialmod;
   function Lucasuvmod (P, Q, K, N : BI.Big_Integer) return Lucas_Pair is
   begin
      if N = 0 then
         return (Defined => False);
      end if;
      declare
         R : constant Pr.Sequence_Result := Pr.Lucas_Sequence (abs N, P, Q, K);
      begin
         return (True, R.U, R.V);
      end;
   end Lucasuvmod;
   function Lucasumod (P, Q, K, N : BI.Big_Integer) return Optional_Big is
      R : constant Lucas_Pair := Lucasuvmod (P, Q, K, N);
   begin
      return (if R.Defined then (True, R.U) else Undefined);
   end Lucasumod;
   function Lucasvmod (P, Q, K, N : BI.Big_Integer) return Optional_Big is
      R : constant Lucas_Pair := Lucasuvmod (P, Q, K, N);
   begin
      return (if R.Defined then (True, R.V) else Undefined);
   end Lucasvmod;
end Math_Prime_Util.Big.Modular;
