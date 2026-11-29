with Ada.Containers.Ordered_Maps;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Errors;
with Math_Prime_Util.Vec;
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
   function Mulm (A, B, N : Big) return Big;
   function Mulm (A, B, N : Big) return Big is ((A * B) mod N);
   --  A ** K modulo N for N above zero and K nonnegative.
   function Powm (A, K, N : Big) return Big;
   function Powm (A, K, N : Big) return Big is
   begin
      return Ar.Powmod (A, K, N).Value;
   end Powm;
   --  Inverse of A modulo N; the caller guarantees that A is a unit.
   function Invm (A, N : Big) return Big;
   function Invm (A, N : Big) return Big is
      R : constant Optional_Big := Ar.Invmod (A, N);
   begin
      if not R.Defined then
         raise Constraint_Error with "roots: no inverse";
      end if;
      return R.Value;
   end Invm;
   --  C (N, K) modulo Md for N above U64'Last, 0 < K < N and the index
   --  I = min (K, N - K). A number above 6432 bits is beyond the Ada big
   --  integer limit and C (N, I) is far larger, so neither the exact value
   --  nor I! is formed. Only the primes of Md up to I can cancel between
   --  the I top factors and the factors of I!: they are stripped from
   --  both and counted, and the remaining factors are multiplied modulo Md
   --  (those of I! are coprime to Md and inverted). The primes come back
   --  as a power. No number grows beyond Md * Md or the size of N.
   function Stripped_Binomial (N, K, Md : Big) return Big;
   function Stripped_Binomial (N, K, Md : Big) return Big is
      Index : constant Big := BI.Min (K, N - K);
      Top : constant Big := N - Index;
      Primes : Int_Vector;
      Rest : Big := Md;
      P : Big := 2;
      I : Big := 1;
      Num : Big := 1;
      Den : Big := 1;
   begin
      while P <= Index and then Rest > 1 loop
         if Rest mod P = 0 then
            Primes.Append (P);
            while Rest mod P = 0 loop
               Rest := Rest / P;
            end loop;
         end if;
         P := P + 1;
      end loop;
      declare
         Counts : array (1 .. Natural (Primes.Length)) of Big :=
           [others => 0];
         Result : Big;
      begin
         while I <= Index loop
            declare
               Up : Big := Top + I;
               Down : Big := I;
            begin
               for J in Counts'Range loop
                  while Up mod Primes.Element (J) = 0 loop
                     Up := Up / Primes.Element (J);
                     Counts (J) := Counts (J) + 1;
                  end loop;
                  while Down mod Primes.Element (J) = 0 loop
                     Down := Down / Primes.Element (J);
                     Counts (J) := Counts (J) - 1;
                  end loop;
               end loop;
               Num := Mulm (Num, Up, Md);
               Den := Mulm (Den, Down, Md);
            end;
            I := I + 1;
         end loop;
         Result := Mulm (Num, Invm (Den, Md), Md);
         for J in Counts'Range loop
            Result := Mulm (Result, Powm (Primes.Element (J), Counts (J), Md),
                            Md);
         end loop;
         return Result;
      end;
   end Stripped_Binomial;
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
         if not Fits_U64 (BI.Min (K, N - K)) then
            raise Constraint_Error with "binomialmod: index beyond U64";
         end if;
         return (True, Stripped_Binomial (N, K, Md));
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
   --  Roots: sqrtmod, allsqrtmod, rootmod, allrootmod, is_qr, qnr and
   --  cornacchia, after PP.pm (_sqrtmod_prime, _sqrtmod_prime_power,
   --  _allsqrtmodpk, _rootmod_prime_splitk, _allrootmod_prime_power,
   --  cornacchia) and reference/mpu/rootmod.c (the same algorithms).
   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting
     ("<" => BI."<");
   --  Largest subgroup order searched for a discrete logarithm.
   Dlog_Limit : constant := 10_000_000;
   --  Largest Y range that Cornacchia searches for a composite N.
   Cornacchia_Limit : constant := 10_000_000;
   --  Append with the cap of Maximum_Roots roots.
   procedure Add (V : in out Int_Vector; X : Big);
   procedure Add (V : in out Int_Vector; X : Big) is
   begin
      if Natural (V.Length) >= Maximum_Roots then
         raise Math_Prime_Util.Errors.Maximum_Roots_Exceeded
           with "too many roots";
      end if;
      V.Append (X);
   end Add;
   --  Remove repeated values of a sorted vector.
   procedure Unique (V : in out Int_Vector);
   procedure Unique (V : in out Int_Vector) is
      R : Int_Vector;
   begin
      Sorting.Sort (V);
      for I in 1 .. Natural (V.Length) loop
         if R.Is_Empty or else R.Last_Element /= V.Element (I) then
            R.Append (V.Element (I));
         end if;
      end loop;
      V := R;
   end Unique;
   --  Chinese remainder of two congruences with coprime moduli.
   function Crt2 (R1, M1, R2, M2 : Big) return Big;
   function Crt2 (R1, M1, R2, M2 : Big) return Big is
      A : constant Big := R1 mod M1;
      T : constant Big := Mulm (R2 - A, Invm (M1, M2), M2);
   begin
      return A + M1 * T;
   end Crt2;
   --  PP.pm: _sqrtmod_prime (Tonelli-Shanks with the p mod 4 = 3 and
   --  p mod 8 = 5 shortcuts) for a prime P and A below P; undefined when
   --  A is not a square.
   function Sqrt_Prime (A, P : Big) return Optional_Big;
   function Sqrt_Prime (A, P : Big) return Optional_Big is
      Q : constant Big := P - 1;
      E, RR, MM : Natural := 0;
      R, M, T, Z, B, X, Odd : Big;
   begin
      if P = 2 then
         return (True, A mod 2);
      elsif P mod 4 = 3 then
         R := Powm (A, (P + 1) / 4, P);
         return (if Mulm (R, R, P) = A then (True, R) else Undefined);
      elsif P mod 8 = 5 then
         M := (A + A) mod P;
         T := Powm (M, (P - 5) / 8, P);
         Z := Mulm (M, Mulm (T, T, P), P);
         R := Mulm (T, Mulm (A, (Z - 1) mod P, P), P);
         return (if Mulm (R, R, P) = A then (True, R) else Undefined);
      elsif Powm (A, Q / 2, P) /= 1 then
         return Undefined;
      end if;
      Odd := Q;
      while Odd mod 2 = 0 loop
         Odd := Odd / 2;
         E := E + 1;
      end loop;
      T := 3;
      while Ar.Kronecker (T, P) /= -1 loop
         T := T + 2;
      end loop;
      Z := Powm (T, Odd, P);
      B := Powm (A, Odd, P);
      RR := E;
      X := Powm (A, (Odd + 1) / 2, P);
      while B /= 1 loop
         T := B;
         MM := 0;
         while MM < RR and then T /= 1 loop
            T := Mulm (T, T, P);
            MM := MM + 1;
         end loop;
         if MM >= RR then
            return Undefined;
         end if;
         T := Powm (Z, 2 ** (RR - MM - 1), P);
         X := Mulm (X, T, P);
         Z := Mulm (T, T, P);
         B := Mulm (B, Z, P);
         RR := MM;
      end loop;
      return (if Mulm (X, X, P) = A then (True, X) else Undefined);
   end Sqrt_Prime;
   --  PP.pm: _sqrtmod_prime_power. A root of A modulo P ** E for a prime
   --  P, by Hensel lifting; undefined when there is none.
   function Sqrt_Prime_Power (A, P : Big; E : Positive) return Optional_Big;
   function Sqrt_Prime_Power (A, P : Big; E : Positive) return Optional_Big is
      N, PK, NP, S1, T1, T2, G : Big;
      S, R, D : Optional_Big;
      Reduced : Positive;
   begin
      if E = 1 then
         N := A mod P;
         if P = 2 or else N = 0 then
            return (True, N);
         end if;
         R := Sqrt_Prime (N, P);
         return (if R.Defined and then Mulm (R.Value, R.Value, P) = N
                 then R else Undefined);
      end if;
      N := P ** E;
      PK := P * P;
      if A mod N = 0 then
         return (True, 0);
      elsif A mod PK = 0 then
         S := Sqrt_Prime_Power (A / PK, P, E - 2);
         return (if S.Defined then (True, S.Value * P) else Undefined);
      elsif A mod P = 0 then
         return Undefined;
      end if;
      Reduced := (if P > 2 or else E < 5 then (E + 1) / 2 else (E + 3) / 2);
      S := Sqrt_Prime_Power (A, P, Reduced);
      if not S.Defined then
         return Undefined;
      end if;
      S1 := S.Value;
      NP := (if P = 2 then N * P else N);
      T1 := (A - S1 * S1) mod NP;
      T2 := (S1 + S1) mod NP;
      G := Ar.Gcd (T1, T2);
      D := Ar.Divmod (T1 / G, T2 / G, N);
      if not D.Defined then
         return Undefined;
      end if;
      R := (True, (S1 + D.Value) mod N);
      return (if Mulm (R.Value, R.Value, N) = A mod N then R else Undefined);
   end Sqrt_Prime_Power;
   --  PP.pm: _sqrtmod_composite for A reduced modulo N, N above two.
   function Sqrt_Composite (A, N : Big) return Optional_Big;
   function Sqrt_Composite (A, N : Big) return Optional_Big is
      Sum : Big := 0;
      Lcm : Big := 1;
   begin
      if A <= 1 then
         return (True, A);
      elsif Ar.Is_Square (A) then
         return (True, Ar.Sqrtint (A));
      end if;
      for F of Fa.Factor_Exp (N) loop
         declare
            FE : constant Big := F.Prime ** F.Exponent;
            S : constant Optional_Big :=
              Sqrt_Prime_Power (A, F.Prime, F.Exponent);
         begin
            if not S.Defined then
               return Undefined;
            end if;
            Sum := (Lcm * Mulm (Invm (Lcm mod FE, FE),
                                (S.Value mod FE) - (Sum mod FE), FE)
                    + Sum) mod N;
            Lcm := Lcm * FE;
         end;
      end loop;
      return (True, Sum);
   end Sqrt_Composite;
   function Sqrtmod (A, N : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs N;
      X : Big;
      R : Optional_Big;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md = 1 then
         return (True, 0);
      end if;
      X := A mod Md;
      if X <= 1 then
         return (True, X);
      end if;
      R := (if Pr.Is_Prime (Md) /= 0 then Sqrt_Prime (X, Md)
            else Sqrt_Composite (X, Md));
      if R.Defined and then Md - R.Value < R.Value then
         return (True, Md - R.Value);
      end if;
      return R;
   end Sqrtmod;
   --  PP.pm: _allsqrtmodpk. All roots of A modulo P ** K for a prime P.
   --  PP.pm computes Q * (PJ - 1) mod PK in native floating point once the
   --  product passes 2**64 (docs/upstream-findings.md finding 19); the
   --  exact product is used here.
   function All_Sqrt_PK (A, P : Big; K : Positive) return Int_Vector;
   function All_Sqrt_PK (A, P : Big; K : Positive) return Int_Vector is
      PK : constant Big := P ** K;
      Result : Int_Vector;
   begin
      if A mod P = 0 then
         if A mod PK = 0 then
            declare
               Low : constant Big := P ** (K / 2);
               High : constant Big := (if K mod 2 = 1 then Low * P else Low);
               I : Big := 0;
            begin
               while I < Low loop
                  Add (Result, High * I);
                  I := I + 1;
               end loop;
               return Result;
            end;
         end if;
         declare
            A2 : constant Big := A / P;
         begin
            if A2 mod P /= 0 then
               return Result;
            end if;
            declare
               PJ : constant Big := PK / P;
               Sub : constant Int_Vector := All_Sqrt_PK (A2 / P, P, K - 2);
            begin
               for J in 1 .. Natural (Sub.Length) loop
                  declare
                     QP : constant Big := Sub.Element (J) * P;
                     I : Big := 0;
                  begin
                     while I < P loop
                        Add (Result, I * PJ + QP);
                        I := I + 1;
                     end loop;
                  end;
               end loop;
               return Result;
            end;
         end;
      end if;
      declare
         S : constant Optional_Big := Sqrt_Prime_Power (A, P, K);
      begin
         if not S.Defined then
            return Result;
         end if;
         Add (Result, S.Value);
         if P /= 2 or else K >= 2 then
            Add (Result, PK - S.Value);
         end if;
         if P = 2 and then K > 2 then
            declare
               Q2 : constant Big := Mulm (S.Value, PK / P - 1, PK);
            begin
               Add (Result, Q2);
               Add (Result, PK - Q2);
            end;
         end if;
         return Result;
      end;
   end All_Sqrt_PK;
   --  PP.pm: _allsqrtmodfact. All roots of A modulo N, factored as F from
   --  index From on, combined by the Chinese remainder theorem.
   function All_Sqrt_Fact
     (A, N : Big; F : Fa.Prime_Power_Vector; From : Positive)
      return Int_Vector;
   function All_Sqrt_Fact
     (A, N : Big; F : Fa.Prime_Power_Vector; From : Positive)
      return Int_Vector
   is
      P : constant Big := F.Element (From).Prime;
      K : constant Positive := F.Element (From).Exponent;
      Own : constant Int_Vector := All_Sqrt_PK (A, P, K);
   begin
      if From = F.Last_Index then
         return Own;
      end if;
      declare
         PK : constant Big := P ** K;
         N2 : constant Big := N / PK;
         Rest : constant Int_Vector := All_Sqrt_Fact (A, N2, F, From + 1);
         Result : Int_Vector;
      begin
         for I in 1 .. Natural (Rest.Length) loop
            for J in 1 .. Natural (Own.Length) loop
               Add (Result, Crt2 (Rest.Element (I), N2, Own.Element (J), PK));
            end loop;
         end loop;
         return Result;
      end;
   end All_Sqrt_Fact;
   --  The factorization of N, with the prime test first as PP.pm does.
   function Factors_Of (N : Big) return Fa.Prime_Power_Vector;
   function Factors_Of (N : Big) return Fa.Prime_Power_Vector is
      Result : Fa.Prime_Power_Vector;
   begin
      if Pr.Is_Prime (N) /= 0 then
         Result.Append (Fa.Prime_Power'(Prime => N, Exponent => 1));
         return Result;
      end if;
      return Fa.Factor_Exp (N);
   end Factors_Of;
   function Allsqrtmod (A, N : BI.Big_Integer) return Int_Vector is
      Md : constant Big := abs N;
      Result : Int_Vector;
   begin
      if Md = 0 then
         return Result;
      elsif Md = 1 then
         Result.Append (0);
         return Result;
      end if;
      Result := All_Sqrt_Fact (A mod Md, Md, Factors_Of (Md), 1);
      Sorting.Sort (Result);
      return Result;
   end Allsqrtmod;
   --  PP.pm: _find_ts_generator. A K-th root generator Y of the K-Sylow
   --  subgroup of the units modulo P and M = Y ** (K ** (E - 1)).
   procedure Find_Generator (K, P : Big; Y, M : out Big);
   procedure Find_Generator (K, P : Big; Y, M : out Big) is
      E : Natural := 0;
      R : Big := P - 1;
      X : Big := 2;
   begin
      while R mod K = 0 loop
         R := R / K;
         E := E + 1;
      end loop;
      M := 1;
      loop
         Y := Powm (X, R, P);
         if Y /= 1 then
            M := Powm (Y, K ** (E - 1), P);
         end if;
         if X >= P then
            raise Constraint_Error with "roots: bad Tonelli-Shanks input";
         end if;
         X := X + 1;
         exit when M /= 1;
      end loop;
   end Find_Generator;
   --  The X in 0 .. K - 1 with M ** X = Z modulo P, where M has order K.
   function Dlog (Z, M, P, K : Big) return Big;
   function Dlog (Z, M, P, K : Big) return Big is
      T : Big := 1;
      X : Big := 0;
   begin
      if K > BI.To_Big_Integer (Dlog_Limit) then
         raise Constraint_Error with "roots: logarithm out of reach";
      end if;
      while X < K loop
         if T = Z then
            return X;
         end if;
         T := Mulm (T, M, P);
         X := X + 1;
      end loop;
      return 0;
   end Dlog;
   --  PP.pm: _ts_rootmod. A K-th root of A modulo the prime P by
   --  Tonelli-Shanks for a prime K that divides P - 1; zero on failure.
   function TS_Rootmod (A, K, P, Y0, M0 : Big) return Big;
   function TS_Rootmod (A, K, P, Y0, M0 : Big) return Big is
      E : Natural := 0;
      R : Big := P - 1;
      Y : Big := Y0;
      M : Big := M0;
      X, AA, T, Z, KZ : Big;
      L : Natural;
   begin
      while R mod K = 0 loop
         R := R / K;
         E := E + 1;
      end loop;
      X := Powm (A, Invm (K mod R, R), P);
      --  As PP.pm does, a zero A (the earlier call found no root) gives a
      --  zero AA, and the loop below then returns zero.
      AA := (if A = 0 then 0 else Mulm (Powm (X, K, P), Invm (A, P), P));
      if Y = 0 and then AA /= 1 then
         Find_Generator (K, P, Y, M);
      end if;
      while AA /= 1 loop
         L := 1;
         T := AA;
         Z := 0;
         while T /= 1 loop
            if L >= E then
               return 0;
            end if;
            Z := T;
            T := Powm (T, K, P);
            L := L + 1;
         end loop;
         KZ := (-Dlog (Z, M, P, K)) mod K;
         M := Powm (M, KZ, P);
         T := Powm (Y, KZ * K ** (E - L), P);
         E := L - 1;
         X := Mulm (X, T, P);
         Y := Powm (T, K, P);
         if Y <= 1 then
            return 0;
         end if;
         AA := Mulm (AA, Y, P);
      end loop;
      return X;
   end TS_Rootmod;
   --  PP.pm: _rootmod_prime_splitk. A K-th root of A modulo a prime P.
   function Root_Prime (A0, K, P : Big) return Optional_Big;
   function Root_Prime (A0, K, P : Big) return Optional_Big is
      A : constant Big := A0 mod P;
      P1 : constant Big := P - 1;
      G : Big;
      R : Big := A;
      Y, M, KG, PG : Big;
      Count : Natural;
   begin
      if A <= 1 then
         return (True, A);
      elsif K = 2 then
         return Sqrt_Prime (A, P);
      end if;
      G := Ar.Gcd (K, P1);
      if G /= 1 then
         for F of Fa.Factor_Exp (G) loop
            exit when R = 0;
            Find_Generator (F.Prime, P, Y, M);
            Count := F.Exponent;
            while Count > 0 loop
               R := TS_Rootmod (R, F.Prime, P, Y, M);
               Count := Count - 1;
            end loop;
         end loop;
      end if;
      if G /= K then
         KG := K / G;
         PG := P1 / G;
         R := Powm (R, Invm (KG mod PG, PG), P);
      end if;
      return (if Powm (R, K, P) = A then (True, R) else Undefined);
   end Root_Prime;
   --  PP.pm: _ts_prime. A root R of A modulo the prime P for a prime K
   --  that divides P - 1, with Z a primitive K-th root of unity.
   procedure TS_Prime (A, K, P : Big; R, Z : out Big);
   procedure TS_Prime (A, K, P : Big; R, Z : out Big) is
      Odd : Big := P - 1;
      KE, B, T, Y, AA, TT : Big;
   begin
      while Odd mod K = 0 loop
         Odd := Odd / K;
      end loop;
      KE := (P - 1) / Odd;
      R := Powm (A, Invm (K mod Odd, Odd), P);
      B := Mulm (Powm (R, K, P), Invm (A, P), P);
      T := 2;
      loop
         TT := Powm (T, Odd, P);
         Y := Powm (TT, KE / K, P);
         T := T + 1;
         exit when Y /= 1;
      end loop;
      while KE /= K loop
         KE := KE / K;
         T := TT;
         TT := Powm (TT, K, P);
         AA := Powm (B, KE / K, P);
         while AA /= 1 loop
            R := Mulm (R, T, P);
            B := Mulm (B, TT, P);
            AA := Mulm (AA, Y, P);
         end loop;
      end loop;
      Z := TT;
   end TS_Prime;
   --  PP.pm: _allrootmod_prime. All roots of A modulo a prime P for a
   --  prime K.
   function All_Root_Prime (A0, K, P : Big) return Int_Vector;
   function All_Root_Prime (A0, K, P : Big) return Int_Vector is
      A : constant Big := A0 mod P;
      Result : Int_Vector;
      G : Big;
      R, Z, R2 : Big;
   begin
      if P = 2 or else A = 0 then
         Result.Append (A);
         return Result;
      end if;
      G := Ar.Gcd (K, P - 1);
      if G = 1 then
         Result.Append (Powm (A, Invm (K mod (P - 1), P - 1), P));
         return Result;
      elsif Powm (A, (P - 1) / G, P) /= 1 then
         return Result;
      elsif P = 3 then
         Result.Append (1);
         Result.Append (2);
         return Result;
      end if;
      TS_Prime (A, K, P, R, Z);
      if Z = 0 or else Powm (R, K, P) /= A then
         raise Constraint_Error with "allrootmod: failed to find root";
      end if;
      Result.Append (R);
      R2 := Mulm (R, Z, P);
      while R2 /= R and then BI.To_Big_Integer (Integer (Result.Length)) < K
      loop
         Result.Append (R2);
         R2 := Mulm (R2, Z, P);
      end loop;
      if R2 /= R then
         raise Constraint_Error with "allrootmod: excess roots found";
      end if;
      return Result;
   end All_Root_Prime;
   --  The Hensel step of PP.pm _allrootmod_prime_power: S lifted modulo N
   --  with the Newton quotient reduced by the gcd of its parts. Modulus
   --  NP is the working modulus (N, or N * P when K = P).
   function Lift (A, K, S, N, NP : Big) return Big;
   function Lift (A, K, S, N, NP : Big) return Big is
      T : constant Big := Powm (S, K - 1, NP);
      T1 : constant Big := (A - T * S) mod NP;
      T2 : constant Big := Mulm (K, T, NP);
      G : constant Big := Ar.Gcd (T1, T2);
   begin
      return (S + Mulm (T1 / G, Invm ((T2 / G) mod N, N), N)) mod N;
   end Lift;
   --  PP.pm: _allrootmod_prime_power. All roots of A modulo P ** E for a
   --  prime P and a prime K.
   function All_Root_PP (A, K, P : Big; E : Positive) return Int_Vector;
   function All_Root_PP (A, K, P : Big; E : Positive) return Int_Vector is
      N : constant Big := P ** E;
      Result : Int_Vector;
   begin
      if E = 1 then
         return All_Root_Prime (A, K, P);
      end if;
      if A mod N = 0 then
         declare
            T : constant Natural :=
              Natural (BI.To_Integer (BI.To_Big_Integer (E - 1) / K + 1));
            NT : constant Big := P ** T;
            NR : constant Big := P ** (E - T);
            I : Big := 0;
         begin
            while I < NR loop
               Add (Result, Mulm (I, NT, N));
               I := I + 1;
            end loop;
            return Result;
         end;
      end if;
      if K < BI.To_Big_Integer (E) then
         declare
            KK : constant Positive := Positive (BI.To_Integer (K));
            PK : constant Big := P ** KK;
         begin
            if A mod PK = 0 then
               declare
                  PE1 : constant Big := P ** (KK - 1);
                  PEK : constant Big := P ** (E - KK + 1);
                  Sub : constant Int_Vector :=
                    All_Root_PP (A / PK, K, P, E - KK);
               begin
                  for J in 1 .. Natural (Sub.Length) loop
                     declare
                        RP : constant Big := Mulm (Sub.Element (J), P, N);
                        I : Big := 0;
                     begin
                        while I < PE1 loop
                           Add (Result, (I * PEK + RP) mod N);
                           I := I + 1;
                        end loop;
                     end;
                  end loop;
                  return Result;
               end;
            end if;
         end;
      end if;
      if A mod P = 0 then
         return Result;
      end if;
      declare
         Reduced : constant Positive :=
           (if P > 2 or else E < 5 then (E + 1) / 2 else (E + 3) / 2);
         Sub : constant Int_Vector := All_Root_PP (A, K, P, Reduced);
      begin
         if K /= P then
            for J in 1 .. Natural (Sub.Length) loop
               Add (Result, Lift (A, K, Sub.Element (J), N, N));
            end loop;
            return Result;
         end if;
         declare
            NP : constant Big := N * P;
            NDP : constant Big := N / P;
            Hits : Int_Vector;
         begin
            for J in 1 .. Natural (Sub.Length) loop
               declare
                  R : constant Big := Lift (A, K, Sub.Element (J), N, NP);
               begin
                  if Powm (R, K, N) = A mod N then
                     Hits.Append (R);
                  end if;
               end;
            end loop;
            for J in 1 .. Natural (Hits.Length) loop
               declare
                  I : Big := 0;
               begin
                  while I < K loop
                     Add (Result,
                          Mulm (Hits.Element (J), (I * NDP + 1) mod N, N));
                     I := I + 1;
                  end loop;
               end;
            end loop;
            Unique (Result);
            return Result;
         end;
      end;
   end All_Root_PP;
   --  PP.pm: _allrootmod_kprime for a prime K and N factored as F.
   function All_Root_Kprime
     (A, K, N : Big; F : Fa.Prime_Power_Vector) return Int_Vector;
   function All_Root_Kprime
     (A, K, N : Big; F : Fa.Prime_Power_Vector) return Int_Vector
   is
      Acc : Big := 1;
      Roots : Int_Vector;
      First : Boolean := True;
   begin
      if K = 2 then
         return All_Sqrt_Fact (A, N, F, 1);
      end if;
      for X of F loop
         declare
            FE : constant Big := X.Prime ** X.Exponent;
            Own : constant Int_Vector :=
              All_Root_PP (A, K, X.Prime, X.Exponent);
            Next : Int_Vector;
         begin
            if Own.Is_Empty then
               return Next;
            end if;
            if First then
               Roots := Own;
            else
               for I in 1 .. Natural (Roots.Length) loop
                  for J in 1 .. Natural (Own.Length) loop
                     Add (Next,
                          Crt2 (Roots.Element (I), Acc, Own.Element (J), FE));
                  end loop;
               end loop;
               Roots := Next;
            end if;
            First := False;
            Acc := Acc * FE;
         end;
      end loop;
      return Roots;
   end All_Root_Kprime;
   function Allrootmod (A, K, N : BI.Big_Integer) return Int_Vector is
      Md : constant Big := abs N;
      X : Big;
      KK : Big := K;
      Result : Int_Vector;
   begin
      if Md = 0 then
         return Result;
      end if;
      X := A mod Md;
      if Md = 1 then
         Result.Append (X);
         return Result;
      end if;
      if K = 0 then
         if X = 1 then
            declare
               I : Big := 0;
            begin
               while I < Md loop
                  Add (Result, I);
                  I := I + 1;
               end loop;
            end;
         end if;
         return Result;
      elsif K < 0 then
         declare
            Inv : constant Optional_Big := Ar.Invmod (X, Md);
         begin
            if X = 0 or else not Inv.Defined or else Inv.Value <= 0 then
               return Result;
            end if;
            X := Inv.Value;
            KK := -K;
         end;
      end if;
      if Md = 2 or else KK = 1 then
         Result.Append (X);
         return Result;
      end if;
      declare
         F : constant Fa.Prime_Power_Vector := Factors_Of (Md);
      begin
         if Pr.Is_Prime (KK) /= 0 then
            Result := All_Root_Kprime (X, KK, Md, F);
         else
            Result.Append (X);
            for P of Fa.Factor (KK) loop
               declare
                  Next : Int_Vector;
               begin
                  for I in 1 .. Natural (Result.Length) loop
                     declare
                        Part : constant Int_Vector :=
                          All_Root_Kprime (Result.Element (I), P, Md, F);
                     begin
                        for J in 1 .. Natural (Part.Length) loop
                           Add (Next, Part.Element (J));
                        end loop;
                     end;
                  end loop;
                  Result := Next;
               end;
            end loop;
         end if;
      end;
      Sorting.Sort (Result);
      return Result;
   end Allrootmod;
   --  PP.pm: _rootmod_composite1 for A in 2 .. N - 1, K of two or more and
   --  N of two or more.
   --  PP.pm: _rootmod_prime_power. One K-th root of A modulo P ** E for a
   --  prime K and a prime P: the root modulo P, then one Hensel lift for
   --  each halving of the exponent, and the P ** K | A reduction. The
   --  roots of the modulus are not listed. Undefined when there is none.
   function Root_Prime_Power (A, K, P : Big; E : Positive)
      return Optional_Big;
   function Root_Prime_Power (A, K, P : Big; E : Positive)
      return Optional_Big
   is
      N : constant Big := P ** E;
      Reduced : constant Positive :=
        (if P > 2 or else E < 5 then (E + 1) / 2 else (E + 3) / 2);
      S, D : Optional_Big;
      NP, T, T1, T2, G, R : Big;
   begin
      if K = 2 then
         return Sqrt_Prime_Power (A, P, E);
      elsif E = 1 then
         return Root_Prime (A, K, P);
      elsif A mod N = 0 then
         return (True, 0);
      end if;
      if K < BI.To_Big_Integer (E) then
         declare
            KK : constant Positive := Positive (BI.To_Integer (K));
            PK : constant Big := P ** KK;
         begin
            if A mod PK = 0 then
               S := Root_Prime_Power (A / PK, K, P, E - KK);
               return (if S.Defined then (True, S.Value * P) else Undefined);
            end if;
         end;
      end if;
      if A mod P = 0 then
         return Undefined;
      end if;
      S := Root_Prime_Power (A, K, P, Reduced);
      if not S.Defined then
         return Undefined;
      end if;
      NP := (if P = K then N * P else N);
      T := Powm (S.Value, K - 1, NP);
      T1 := (A - T * S.Value) mod NP;
      T2 := Mulm (K, T, NP);
      G := Ar.Gcd (T1, T2);
      D := Ar.Divmod (T1 / G, T2 / G, N);
      if not D.Defined then
         return Undefined;
      end if;
      R := (S.Value + D.Value) mod N;
      return (if Powm (R, K, N) = A mod N then (True, R) else Undefined);
   end Root_Prime_Power;
   --  PP.pm: _rootmod_composite2 for one prime power P ** E. A K that is
   --  no prime takes one root for each prime factor of K in turn. A first
   --  factor without a root means no root at all; a later one may fail
   --  for want of the root that was chosen, and then the list of all roots
   --  decides, as in PP.pm.
   function Root_Prime_Power_Any (A, K, P : Big; E : Positive)
      return Optional_Big;
   function Root_Prime_Power_Any (A, K, P : Big; E : Positive)
      return Optional_Big
   is
      R : Optional_Big := (True, A);
      First : Boolean := True;
   begin
      if Pr.Is_Prime (K) /= 0 then
         return Root_Prime_Power (A, K, P, E);
      end if;
      for F of Fa.Factor (K) loop
         R := Root_Prime_Power (R.Value, F, P, E);
         if not R.Defined then
            if First then
               return Undefined;
            end if;
            declare
               All_Roots : constant Int_Vector := Allrootmod (A, K, P ** E);
            begin
               return (if All_Roots.Is_Empty then Undefined
                       else (True, All_Roots.First_Element));
            end;
         end if;
         First := False;
      end loop;
      return R;
   end Root_Prime_Power_Any;
   function Root_Composite (A, K, N : Big) return Optional_Big;
   function Root_Composite (A, K, N : Big) return Optional_Big is
      R : Optional_Big;
   begin
      if Ar.Is_Power (A, K) then
         return (True, Ar.Rootint (A, K));
      elsif Pr.Is_Prime (N) /= 0 then
         return Root_Prime (A, K, N);
      end if;
      declare
         F : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (N);
         List : Congruence_List (1 .. Natural (F.Length));
      begin
         for I in List'Range loop
            declare
               P : constant Big := F.Element (I).Prime;
               FE : constant Big := P ** F.Element (I).Exponent;
               AA : constant Big := A mod FE;
            begin
               if F.Element (I).Exponent = 1 then
                  R := Root_Prime (AA, K, P);
               elsif AA = 0 then
                  R := (True, 0);
               else
                  --  As PP.pm does, take the first (smallest) of all the
                  --  roots; a modulus with more roots than the list may
                  --  hold gets one root computed directly.
                  declare
                     All_Roots : Int_Vector;
                  begin
                     All_Roots := Allrootmod (AA, K, FE);
                     R := (if All_Roots.Is_Empty then Undefined
                           else (True, All_Roots.First_Element));
                  exception
                     when Math_Prime_Util.Errors.Maximum_Roots_Exceeded =>
                        R := Root_Prime_Power_Any
                          (AA, K, P, F.Element (I).Exponent);
                  end;
               end if;
               if not R.Defined or else Powm (R.Value, K, FE) /= AA then
                  return Undefined;
               end if;
               List (I) := (R.Value, FE);
            end;
         end loop;
         if List'Length = 1 then
            return R;
         end if;
         R := Chinese (List);
         if not R.Defined or else Powm (R.Value, K, N) /= A mod N then
            raise Constraint_Error with "rootmod: bad composite root";
         end if;
         return R;
      end;
   end Root_Composite;
   function Rootmod (A, K, N : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs N;
      X : Big;
      KK : Big := K;
      R : Optional_Big;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md = 1 then
         return (True, 0);
      end if;
      X := A mod Md;
      if X = 0 then
         return (if K <= 0 then Undefined else (True, 0));
      end if;
      if K < 0 then
         declare
            Inv : constant Optional_Big := Ar.Invmod (X, Md);
         begin
            if not Inv.Defined or else Inv.Value <= 0 then
               return Undefined;
            end if;
            X := Inv.Value;
            KK := -K;
         end;
      end if;
      if KK = 0 and then X /= 1 then
         return Undefined;
      elsif KK = 0 or else X = 1 then
         return (True, 1);
      elsif KK = 1 then
         return (True, X);
      end if;
      R := Root_Composite (X, KK, Md);
      if R.Defined and then KK = 2 and then Md - R.Value < R.Value then
         return (True, Md - R.Value);
      end if;
      return R;
   end Rootmod;
   function Is_Qr (A, N : BI.Big_Integer) return Boolean is
      Md : constant Big := abs N;
      X : Big;
   begin
      if Md = 0 then
         return False;
      elsif Md <= 2 then
         return True;
      end if;
      X := A mod Md;
      if X <= 1 then
         return True;
      end if;
      for F of Fa.Factor_Exp (Md) loop
         if not (F.Exponent = 1 and then Ar.Kronecker (X, F.Prime) = 1)
           and then not Sqrt_Prime_Power (X, F.Prime, F.Exponent).Defined
         then
            return False;
         end if;
      end loop;
      return True;
   end Is_Qr;
   function Qnr (N : BI.Big_Integer) return Optional_Big is
      Md : Big := abs N;
      A : Big;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md <= 2 then
         return (True, Md);
      elsif Ar.Kronecker (2, Md) = -1 then
         return (True, 2);
      end if;
      if Pr.Is_Prime (Md) /= 0 then
         A := 3;
         while A < Md loop
            if Ar.Kronecker (A, Md) = -1 then
               return (True, A);
            end if;
            A := Pr.Next_Prime (A);
         end loop;
         return (True, 0);
      end if;
      if Md mod 2 = 0 then
         declare
            E : Natural := 0;
         begin
            while Md mod 2 = 0 loop
               Md := Md / 2;
               E := E + 1;
            end loop;
            if Md = 1 or else E >= 2 then
               return (True, 2);
            end if;
         end;
      end if;
      if Md mod 3 = 0 or else Md mod 5 = 0 or else Md mod 11 = 0
        or else Md mod 13 = 0 or else Md mod 19 = 0
      then
         return (True, 2);
      end if;
      declare
         F : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (Md);
      begin
         A := 2;
         while A < Md loop
            for X of F loop
               if A < X.Prime and then Ar.Kronecker (A, X.Prime) = -1 then
                  return (True, A);
               end if;
            end loop;
            A := Pr.Next_Prime (A);
         end loop;
      end;
      return (True, 0);
   end Qnr;
   function Cornacchia (D, N : BI.Big_Integer) return Cornacchia_Result is
   begin
      if N = 0 then
         return (True, 0, 0);
      elsif D = 0 then
         return (if Ar.Is_Square (N) then (True, Ar.Sqrtint (N), 0)
                 else (Defined => False));
      elsif Pr.Is_Prime (N) /= 0 then
         declare
            Neg : constant Big := (-D) mod N;
            U : Optional_Big;
            L, A, B, RK, T : Big;
         begin
            if Neg = 0 then
               return (if D = N then (True, 0, 1) else (Defined => False));
            elsif Ar.Kronecker (Neg, N) = -1 then
               return (Defined => False);
            end if;
            U := Sqrt_Prime (Neg, N);
            if not U.Defined then
               return (Defined => False);
            end if;
            A := N;
            B := (if U.Value > N / 2 then N - U.Value else U.Value);
            L := Ar.Sqrtint (N);
            while A > L and then B > 0 loop
               T := A mod B;
               A := B;
               B := T;
            end loop;
            RK := A;
            T := (-Mulm (RK, RK, N)) mod N;
            T := (if T mod D = 0 then T / D else 0);
            if T /= 0 and then Ar.Is_Square (T) then
               return (True, RK, Ar.Sqrtint (T));
            end if;
            return (Defined => False);
         end;
      end if;
      declare
         Limit : constant Big := Ar.Sqrtint (N / D);
         U : Big := 0;
         T : Big;
      begin
         if Limit > BI.To_Big_Integer (Cornacchia_Limit) then
            raise Constraint_Error with "cornacchia: range out of reach";
         end if;
         while U <= Limit loop
            T := N - D * U * U;
            if Ar.Is_Square (T) then
               return (True, Ar.Sqrtint (T), U);
            end if;
            U := U + 1;
         end loop;
         return (Defined => False);
      end;
   end Cornacchia;
   --  Unit-group functions: znlog, znorder, znprimroot, is_primitive_root,
   --  Carmichael tests and pisano_period, after PP.pm (znlog, znorder,
   --  _znorder_prime_power, znprimroot, is_primitive_root, is_carmichael,
   --  is_quasi_carmichael, pisano_period) and reference/mpu/znlog.c.
   --  Largest baby-step table and giant-step count of a discrete logarithm.
   Baby_Limit : constant := 2_000_000;
   Giant_Limit : constant := 20_000_000;
   --  Baby steps of the search: group element to exponent.
   package Baby_Maps is new Ada.Containers.Ordered_Maps
     (Key_Type => Big, Element_Type => Natural, "<" => BI."<");
   --  Largest exponent that znlog tries before it factors anything.
   Trial_Limit : constant := 200;
   --  Cofactor length above which is_carmichael stops factoring.
   Carmichael_Digits : constant := 50;
   --  Valuation of two in a positive N.
   function Two_Valuation (N : Big) return Natural;
   function Two_Valuation (N : Big) return Natural is
      M : Big := N;
      E : Natural := 0;
   begin
      while M mod 2 = 0 loop
         M := M / 2;
         E := E + 1;
      end loop;
      return E;
   end Two_Valuation;
   --  PP.pm: _znorder_prime_power. Order of the unit A modulo P ** E for a
   --  prime P, with PE = P ** E.
   function Order_Prime_Power (A, P : Big; E : Positive) return Big;
   function Order_Prime_Power (A, P : Big; E : Positive) return Big is
      PE : constant Big := P ** E;
      AM : constant Big := A mod PE;
      Ord : Big;
      S : Natural;
      PPow : Big;
      Q : Big;
      Level : Positive := 1;
   begin
      if AM <= 1 then
         return 1;
      elsif P = 2 then
         if E = 1 then
            return 1;
         elsif E = 2 then
            return (if AM mod 4 = 1 then 1 else 2);
         elsif AM mod 4 = 1 then
            S := Two_Valuation (AM - 1);
            return 2 ** (if E > S then E - S else 0);
         end if;
         S := Two_Valuation (AM + 1);
         return 2 ** (if E > S then E - S else 1);
      end if;
      Ord := P - 1;
      for F of Fa.Factor_Exp (P - 1) loop
         Q := F.Prime;
         while Ord mod Q = 0 and then Powm (AM, Ord / Q, P) = 1 loop
            Ord := Ord / Q;
         end loop;
      end loop;
      if E > 1 then
         PPow := P * P;
         while Level < E and then Powm (A, Ord, PPow) = 1 loop
            Level := Level + 1;
            PPow := PPow * P;
         end loop;
         if E > Level then
            Ord := Ord * P ** (E - Level);
         end if;
      end if;
      return Ord;
   end Order_Prime_Power;
   function Znorder (A, N : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs N;
      X : Big;
      Order : Big := 1;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md = 1 then
         return (True, 1);
      end if;
      X := A mod Md;
      if X = 0 then
         return Undefined;
      elsif X = 1 then
         return (True, 1);
      elsif Ar.Gcd (X, Md) /= 1 then
         return Undefined;
      end if;
      for F of Factors_Of (Md) loop
         Order := Ar.Lcm (Order,
                          Order_Prime_Power (X, F.Prime, F.Exponent));
      end loop;
      return (True, Order);
   end Znorder;
   --  znlog.c: baby-step giant-step. The X in 0 .. Order - 1 with
   --  G ** X = A modulo M for a G of prime order Order; undefined when A
   --  is not a power of G. A search beyond the table and giant-step limits
   --  raises Constraint_Error.
   function Baby_Giant (A, G, M, Order : Big) return Optional_Big;
   function Baby_Giant (A, G, M, Order : Big) return Optional_Big is
      Root : constant Big := Ar.Sqrtint (Order) + 1;
      Width : constant Natural :=
        (if Root > BI.To_Big_Integer (Baby_Limit) then Baby_Limit
         else Natural (BI.To_Integer (Root)));
      Giants : constant Big := (Order - 1) / BI.To_Big_Integer (Width);
      Table : Baby_Maps.Map;
      V : Big := 1;
      Step, W : Big;
      Where : Baby_Maps.Cursor;
   begin
      if Giants > BI.To_Big_Integer (Giant_Limit) then
         raise Constraint_Error with "znlog: subgroup out of reach";
      end if;
      for J in 0 .. Width - 1 loop
         if not Table.Contains (V) then
            Table.Insert (V, J);
         end if;
         V := Mulm (V, G, M);
      end loop;
      Step := Invm (V, M);
      W := A mod M;
      for I in 0 .. Natural (BI.To_Integer (Giants)) loop
         Where := Table.Find (W);
         if Baby_Maps.Has_Element (Where) then
            declare
               X : constant Big := BI.To_Big_Integer (I)
                 * BI.To_Big_Integer (Width)
                 + BI.To_Big_Integer (Baby_Maps.Element (Where));
            begin
               if X < Order then
                  return (True, X);
               end if;
            end;
         end if;
         W := Mulm (W, Step, M);
      end loop;
      return Undefined;
   end Baby_Giant;
   --  znlog.c: znlog_ph. The X with G ** X = A modulo M for a unit G of
   --  the given Order, by Pohlig-Hellman over the prime powers of Order and
   --  the Chinese remainder; undefined when A is not a power of G.
   function Pohlig_Hellman (A, G, M, Order : Big) return Optional_Big;
   function Pohlig_Hellman (A, G, M, Order : Big) return Optional_Big is
      Inverse_G : constant Big := Invm (G, M);
      R : Big := 0;
      Product : Big := 1;
   begin
      for F of Fa.Factor_Exp (Order) loop
         declare
            Q : constant Big := F.Prime;
            Base : constant Big := Powm (G, Order / Q, M);
            QE : Big := 1;
            X : Big := 0;
            Digit_Power, H, T : Big;
            Digit : Optional_Big;
            Count : Natural := F.Exponent;
         begin
            while Count > 0 loop
               Count := Count - 1;
               Digit_Power := QE;
               QE := QE * Q;
               H := Powm (Mulm (A, Powm (Inverse_G, X, M), M),
                          Order / QE, M);
               Digit := Baby_Giant (H, Base, M, Q);
               if not Digit.Defined then
                  return Undefined;
               end if;
               X := X + Digit.Value * Digit_Power;
            end loop;
            T := Mulm ((X - R) mod QE, Invm (Product mod QE, QE), QE);
            R := R + Product * T;
            Product := Product * QE;
         end;
      end loop;
      if Powm (G, R, M) /= A then
         return Undefined;
      end if;
      return (True, R);
   end Pohlig_Hellman;
   function Znlog (A, G, N : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs N;
      Target, Base, Modulus, D, Accumulator, V : Big;
      Offset : Natural := 0;
      Order : Optional_Big;
      R : Optional_Big;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md = 1 then
         return (True, 0);
      end if;
      Target := A mod Md;
      Base := G mod Md;
      --  Short exponents also avoid expensive order computations.
      V := 1;
      for I in 0 .. Trial_Limit loop
         if V = Target then
            return (True, BI.To_Big_Integer (I));
         end if;
         exit when BI.To_Big_Integer (I) >= Md;
         V := Mulm (V, Base, Md);
      end loop;
      if Md <= Trial_Limit then
         return Undefined;
      end if;
      Modulus := Md;
      Accumulator := 1;
      D := Ar.Gcd (Base, Modulus);
      --  znlog.c: znlog_non_coprime strips common factors first.
      while D > 1 loop
         if Target = Accumulator then
            return (True, BI.To_Big_Integer (Offset));
         elsif Target mod D /= 0 then
            return Undefined;
         end if;
         Target := Target / D;
         Modulus := Modulus / D;
         Offset := Offset + 1;
         if Modulus = 1 then
            return (True, BI.To_Big_Integer (Offset));
         end if;
         Accumulator := Mulm (Accumulator, Base / D, Modulus);
         D := Ar.Gcd (Base, Modulus);
      end loop;
      Target := Mulm (Target, Invm (Accumulator, Modulus), Modulus);
      Base := Base mod Modulus;
      Order := Znorder (Base, Modulus);
      R := Pohlig_Hellman (Target, Base, Modulus, Order.Value);
      if R.Defined then
         return (True, R.Value + BI.To_Big_Integer (Offset));
      end if;
      return R;
   end Znlog;
   --  The prime power factorization of M when it has exactly one prime.
   function Prime_Power_Of (M : Big; P : out Big; K : out Positive)
      return Boolean;
   function Prime_Power_Of (M : Big; P : out Big; K : out Positive)
      return Boolean
   is
      F : constant Fa.Prime_Power_Vector := Factors_Of (M);
   begin
      P := 0;
      K := 1;
      if Natural (F.Length) /= 1 then
         return False;
      end if;
      P := F.First_Element.Prime;
      K := F.First_Element.Exponent;
      return True;
   end Prime_Power_Of;
   --  PP.pm: is_primitive_root, the part after the generic tests. X is a
   --  unit below P ** K that is not a square; Fphi factors P - 1.
   function Generates (X, P : Big; K : Positive;
                       Fphi : Fa.Prime_Power_Vector) return Boolean;
   function Generates (X, P : Big; K : Positive;
                       Fphi : Fa.Prime_Power_Vector) return Boolean is
      Phi : constant Big := P - 1;
   begin
      if K > 1 and then Powm (X, Phi, P * P) = 1 then
         return False;
      elsif Ar.Kronecker (X, P) /= -1 then
         return False;
      end if;
      for F of Fphi loop
         if Powm (X, Phi / F.Prime, P) = 1 then
            return False;
         end if;
      end loop;
      return True;
   end Generates;
   function Is_Primitive_Root (A, N : BI.Big_Integer) return Boolean is
      Md : constant Big := abs N;
      X, M, P : Big;
      K : Positive;
   begin
      if Md <= 1 then
         return Md = 1;
      end if;
      X := A mod Md;
      if Md <= 4 then
         return X = Md - 1;
      elsif X <= 1 or else Md mod 4 = 0 then
         return False;
      end if;
      M := Md;
      if M mod 2 = 0 then
         if X mod 2 = 0 then
            return False;
         end if;
         M := M / 2;
      end if;
      if Ar.Gcd (X, M) /= 1 or else Ar.Is_Square (X)
        or else not Prime_Power_Of (M, P, K)
      then
         return False;
      end if;
      return Generates (X, P, K, Fa.Factor_Exp (P - 1));
   end Is_Primitive_Root;
   function Znprimroot (N : BI.Big_Integer) return Optional_Big is
      Md : constant Big := abs N;
      Even : constant Boolean := Md mod 2 = 0;
      M : Big;
      P, A : Big;
      K : Positive;
   begin
      if Md = 0 then
         return Undefined;
      elsif Md <= 4 then
         return (True, Md - 1);
      elsif Md mod 4 = 0 then
         return Undefined;
      end if;
      M := (if Even then Md / 2 else Md);
      if not Prime_Power_Of (M, P, K) then
         return Undefined;
      elsif P = 3 and then Even then
         return (True, 5);
      end if;
      declare
         Fphi : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (P - 1);
      begin
         A := 1;
         loop
            A := A + 1;
            if Even then
               A := A + 1;
            end if;
            exit when A >= P;
            if A /= 4 and then A /= 8 and then A /= 9
              and then Generates (A, P, K, Fphi)
            then
               return (True, A);
            end if;
         end loop;
      end;
      return Undefined;
   end Znprimroot;
   function Is_Carmichael (N : BI.Big_Integer) return Boolean is
      Small : constant array (Positive range <>) of Natural :=
        [5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43];
      Squares : constant array (Positive range <>) of Natural :=
        [9, 25, 49, 121];
      Fn : Big := N;
      Pb, A, G : Big;
      Tests : Natural := 138;
   begin
      if N < 561 or else N mod 2 = 0 then
         return False;
      end if;
      for S of Squares loop
         if N mod BI.To_Big_Integer (S) = 0 then
            return False;
         end if;
      end loop;
      --  Korselt's criterion for the small divisors.
      for S of Small loop
         Pb := BI.To_Big_Integer (S);
         if Fn mod Pb = 0 then
            if (N - 1) mod (Pb - 1) /= 0 then
               return False;
            end if;
            Fn := Fn / Pb;
            if Fn mod Pb = 0 then
               return False;
            end if;
         end if;
      end loop;
      if Powm (2, N - 1, N) /= 1 then
         return False;
      end if;
      --  Too large to factor: PP.pm tests the primes 41 to 877 as bases.
      if Image (Fn)'Length > Carmichael_Digits then
         if Pr.Is_Prime (N) /= 0 then
            return False;
         end if;
         A := 37;
         while Tests > 0 loop
            Tests := Tests - 1;
            A := Pr.Next_Prime (A);
            G := Ar.Gcd (A, Fn);
            if G = 1 then
               if Powm (A, N - 1, N) /= 1 then
                  return False;
               end if;
            elsif G /= A or else (N - 1) mod (A - 1) /= 0 then
               return False;
            else
               Fn := Fn / A;
            end if;
         end loop;
         return True;
      end if;
      declare
         F : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (N);
      begin
         if Natural (F.Length) < 3 then
            return False;
         end if;
         for X of F loop
            if X.Exponent > 1 or else (N - 1) mod (X.Prime - 1) /= 0 then
               return False;
            end if;
         end loop;
      end;
      return True;
   end Is_Carmichael;
   function Is_Quasi_Carmichael (N : BI.Big_Integer) return Natural is
      F : Fa.Prime_Power_Vector;
      First, Last, K : Big;
      Bases : Natural := 0;
      --  Every prime factor P has P - B dividing N - B (and not zero).
      function Is_Base (B : Big) return Boolean;
      function Is_Base (B : Big) return Boolean is
         J : Big;
      begin
         for X of F loop
            J := X.Prime - B;
            if J = 0 or else (N - B) mod J /= 0 then
               return False;
            end if;
         end loop;
         return True;
      end Is_Base;
   begin
      if N < 35 or else N mod 4 = 0 or else N mod 9 = 0
        or else N mod 25 = 0 or else N mod 49 = 0 or else N mod 121 = 0
      then
         return 0;
      end if;
      F := Fa.Factor_Exp (N);
      if Natural (F.Length) < 2 then
         return 0;
      end if;
      for X of F loop
         if X.Exponent > 1 then
            return 0;
         end if;
      end loop;
      First := F.First_Element.Prime;
      Last := F.Last_Element.Prime;
      if Natural (F.Length) = 2 then
         for D of Fa.Divisors (N / First - 1, First - 1) loop
            if Is_Base (First - D) then
               Bases := Bases + 1;
            end if;
         end loop;
         return Bases;
      end if;
      for D of Fa.Divisors (Last * (N / Last - 1)) loop
         K := Last - D;
         if K /= 0 and then K < First and then Is_Base (K) then
            Bases := Bases + 1;
         end if;
      end loop;
      return Bases;
   end Is_Quasi_Carmichael;
   --  PP.pm: _pisano_pp. The Pisano period of the prime power P ** E.
   function Pisano_Prime_Power (P : Big; E : Positive) return Big;
   function Pisano_Prime_Power (P : Big; E : Positive) return Big is
      K : Big;
      RK : Big;
      Count : Natural;
   begin
      if P = 2 then
         return 3 * 2 ** (E - 1);
      end if;
      K := P - BI.To_Big_Integer (Ar.Kronecker (5, P));
      for F of Fa.Factor_Exp (K) loop
         Count := F.Exponent;
         while Count > 0 loop
            Count := Count - 1;
            RK := K / F.Prime;
            exit when Lucasumod (1, -1, RK, P).Value /= 0;
            K := RK;
         end loop;
      end loop;
      return K * P ** (E - 1);
   end Pisano_Prime_Power;
   function Pisano_Period (N : BI.Big_Integer) return Optional_Big is
      Table : constant array (0 .. 10) of Natural :=
        [0, 1, 3, 8, 6, 20, 24, 16, 12, 24, 60];
      K : Big := 1;
      Limit, Ret : Big;
   begin
      if N <= 10 then
         return (True, BI.To_Big_Integer (Table (BI.To_Integer (N))));
      end if;
      for F of Fa.Factor_Exp (N) loop
         K := Ar.Lcm (K, Pisano_Prime_Power (F.Prime, F.Exponent));
      end loop;
      Limit := 6 * N;
      Ret := K;
      while Ret <= Limit loop
         if Lucasumod (1, -1, Ret - 1, N).Value = 1 then
            return (True, Ret);
         end if;
         Ret := Ret + K;
      end loop;
      return Undefined;
   end Pisano_Period;
end Math_Prime_Util.Big.Modular;
