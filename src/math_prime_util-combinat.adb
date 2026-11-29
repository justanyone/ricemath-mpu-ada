with Ada.Unchecked_Deallocation;
with Interfaces;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Modular;
package body Math_Prime_Util.Combinat with SPARK_Mode => Off is
   use Math_Prime_Util.Int;
   use type Interfaces.Unsigned_8;
   use type Interfaces.Unsigned_32;

   function Factorial (N : U64) return Optional_U64 is
      R : U64 := 1;
   begin
      if N > 20 then
         return (Defined => False);
      end if;
      for I in U64 range 2 .. N loop
         R := R * I;
      end loop;
      return (True, R);
   end Factorial;

   function Subfactorial (N : U64) return Optional_U64 is
      R : Optional_U64;
   begin
      if N <= 3 then
         return (True, (if N = 0 then 1 else N - 1));
      elsif N > 20 then
         return (Defined => False);
      end if;
      R := Subfactorial (N - 1);
      return (True, (if N mod 2 = 1 then N * R.Value - 1
                     else N * R.Value + 1));
   end Subfactorial;

   function Multifactorial (N, K : U64) return Optional_U64 is
      I : U64 := N;
      R : U64 := 1;
   begin
      if K = 0 then
         raise Constraint_Error with "multifactorial step must be positive";
      end if;
      while I > 0 loop
         if R > U64'Last / I then
            return (Defined => False);
         end if;
         R := R * I;
         exit when I <= K;
         I := I - K;
      end loop;
      return (True, R);
   end Multifactorial;

   function Binomial (N, K : U64) return Optional_U64 is
      M : U64 := N;
      L : U64 := K;
      R : U64 := 1;
      G, Nr, Dr : U64;
   begin
      if K = 0 then
         return (True, 1);
      elsif K = 1 then
         return (True, N);
      elsif K >= N then
         return (True, (if K = N then 1 else 0));
      end if;
      if L > N / 2 then
         L := N - L;
      end if;
      if (N >= 73 and then L >= 25) or else (N >= 92 and then L >= 19)
        or else (N >= 131 and then L >= 15)
      then
         return (Defined => False);
      end if;
      for D in U64 range 1 .. L loop
         if R >= U64'Last / M then
            G := Gcd (M, D);
            Nr := M / G;
            Dr := D / G;
            G := Gcd (R, Dr);
            R := R / G;
            Dr := Dr / G;
            if R > U64'Last / Nr then
               return (Defined => False);
            end if;
            R := R * Nr / Dr;
         else
            R := R * M / D;
         end if;
         M := M - 1;
      end loop;
      return (True, R);
   end Binomial;

   function Catalan_Number (N : U64) return Optional_U64 is
      R : U128 := 1;
      M : U128 := 2 * U128 (N);
   begin
      --  The central binomial method from util.c uses a wide intermediate
      --  so Catalan numbers 34 through 36 can still fit the native result.
      if N > 36 then
         return (Defined => False);
      end if;
      for D in U128 range 1 .. U128 (N) loop
         R := R * M / D;
         M := M - 1;
      end loop;
      return (True, U64 (R / (U128 (N) + 1)));
   end Catalan_Number;

   function Bell_Number (N : U64) return Optional_U64 is
      --  Wide scratch entries retain the final row's unused large values.
      type Bell_Row is array (Natural range 0 .. 26) of U128;
      Row, Next : Bell_Row := [others => 0];
   begin
      if N <= 1 then
         return (True, 1);
      elsif N >= 26 then
         return (Defined => False);
      end if;
      Row (0) := 1;
      for I in 1 .. Natural (N) loop
         Next (0) := Row (I - 1);
         for J in 0 .. I - 1 loop
            Next (J + 1) := Next (J) + Row (J);
         end loop;
         Row := Next;
      end loop;
      return (True, U64 (Row (0)));
   end Bell_Number;

   Primorials : constant array (Natural range 0 .. 15) of U64 :=
     [1, 2, 6, 30, 210, 2310, 30030, 510510, 9699690, 223092870,
      6469693230, 200560490130, 7420738134810, 304250263527210,
      13082761331670030, 614889782588491410];
   Prime_Map : constant array (Natural range 0 .. 52) of Natural :=
     [0, 0, 1, 2, 2, 3, 3, 4, 4, 4, 4, 5, 5, 6, 6, 6, 6, 7, 7, 8,
      8, 8, 8, 9, 9, 9, 9, 9, 9, 10, 10, 11, 11, 11, 11, 11, 11,
      12, 12, 12, 12, 13, 13, 14, 14, 14, 14, 15, 15, 15, 15, 15, 15];

   function Pn_Primorial (N : U64) return Optional_U64 is
   begin
      if N > 15 then
         return (Defined => False);
      end if;
      return (True, Primorials (Natural (N)));
   end Pn_Primorial;

   function Primorial (N : U64) return Optional_U64 is
   begin
      if N > 52 then
         return (Defined => False);
      end if;
      return (True, Primorials (Prime_Map (Natural (N))));
   end Primorial;
   function Harmfrac (N : U64) return Optional_Fraction is
      function Gcd_Wide (A, B : U128) return U128;
      function Split (A, B : U64) return Optional_Fraction;

      function Gcd_Wide (A, B : U128) return U128 is
         X : U128 := A;
         Y : U128 := B;
         T : U128;
      begin
         while Y /= 0 loop
            T := X mod Y;
            X := Y;
            Y := T;
         end loop;
         return X;
      end Gcd_Wide;

      function Split (A, B : U64) return Optional_Fraction is
         L, R : Optional_Fraction;
         G, H, P, Q, Num, Den : U128;
      begin
         if B - A = 1 then
            return (True, 1, U128 (A));
         end if;
         L := Split (A, (A + B) / 2);
         R := Split ((A + B) / 2, B);
         if not L.Defined or else not R.Defined then
            return (Defined => False);
         end if;
         --  Cancel the shared denominator before the split's products.
         G := Gcd_Wide (L.Den, R.Den);
         P := L.Den / G;
         Q := R.Den / G;
         if U128 (L.Num) > U128'Last / Q
           or else U128 (R.Num) > U128'Last / P
         then
            return (Defined => False);
         end if;
         Num := U128 (L.Num) * Q;
         Den := U128 (R.Num) * P;
         if Num > U128'Last - Den then
            return (Defined => False);
         end if;
         Num := Num + Den;
         H := Gcd_Wide (Num, G);
         Num := Num / H;
         Q := R.Den / H;
         if P > U128'Last / Q or else Num > U128 (I128'Last) then
            return (Defined => False);
         end if;
         Den := P * Q;
         return (True, I128 (Num), Den);
      end Split;
   begin
      if N = 0 then
         return (True, 0, 1);
      elsif N > 88 then
         return (Defined => False);
      end if;
      return Split (1, N + 1);
   end Harmfrac;

   function Falling_Factorial (N : I128; M : U64) return Optional_I128 is
      R : U64 := 1;
      A : U64;
   begin
      if M = 0 then
         return (True, 1);
      elsif N < 0 then
         declare
            V : constant Optional_I128 := Rising_Factorial (-N, M);
         begin
            if not V.Defined then
               return V;
            end if;
            return (True, (if M mod 2 = 0 then V.Value else -V.Value));
         end;
      elsif M > U64 (N) then
         return (True, 0);
      end if;
      A := U64 (N);
      for I in U64 range 1 .. M loop
         if R > U64'Last / A then
            return (Defined => False);
         end if;
         R := R * A;
         A := A - 1;
      end loop;
      return (True, I128 (R));
   end Falling_Factorial;

   function Rising_Factorial (N : I128; M : U64) return Optional_I128 is
      V : Optional_I128;
   begin
      if M = 0 then
         return (True, 1);
      elsif N < 0 then
         V := Falling_Factorial (-N, M);
         if not V.Defined then
            return V;
         end if;
         return (True, (if M mod 2 = 0 then V.Value else -V.Value));
      elsif N = 0 then
         return (True, 0);
      elsif M - 1 > U64'Last - U64 (N) then
         return (Defined => False);
      end if;
      return Falling_Factorial (N + I128 (M) - 1, M);
   end Rising_Factorial;

   function Consecutive_Integer_Lcm (N : U64) return Optional_U64 is
      R : U64 := 1;
      P, Power : U64;
      Prime : Boolean;
   begin
      if N > 46 then
         return (Defined => False);
      end if;
      for I in U64 range 2 .. N loop
         Prime := True;
         P := 2;
         while P <= I / P loop
            if I mod P = 0 then
               Prime := False;
               exit;
            end if;
            P := P + 1;
         end loop;
         if Prime then
            Power := I;
            while Power <= N / I loop
               Power := Power * I;
            end loop;
            R := R * Power;
         end if;
      end loop;
      return (True, R);
   end Consecutive_Integer_Lcm;

   --  util.c: stirling2 inclusion-exclusion formula. The caller bounds
   --  N to 18, so all signed wide intermediates fit.
   function Stirling_Second (N, M : U64) return U64;

   function Stirling_Second (N, M : U64) return U64 is
      Sum : I128 := 0;
      Term : I128;
   begin
      if N = M then
         return 1;
      elsif M = 0 or else M > N then
         return 0;
      end if;
      for J in U64 range 1 .. M loop
         Term := I128 (Binomial (M, J).Value);
         for K in U64 range 1 .. N loop
            Term := Term * I128 (J);
         end loop;
         Sum := Sum + (if (M - J) mod 2 = 0 then Term else -Term);
      end loop;
      return U64 (Sum / I128 (Factorial (M).Value));
   end Stirling_Second;

   function Fubini (N : U64) return Optional_U64 is
      Sum : U128 := 1;
   begin
      if N > 18 then
         return (Defined => False);
      end if;
      for K in U64 range 2 .. N loop
         Sum := Sum + U128 (Factorial (K).Value)
           * U128 (Stirling_Second (N, K));
      end loop;
      if Sum > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (Sum));
   end Fubini;

   function Powersum (N, K : U64) return Optional_U64 is
      Sum : U64 := 0;
      Term : U64;
      Wide : U128;
   begin
      if N <= 1 or else K = 0 then
         return (True, N);
      elsif K >= 64 then
         return (Defined => False);
      elsif K = 1 then
         Wide := U128 (N) * (U128 (N) + 1) / 2;
      elsif K = 2 then
         --  util.c triangular-number formula; first bound N so the
         --  wide intermediate cannot wrap.
         if N > 4_000_000 then
            return (Defined => False);
         end if;
         Wide := U128 (N) * (U128 (N) + 1) * (2 * U128 (N) + 1) / 6;
      elsif K = 3 then
         if N > 100_000 then
            return (Defined => False);
         end if;
         Wide := U128 (N) * (U128 (N) + 1) / 2;
         Wide := Wide * Wide;
      else
         --  util.c direct summation path with checked powers and sum.
         for I in U64 range 1 .. N loop
            Term := 1;
            for J in U64 range 1 .. K loop
               if Term > U64'Last / I then
                  return (Defined => False);
               end if;
               Term := Term * I;
            end loop;
            if Sum > U64'Last - Term then
               return (Defined => False);
            end if;
            Sum := Sum + Term;
         end loop;
         return (True, Sum);
      end if;
      if Wide > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (Wide));
   end Powersum;

   --  R ** Exp by repeated squaring (util.c sum_of_digits uses ipowsafe):
   --  at most about 2 * log2 (Exp) products. Any value above U64'Last
   --  gives U64'Last + 1. 0 ** 0 = 1.
   function Digit_Power (R, Exp : U64) return U128;

   function Digit_Power (R, Exp : U64) return U128 is
      Past : constant U128 := U128 (U64'Last) + 1;
      Result : U128 := 1;
      Square : U128 := U128 (R);
      E : U64 := Exp;
   begin
      if Exp = 0 then
         return 1;
      elsif R <= 1 then
         return U128 (R);
      end if;
      loop
         if E mod 2 = 1 then
            Result := Result * Square;
            if Result > U128 (U64'Last) then
               return Past;
            end if;
         end if;
         E := E / 2;
         exit when E = 0;
         --  Square <= U64'Last here, so the product fits U128.
         Square := Square * Square;
         if Square > U128 (U64'Last) then
            return Past;
         end if;
      end loop;
      return Result;
   end Digit_Power;

   function Is_Happy
     (N : U64; Base : U64 := 10; Exp : U64 := 2) return U64 is
      Cur : U64 := N;
      Check : U64 := 0;
      H : U64 := 1;
   begin
      while Cur > 1 and then Cur /= Check loop
         if (H and (H - 1)) = 0 then
            Check := Cur;
         end if;
         declare
            T : U64 := Cur;
            Sum : U128 := 0;
         begin
            while T /= 0 loop
               declare
                  Term : constant U128 := Digit_Power (T mod Base, Exp);
               begin
                  Sum := Sum + Term;
                  if Sum >= U128 (U64'Last) then
                     return 0;
                  end if;
               end;
               T := T / Base;
            end loop;
            Cur := U64 (Sum);
         end;
         H := H + 1;
      end loop;
      return (if Cur = 1 then H else 0);
   end Is_Happy;

   --  Exact root search for Is_Polygonal when an intermediate of the
   --  square-root test passes U64 (util.c polygonal_root sets its
   --  overflow flag there and XS.xs is_polygonal goes to PP.pm, which
   --  computes with big integers). P(R) = R + (K - 2) * R * (R - 1) / 2
   --  is strictly increasing in R; P(R) >= R * (R + 1) / 2 for K >= 3,
   --  so every K-gonal N in U64 has R < 2**33. Binary search in U128;
   --  no product overflows: the triangle factor is compared with N
   --  first, then (K - 2) * Tri < 2**128.
   function Polygonal_Search
     (N, K : U64; Root : out U64) return Boolean
     with Pre => K >= 3 and then N >= 2;

   function Polygonal_Search
     (N, K : U64; Root : out U64) return Boolean
   is
      Lo : U64 := 1;
      Hi : U64 := 2 ** 33;
      Mid : U64;
      Tri, Value : U128;
   begin
      Root := 0;
      --  Invariant: P(Lo) < N < P(Hi) (P(1) = 1, P(2**33) > U64'Last).
      while Hi - Lo > 1 loop
         Mid := Lo + (Hi - Lo) / 2;
         Tri := U128 (Mid) * U128 (Mid - 1) / 2;
         if Tri > U128 (N) then
            Value := U128 (N) + 1;
         else
            Value := U128 (K - 2) * Tri + U128 (Mid);
         end if;
         if Value = U128 (N) then
            Root := Mid;
            return True;
         elsif Value < U128 (N) then
            Lo := Mid;
         else
            Hi := Mid;
         end if;
      end loop;
      return False;
   end Polygonal_Search;

   function Is_Polygonal (N, K : U64; Root : out U64) return Boolean is
      D, R, S : U64;
   begin
      Root := 0;
      if N <= 1 then
         Root := N;
         return True;
      end if;
      if K = 4 then
         if not Is_Square (N) then
            return False;
         end if;
         Root := Sqrtint (N);
         return True;
      end if;
      if K = 3 then
         if N >= U64'Last / 8 then
            return Polygonal_Search (N, K, Root);
         end if;
         D := N * 8;
         R := 1;
      else
         if K > U64'Last / K or else N > U64'Last / (8 * K - 16) then
            return Polygonal_Search (N, K, Root);
         end if;
         D := (8 * K - 16) * N;
         R := (K - 4) * (K - 4);
      end if;
      if D + R <= D or else D > U64'Last - R then
         return Polygonal_Search (N, K, Root);
      end if;
      D := D + R;
      if not Is_Square (D) then
         return False;
      end if;
      S := Sqrtint (D) + (K - 4);
      if S mod (2 * K - 4) /= 0 then
         return False;
      end if;
      Root := S / (2 * K - 4);
      return True;
   end Is_Polygonal;

   function Is_Polygonal (N, K : U64) return Boolean is
      Root : U64;
   begin
      return Is_Polygonal (N, K, Root);
   end Is_Polygonal;

   function Is_Pillai (N : U64) return U64 is
      Fac : U64;
      V : U64 := 8;
   begin
      if N < 23 or else N mod 7 = 0 or else N mod 2 = 0
        or else N mod 3 = 0 or else N mod 5 = 0
      then
         return 0;
      end if;
      Fac := 5040 mod N;
      while V < N - 1 and then Fac /= 0 loop
         Fac := U64 ((U128 (Fac) * U128 (V)) mod U128 (N));
         if Fac = N - 1 and then N mod V /= 1 then
            return V;
         end if;
         V := V + 1;
      end loop;
      return 0;
   end Is_Pillai;

   --  C(M, J) exact in U128 when it fits U64; U64'Last + 1 stands for
   --  every larger value. Each step R := R * (M - I) / (I + 1) is exact,
   --  and with J <= M / 2 the partial values grow, so the first partial
   --  value past U64 proves the result is past U64.
   function Wide_Binomial (M, J : U128) return U128;

   function Wide_Binomial (M, J : U128) return U128 is
      Past : constant U128 := U128 (U64'Last) + 1;
      L : constant U128 := (if J > M then 0 else U128'Min (J, M - J));
      R : U128 := 1;
   begin
      if J > M then
         return 0;
      elsif L = 0 then
         return 1;
      elsif M > U128 (U64'Last) then
         return Past;
      end if;
      for I in 0 .. L - 1 loop
         R := R * (M - I) / (I + 1);
         if R > U128 (U64'Last) then
            return Past;
         end if;
      end loop;
      return R;
   end Wide_Binomial;

   --  Stirling (N, N - D, Kind) for N above the recurrence row (130),
   --  by the closed forms on the diagonal D = N - K (Graham, Knuth and
   --  Patashnik, Concrete Mathematics, eq. 6.43 and 6.44, with the
   --  second-order Eulerian numbers E(D, J)):
   --    S(N, N - D) = sum (J = 0 .. D - 1) E(D, J) * C(N + D - 1 - J, 2D)
   --    |s(N, N - D)| = sum (J = 0 .. D - 1) E(D, J) * C(N + J, 2D)
   --    L(N, N - D) = C(N - 1, D) * N * (N - 1) * ... * (N - D + 1).
   --  Every term is nonnegative, so a term past U64 proves the result is
   --  past U64. For D >= 64 and K >= 2 each kind is at least 2**D (each
   --  row step multiplies by at least 2), and for K = 1 the values are
   --  (N - 1)! and N! (the Kind 2 single block is handled by the caller),
   --  so the result is undefined. This replaces util.c stirling1/2/3,
   --  whose closed sums return 0 (XS then goes to PP.pm) when an
   --  intermediate passes U64.
   function Stirling_Diagonal (N, D : U64; Kind : Stirling_Kind)
     return Optional_I128
     with Pre => N > 130 and then D >= 1 and then D < N;

   function Stirling_Diagonal (N, D : U64; Kind : Stirling_Kind)
     return Optional_I128
   is
      Lim : constant U128 := U128 (U64'Last);
      Past : constant U128 := Lim + 1;
      type Eulerian_Row is array (0 .. 63) of U128;
      Eul, Next : Eulerian_Row := [others => 0];
      Sum : U128 := 0;
      Term, Binom : U128;
      Dd : Natural;
   begin
      if D >= 64 then
         return (Defined => False);
      end if;
      Dd := Natural (D);
      if Kind = 3 then
         Sum := Wide_Binomial (U128 (N - 1), U128 (D));
         for I in 0 .. D - 1 loop
            exit when Sum > Lim;
            --  Sum <= U64'Last and N - I < 2**64: the product fits.
            Sum := U128'Min (Sum * U128 (N - I), Past);
         end loop;
      else
         --  E(0, 0) = 1; E(R, J) = (J + 1) E(R - 1, J)
         --  + (2R - 1 - J) E(R - 1, J - 1), saturated at Past.
         Eul (0) := 1;
         for Rw in 1 .. Dd loop
            Next := [others => 0];
            for J in 0 .. Rw - 1 loop
               Term := U128 (J + 1) * Eul (J);
               if J >= 1 then
                  Term := Term + U128 (2 * Rw - 1 - J) * Eul (J - 1);
               end if;
               Next (J) := U128'Min (Term, Past);
            end loop;
            Eul := Next;
         end loop;
         for J in 0 .. Dd - 1 loop
            Binom := Wide_Binomial
              ((if Kind = 2 then U128 (N) + U128 (D) - 1 - U128 (J)
                else U128 (N) + U128 (J)),
               2 * U128 (D));
            if Binom /= 0 then
               if Binom > Lim or else Eul (J) > Lim
                 or else Eul (J) > Lim / Binom
               then
                  return (Defined => False);
               end if;
               Sum := Sum + Eul (J) * Binom;
               if Sum > Lim then
                  return (Defined => False);
               end if;
            end if;
         end loop;
      end if;
      if Sum > Lim then
         return (Defined => False);
      elsif Kind = 1 and then D mod 2 = 1 then
         return (True, -I128 (Sum));
      end if;
      return (True, I128 (Sum));
   end Stirling_Diagonal;

   function Stirling (N, K : U64; Kind : Stirling_Kind := 1)
     return Optional_I128 is
      Cap : constant U128 := 2 ** 100;
      type Row is array (0 .. 130) of U128;
      Cur, Prev : Row := [others => 0];
      Mag : U128;
   begin
      if N = K then
         return (True, 1);
      elsif N = 0 or else K = 0 or else K > N then
         return (True, 0);
      elsif Kind = 2 and then K = 1 then
         --  util.c: stirling2 returns one for a single block, regardless
         --  of N. Handle this before the recurrence's resource bound.
         return (True, 1);
      elsif N > 130 then
         return Stirling_Diagonal (N, N - K, Kind);
      end if;
      Prev (0) := 1;
      for I in 1 .. Natural (N) loop
         Cur := [others => 0];
         for J in 1 .. I loop
            declare
               Mul : constant U128 :=
                 (case Kind is
                    when 1 => U128 (I - 1),
                    when 2 => U128 (J),
                    when 3 => U128 (I - 1 + J));
               Val : U128;
            begin
               if Prev (J) /= 0 and then Mul > Cap / Prev (J) then
                  Val := Cap;
               else
                  Val := Prev (J) * Mul;
               end if;
               Val := Val + Prev (J - 1);
               Cur (J) := U128'Min (Val, Cap);
            end;
         end loop;
         Prev := Cur;
      end loop;
      Mag := Prev (Natural (K));
      if Mag > U128 (U64'Last) then
         return (Defined => False);
      end if;
      if Kind = 1 and then (N - K) mod 2 = 1 then
         return (True, -I128 (Mag));
      end if;
      return (True, I128 (Mag));
   end Stirling;

   function Partitions (N : U64) return Optional_U64 is
      type Table is array (0 .. 1000) of U128;
      P : Table := [others => 0];
   begin
      if N > 1000 then
         return (Defined => False);
      end if;
      P (0) := 1;
      for I in 1 .. Natural (N) loop
         declare
            Plus, Minus : U128 := 0;
            K : Natural := 1;
         begin
            loop
               declare
                  G1 : constant Integer := K * (3 * K - 1) / 2;
                  G2 : constant Integer := K * (3 * K + 1) / 2;
               begin
                  exit when G1 > I;
                  if K mod 2 = 1 then
                     Plus := Plus + P (I - G1);
                     if G2 <= I then
                        Plus := Plus + P (I - G2);
                     end if;
                  else
                     Minus := Minus + P (I - G1);
                     if G2 <= I then
                        Minus := Minus + P (I - G2);
                     end if;
                  end if;
               end;
               K := K + 1;
            end loop;
            P (I) := Plus - Minus;
         end;
      end loop;
      if P (Natural (N)) > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (P (Natural (N))));
   end Partitions;

   function Partitionsq (N : U64) return Optional_U64 is
      type Table is array (0 .. 1500) of U128;
      Q : Table := [others => 0];
   begin
      if N > 1500 then
         return (Defined => False);
      end if;
      Q (0) := 1;
      for Part in 1 .. Natural (N) loop
         for I in reverse Part .. Natural (N) loop
            Q (I) := Q (I) + Q (I - Part);
         end loop;
      end loop;
      if Q (Natural (N)) > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (Q (Natural (N))));
   end Partitionsq;

   procedure Numtoperm
     (N, K : U64; Perm : out Perm_Array; Defined : out Boolean)
   is
      Pool : Perm_Array (0 .. Natural (N)) := (others => 0);
      Fact : U64 := 1;
      Rest : U64 := K;
      Count : constant Natural := Natural (N);
      Idx : U64;
   begin
      Perm := (others => 0);
      for I in 2 .. N loop
         Fact := Fact * I;
      end loop;
      Defined := K < Fact;
      if not Defined then
         return;
      end if;
      for I in 0 .. Count - 1 loop
         Pool (I) := U64 (I);
      end loop;
      for I in 0 .. Count - 1 loop
         Fact := (if Count - I > 1 then Fact / U64 (Count - I) else 1);
         Idx := Rest / Fact;
         Rest := Rest mod Fact;
         Perm (Perm'First + I) := Pool (Natural (Idx));
         for J in Natural (Idx) .. Count - I - 2 loop
            Pool (J) := Pool (J + 1);
         end loop;
      end loop;
   end Numtoperm;

   function Permtonum (P : Perm_Array) return Optional_U64 is
      Len : constant Natural := P'Length;
      Seen : array (0 .. 19) of Boolean := [others => False];
      Rank : U64 := 0;
      Fact : U64 := 1;
      Smaller : U64;
   begin
      if Len > 20 then
         return (Defined => False);
      end if;
      for I in P'Range loop
         if P (I) >= U64 (Len) or else Seen (Natural (P (I))) then
            return (Defined => False);
         end if;
         Seen (Natural (P (I))) := True;
      end loop;
      for I in 1 .. Len - 1 loop
         Fact := Fact * U64 (I);
      end loop;
      for I in 0 .. Len - 1 loop
         Smaller := 0;
         for J in I + 1 .. Len - 1 loop
            if P (P'First + J) < P (P'First + I) then
               Smaller := Smaller + 1;
            end if;
         end loop;
         Rank := Rank + Smaller * Fact;
         if Len - 1 - I > 0 then
            Fact := Fact / U64 (Len - 1 - I);
         end if;
      end loop;
      return (True, Rank);
   end Permtonum;

   ---------------------------------------------------------------------
   --  Shared helpers for the functions below (not in the SPARK subset).
   ---------------------------------------------------------------------

   type U64_List is array (1 .. 20) of U64;
   type Factor_Table is record
      Count : Natural := 0;
      P : U64_List := [others => 0];
      E : U64_List := [others => 0];
   end record;

   --  Distinct primes and exponents of N >= 1, from the complete
   --  factorization Math_Prime_Util.Factor.Factor (factor.c: factor).
   --  The former trial division by the primes up to 300_000 was complete
   --  only below 300_000 ** 2 and stored a rest with two large prime
   --  factors as one prime (wrong Hclassno_Wide above about 3.6e11).
   procedure Factorize (N : U64; F : out Factor_Table);

   procedure Factorize (N : U64; F : out Factor_Table)
     with SPARK_Mode => Off
   is
      L : constant Factor.Factor_List := Factor.Factor (N);
   begin
      F := (others => <>);
      if N = 0 then
         return;
      end if;
      for I in 1 .. L.Count loop
         if F.Count > 0 and then F.P (F.Count) = L.Value (I) then
            F.E (F.Count) := F.E (F.Count) + 1;
         else
            F.Count := F.Count + 1;
            F.P (F.Count) := L.Value (I);
            F.E (F.Count) := 1;
         end if;
      end loop;
   end Factorize;

   ---------------------------------------------------------------------
   --  intcomplexity.c
   ---------------------------------------------------------------------

   type Byte_Array is array (U64 range <>) of Interfaces.Unsigned_8;
   type Byte_Access is access Byte_Array;
   procedure Free_Bytes is new Ada.Unchecked_Deallocation
     (Byte_Array, Byte_Access);

   --  intcomplexity.c: _calcg (A000792).
   function Calc_G (N_In : U64) return U64;

   function Calc_G (N_In : U64) return U64
     with SPARK_Mode => Off
   is
      N : U64 := N_In;
      Res : U64 := 1;
   begin
      if N >= 122 then
         return U64'Last;
      end if;
      while N >= 5 or else N = 3 loop
         Res := Res * 3;
         N := N - 3;
      end loop;
      return Res * 2 ** Natural (N / 2);
   end Calc_G;

   protected IC_Cache with SPARK_Mode => Off is
      procedure Lookup (N : U64; Result : out U64);
      procedure Release;
      function Cached return U64;
   private
      Data : Byte_Access;
      Size : U64 := 0;
   end IC_Cache;

   protected body IC_Cache is
      --  intcomplexity.c: expand_ic.
      procedure Expand (To_In : U64)
        with SPARK_Mode => Off
      is
         To : constant U64 := To_In + 32_767;
         Old : Byte_Access := Data;
         A : Byte_Access;
         G : array (U64 range 0 .. 127) of U64;
         First : U64;
         J, IJ, T, K : U64;
      begin
         if Size >= To then
            return;
         end if;
         A := new Byte_Array (0 .. To);
         if Old /= null then
            A (0 .. Size) := Old (0 .. Size);
            Free_Bytes (Old);
         end if;
         if Size < 2 then
            A (0) := 0;
            A (1) := 1;
            First := 2;
         else
            First := Size + 1;
         end if;
         for I in First .. To loop
            A (I) := 127;
         end loop;
         for I in G'Range loop
            G (I) := Calc_G (I);
         end loop;
         --  Multiplication loop for new data.
         for I in U64 range 2 .. First - 1 loop
            exit when I > To / 2;
            J := 2;
            IJ := 2 * I;
            while J <= I and then IJ <= To loop
               if IJ >= First
                 and then Natural (A (I)) + Natural (A (J))
                          < Natural (A (IJ))
               then
                  A (IJ) := A (I) + A (J);
               end if;
               J := J + 1;
               IJ := IJ + I;
            end loop;
         end loop;
         --  Fill in the rest.
         for I in First .. To loop
            T := U64 (A (I - 1));
            K := 1;
            if T + 1 < U64 (A (I)) then
               A (I) := Interfaces.Unsigned_8 (T + 1);
            end if;
            while K < T / 2 and then G (K + 1) + G (T - K - 1) >= I loop
               K := K + 1;
            end loop;
            --  Additions.
            J := 6;
            while J <= G (K) and then J < I loop
               if Natural (A (J)) + Natural (A (I - J)) < Natural (A (I))
               then
                  A (I) := A (J) + A (I - J);
               end if;
               J := J + 1;
            end loop;
            --  Multiplications.
            if I <= To / 2 then
               J := 2;
               IJ := 2 * I;
               while J <= I and then IJ <= To loop
                  if Natural (A (I)) + Natural (A (J)) < Natural (A (IJ))
                  then
                     A (IJ) := A (I) + A (J);
                  end if;
                  J := J + 1;
                  IJ := IJ + I;
               end loop;
            end if;
         end loop;
         Data := A;
         Size := To;
      end Expand;

      procedure Lookup (N : U64; Result : out U64)
        with SPARK_Mode => Off
      is
      begin
         if Size < N then
            Expand (N);
         end if;
         Result := U64 (Data (N));
      end Lookup;
      procedure Release is
      begin
         Free_Bytes (Data);
         Size := 0;
      end Release;
      function Cached return U64 is (Size);
   end IC_Cache;
   procedure Integer_Complexity_Release is
   begin
      IC_Cache.Release;
   end Integer_Complexity_Release;
   function Integer_Complexity_Cached return U64 is (IC_Cache.Cached);

   function Integer_Complexity (N : U64) return U64
     with SPARK_Mode => Off
   is
      R : U64;
   begin
      IC_Cache.Lookup (N, R);
      return R;
   end Integer_Complexity;

   ---------------------------------------------------------------------
   --  real.c: bernfrac
   ---------------------------------------------------------------------

   Big_Limbs : constant := 16;
   type Big is array (0 .. Big_Limbs - 1) of Interfaces.Unsigned_32;

   procedure Big_Mul (X : in out Big; M : U64);

   procedure Big_Mul (X : in out Big; M : U64)
     with SPARK_Mode => Off
   is
      Carry : U128 := 0;
      Cur : U128;
   begin
      for I in X'Range loop
         Cur := U128 (X (I)) * U128 (M) + Carry;
         X (I) := Interfaces.Unsigned_32 (Cur mod 2 ** 32);
         Carry := Cur / 2 ** 32;
      end loop;
   end Big_Mul;

   procedure Big_Add (X : in out Big; Y : Big);

   procedure Big_Add (X : in out Big; Y : Big)
     with SPARK_Mode => Off
   is
      Carry : U64 := 0;
      Cur : U64;
   begin
      for I in X'Range loop
         Cur := U64 (X (I)) + U64 (Y (I)) + Carry;
         X (I) := Interfaces.Unsigned_32 (Cur mod 2 ** 32);
         Carry := Cur / 2 ** 32;
      end loop;
   end Big_Add;

   --  Divide in place; return the remainder.
   procedure Big_Div (X : in out Big; D : U64; Rem_Out : out U64);

   procedure Big_Div (X : in out Big; D : U64; Rem_Out : out U64)
     with SPARK_Mode => Off
   is
      R : U128 := 0;
      Cur : U128;
   begin
      for I in reverse X'Range loop
         Cur := R * 2 ** 32 + U128 (X (I));
         X (I) := Interfaces.Unsigned_32 (Cur / U128 (D));
         R := Cur mod U128 (D);
      end loop;
      Rem_Out := U64 (R);
   end Big_Div;

   function Is_Prime_Small (N : U64) return Boolean;

   function Is_Prime_Small (N : U64) return Boolean
     with SPARK_Mode => Off
   is
      D : U64 := 2;
   begin
      if N < 2 then
         return False;
      end if;
      while D * D <= N loop
         if N mod D = 0 then
            return False;
         end if;
         D := D + 1;
      end loop;
      return True;
   end Is_Prime_Small;

   function Bernfrac (N : U64) return Optional_Fraction
     with SPARK_Mode => Off
   is
      Half : constant Natural := Natural (N / 2);
      T : array (1 .. 31) of Big := [others => [others => 0]];
      Tmp, Num : Big;
      Den, Four_N : U64;
      Rem_Part : U64;
      Value : U128 := 0;
   begin
      if N = 0 then
         return (True, 1, 1);
      elsif N = 1 then
         return (True, 1, 2);
      elsif N mod 2 = 1 then
         return (True, 0, 1);
      elsif N > 62 then
         return (Defined => False);
      end if;
      --  Tangent numbers T (1 .. Half), Brent and Harvey, algorithm 2.
      T (1) (0) := 1;
      for K in 2 .. Half loop
         T (K) := T (K - 1);
         Big_Mul (T (K), U64 (K - 1));
      end loop;
      for K in 2 .. Half loop
         for J in K .. Half loop
            Tmp := T (J - 1);
            Big_Mul (Tmp, U64 (J - K));
            Big_Mul (T (J), U64 (J - K + 2));
            Big_Add (T (J), Tmp);
         end loop;
      end loop;
      --  von Staudt-Clausen: the denominator is the product of the
      --  primes P with (P - 1) dividing N.
      Den := 1;
      for D in U64 range 1 .. N loop
         if N mod D = 0 and then Is_Prime_Small (D + 1) then
            Den := Den * (D + 1);
         end if;
      end loop;
      --  |B_N| = N * T / (4**Half * (4**Half - 1)); the numerator is
      --  |B_N| * Den.
      Num := T (Half);
      Big_Mul (Num, N);
      Big_Mul (Num, Den);
      Four_N := 4 ** Half;
      Big_Div (Num, Four_N - 1, Rem_Part);
      Big_Div (Num, Four_N, Rem_Part);
      for I in 4 .. Big_Limbs - 1 loop
         if Num (I) /= 0 then
            return (Defined => False);
         end if;
      end loop;
      for I in reverse 0 .. 3 loop
         Value := Value * 2 ** 32 + U128 (Num (I));
      end loop;
      if Value > U128 (I128'Last) then
         return (Defined => False);
      end if;
      return (True,
              (if Half mod 2 = 1 then I128 (Value) else -I128 (Value)),
              U128 (Den));
   end Bernfrac;

   ---------------------------------------------------------------------
   --  util.c: frobenius_number
   ---------------------------------------------------------------------

   function Coprime_Set (A : Number_Array) return Boolean
     with SPARK_Mode => Off
   is
      G : U64 := 0;
   begin
      for X of A loop
         G := Gcd (G, X);
      end loop;
      return A'Length < 2 or else G = 1;
   end Coprime_Set;

   type U128_Array is array (U64 range <>) of U128;
   type U128_Access is access U128_Array;
   procedure Free_Words is new Ada.Unchecked_Deallocation
     (U128_Array, U128_Access);

   function Frobenius_Number (A : Number_Array) return Optional_I128
     with SPARK_Mode => Off
   is
      Sorted : Number_Array := A;
      Max : constant U128 := U128'Last;
      Swap : U64;
      Nlen, G_Len, R_Len : U64;
      N : U128_Access;
      Result : Optional_I128;
      Big_Max : U128 := 0;
   begin
      if A'Length = 0 then
         return (Defined => False);
      end if;
      --  Insertion sort.
      for I in Sorted'First + 1 .. Sorted'Last loop
         Swap := Sorted (I);
         declare
            J : Integer := I - 1;
         begin
            while J >= Sorted'First and then Sorted (J) > Swap loop
               Sorted (J + 1) := Sorted (J);
               J := J - 1;
            end loop;
            Sorted (J + 1) := Swap;
         end;
      end loop;
      if Sorted (Sorted'First) = 1 then
         return (True, -1);
      elsif Sorted'Length < 2 then
         return (Defined => False);
      end if;
      if Sorted'Length = 2 then
         declare
            Lo : constant U128 := U128 (Sorted (Sorted'First));
            Hi : constant U128 := U128 (Sorted (Sorted'First + 1));
            V : constant U128 := Lo * Hi - Lo - Hi;
         begin
            if V > U128 (I128'Last) then
               return (Defined => False);
            end if;
            return (True, I128 (V));
         end;
      end if;
      Nlen := Sorted (Sorted'First);
      if Nlen > 5_000_000 then
         return (Defined => False);
      end if;
      N := new U128_Array (0 .. Nlen);
      N (0) := 0;
      for J in U64 range 1 .. Nlen - 1 loop
         N (J) := Max;
      end loop;
      for I in Sorted'First + 1 .. Sorted'Last loop
         declare
            Ai : constant U64 := Sorted (I);
            Np : constant U128 := N (Ai mod Nlen);
            D : U64;
         begin
            if Np = Max or else Np > U128 (Ai) then
               D := Gcd (Nlen, Ai);
               G_Len := Nlen / D;
               for R in U64 range 0 .. D - 1 loop
                  declare
                     Nn : U128 := 0;
                     P : U64;
                     Q : U64 := R;
                  begin
                     if R > 0 then
                        Nn := Max;
                        while Q < Nlen loop
                           if N (Q) < Nn then
                              Nn := N (Q);
                           end if;
                           Q := Q + D;
                        end loop;
                     end if;
                     if Nn /= Max then
                        R_Len := 1;
                        while R_Len < G_Len loop
                           if Nn > Max - U128 (Ai) then
                              Free_Words (N);
                              return (Defined => False);
                           end if;
                           Nn := Nn + U128 (Ai);
                           P := U64 (Nn mod U128 (Nlen));
                           if N (P) >= Nn then
                              N (P) := Nn;
                           else
                              Nn := N (P);
                           end if;
                           R_Len := R_Len + 1;
                        end loop;
                     end if;
                  end;
               end loop;
            end if;
         end;
      end loop;
      for I in U64 range 0 .. Nlen - 1 loop
         if N (I) = Max then
            Free_Words (N);
            return (Defined => False);
         elsif N (I) > Big_Max then
            Big_Max := N (I);
         end if;
      end loop;
      Free_Words (N);
      Big_Max := Big_Max - U128 (Nlen);
      if Big_Max > U128 (I128'Last) then
         return (Defined => False);
      end if;
      Result := (True, I128 (Big_Max));
      return Result;
   end Frobenius_Number;

   ---------------------------------------------------------------------
   --  congruent_numbers.c
   ---------------------------------------------------------------------

   --  congruent_numbers.c: factorintp and remove_square_part. S is the
   --  square-free part of N >= 1 and F holds its primes (ascending, each
   --  with exponent 1). For a square-free N, F is the factorization of N.
   procedure Square_Free (N : U64; F : out Factor_Table; S : out U64);

   procedure Square_Free (N : U64; F : out Factor_Table; S : out U64)
     with SPARK_Mode => Off
   is
      All_F : Factor_Table;
   begin
      Factorize (N, All_F);
      F := (others => <>);
      S := 1;
      for I in 1 .. All_F.Count loop
         if All_F.E (I) mod 2 = 1 then
            S := S * All_F.P (I);
            F.Count := F.Count + 1;
            F.P (F.Count) := All_F.P (I);
            F.E (F.Count) := 1;
         end if;
      end loop;
   end Square_Free;

   --  Odd prime factors in a work array (index from zero, as in C).
   type Prime_Array is array (Natural range <>) of U64;

   --  util.c: kronecker_uu.
   function Kr (A, B : U64) return Integer;

   function Kr (A, B : U64) return Integer is
     (Modular.Kronecker (Modular.I128 (A), Modular.I128 (B)));

   --  congruent_numbers.c: _can_order_kronecker2.
   function Can_Order2 (P, Q : U64) return Boolean;

   function Can_Order2 (P, Q : U64) return Boolean is
     (Kr (P, Q) = -1 or else Kr (Q, P) = -1);

   --  congruent_numbers.c: _can_order_kronecker3.
   function Can_Order3 (P, Q, R : U64) return Boolean;

   function Can_Order3 (P, Q, R : U64) return Boolean is
     ((Kr (P, R) = -1 and then Kr (Q, R) = -1 and then Can_Order2 (P, Q))
      or else (Kr (P, Q) = -1 and then Kr (R, Q) = -1
               and then Can_Order2 (P, R))
      or else (Kr (Q, P) = -1 and then Kr (R, P) = -1
               and then Can_Order2 (Q, R)));

   --  congruent_numbers.c: _can_order_kronecker4.
   function Can_Order4 (P, Q, R, S : U64) return Boolean;

   function Can_Order4 (P, Q, R, S : U64) return Boolean is
     ((Kr (P, S) = -1 and then Kr (Q, S) = -1 and then Kr (R, S) = -1
       and then Can_Order3 (P, Q, R))
      or else (Kr (P, R) = -1 and then Kr (Q, R) = -1
               and then Kr (S, R) = -1 and then Can_Order3 (P, Q, S))
      or else (Kr (P, Q) = -1 and then Kr (R, Q) = -1
               and then Kr (S, Q) = -1 and then Can_Order3 (P, R, S))
      or else (Kr (Q, P) = -1 and then Kr (R, P) = -1
               and then Kr (S, P) = -1 and then Can_Order3 (Q, R, S)));

   --  congruent_numbers.c: _can_orderk_r. True when the first Nfac
   --  entries of Fac can be ordered so that each entry has the symbol -1
   --  over every entry before it. Fac is permuted and restored.
   function Can_Orderk_R (Fac : in out Prime_Array; Nfac : Natural)
     return Boolean;

   function Can_Orderk_R (Fac : in out Prime_Array; Nfac : Natural)
     return Boolean
   is
      Last : constant Natural := Fac'First + Nfac - 1;
      Orderk : Boolean := False;
      J : Natural;
      procedure Swap (I : Natural);
      procedure Swap (I : Natural) is
         T : constant U64 := Fac (I);
      begin
         Fac (I) := Fac (Last);
         Fac (Last) := T;
      end Swap;
   begin
      if Nfac <= 1 then
         return True;
      elsif Nfac = 2 then
         return Can_Order2 (Fac (Fac'First), Fac (Fac'First + 1));
      end if;
      for I in Fac'First .. Last loop
         exit when Orderk;
         Swap (I);
         J := Fac'First;
         while J < Last and then Kr (Fac (J), Fac (Last)) = -1 loop
            J := J + 1;
         end loop;
         if J = Last and then Can_Orderk_R (Fac, Nfac - 1) then
            Orderk := True;
         end if;
         Swap (I);
      end loop;
      return Orderk;
   end Can_Orderk_R;

   --  congruent_numbers.c: _can_orderk (MPU_MAX_DFACTORS is 15).
   function Can_Orderk (Fac : Prime_Array) return Boolean;

   function Can_Orderk (Fac : Prime_Array) return Boolean is
      Work : Prime_Array := Fac;
   begin
      if Fac'Length > 15 then
         return False;
      end if;
      return Can_Orderk_R (Work, Fac'Length);
   end Can_Orderk;

   --  congruent_numbers.c: _is_congruent_number_filter1. F holds the
   --  primes of the square-free N >= 13. Returns -1 when no filter
   --  decides, else 0 or 1.
   function Congruent_Filter1 (F : Factor_Table; N : U64) return Integer;

   function Congruent_Filter1 (F : Factor_Table; N : U64) return Integer
     with SPARK_Mode => Off
   is
      Is_Odd : constant Boolean := N mod 2 = 1;
      Is_Even : constant Boolean := not Is_Odd;
      Fac : Prime_Array (0 .. 3) := [others => 0];
      Nfac : Natural := 0;
   begin
      --  The ACK conjecture (Alter, Curtz and Kubota 1972), also from
      --  the weak BSD conjecture: n = 5, 6, 7 mod 8 is congruent.
      if N mod 8 >= 5 then
         return 1;
      end if;
      --  No filter here handles more than 4 odd factors.
      if F.Count - Boolean'Pos (Is_Even) > 4 then
         return -1;
      end if;
      --  The odd factors, in mod 8 order.
      for M in U64 range 0 .. 3 loop
         for I in 1 .. F.Count loop
            if F.P (I) mod 8 = 2 * M + 1 then
               Fac (Nfac) := F.P (I);
               Nfac := Nfac + 1;
            end if;
         end loop;
      end loop;
      declare
         P : constant U64 := Fac (0);
         Q : constant U64 := Fac (1);
         R : constant U64 := Fac (2);
         S : constant U64 := Fac (3);
         P8 : constant U64 := P mod 8;
         Q8 : constant U64 := Q mod 8;
         R8 : constant U64 := R mod 8;
         S8 : constant U64 := S mod 8;
         Kpq : constant Integer := Kr (P, Q);
         Kqp : constant Integer := Kr (Q, P);
         Kpr : constant Integer := Kr (P, R);
         Kqr : constant Integer := Kr (Q, R);
         Krp : constant Integer := Kr (R, P);
         Krq : constant Integer := Kr (R, Q);
         Kps : constant Integer := Kr (P, S);
         Kqs : constant Integer := Kr (Q, S);
         Krs : constant Integer := Kr (R, S);
         Ksq : constant Integer := Kr (S, Q);
         Ksr : constant Integer := Kr (S, R);
         Cond1 : constant Boolean :=
           Kpq = Kpr or else Kqr = Kqp or else Krp = Krq;
         Cond2 : constant Boolean :=
           (Kpq = 1 and then Kpr = 1) or else (Kqr = 1 and then Kqp = 1)
           or else (Krp = 1 and then Krq = 1);
         Cond3 : constant Boolean :=
           (Kpq = -1 and then Kpr = -1) or else (Kqr = -1 and then Kqp = -1)
           or else (Krp = -1 and then Krq = -1);
      begin
         if Is_Odd and then Nfac = 1 then
            --  n = p. Genocchi 1855.
            if P8 = 3 then
               return 0;
            end if;
            --  Evink 2021, Prop 2.1.2.
            declare
               Root : constant Optional_U64 := Modular.Sqrtmod (2, P);
            begin
               if Root.Defined and then Kr (1 + Root.Value, P) = -1 then
                  return 0;
               end if;
            end;
         elsif Is_Even and then Nfac = 1 then
            --  n = 2p.
            if P8 = 3 or else P8 = 7 then
               return 1;
            elsif P8 = 5 then
               return 0;                    --  Genocchi 1855
            elsif P mod 16 = 9 then
               return 0;                    --  Bastien 1915
            end if;
         elsif Is_Odd and then Nfac = 2 then
            --  n = pq. Genocchi 1855, Lagrange 1974.
            if (P8 = 3 and then Q8 = 3)
              or else (P8 = 1 and then Q8 = 3 and then Kpq = -1)
              or else (P8 = 5 and then Q8 = 7 and then Kpq = -1)
            then
               return 0;
            end if;
         elsif Is_Even and then Nfac = 2 then
            --  n = 2pq. Genocchi 1855, Lagrange 1974. The products are
            --  taken modulo 2**64, which keeps them modulo 16.
            if (P8 = 5 and then Q8 = 5)
              or else (P8 = 3 and then Q8 = 3)
              or else (P8 = 1 and then Q8 = 5 and then Kpq = -1)
              or else (P8 = 3 and then Q8 = 7 and then Kpq = -1)
              or else (P8 = 7 and then Q8 = 7 and then Kpq = 1
                       and then Q mod 16 = 7)
              or else (P8 = 1 and then Q8 = 1 and then Kpq = -1
                       and then (P * Q) mod 16 = 9)
            then
               return 0;
            end if;
         elsif Is_Odd and then Nfac = 3 then
            --  n = pqr. Lagrange 1974.
            if (P8 = 1 and then Q8 = 3 and then R8 = 3 and then Kpq = -Kpr)
              or else (P8 = 3 and then Q8 = 5 and then R8 = 7
                       and then Kqr = -1)
              or else (P8 = 3 and then Q8 = 7 and then R8 = 7
                       and then Kpq = -Kpr and then Kpq = Kqr)
              or else (P8 = 1 and then Q8 = 1 and then R8 = 3 and then Cond3)
              or else (P8 = 1 and then Q8 = 5 and then R8 = 7 and then Cond3)
              or else (P8 = 3 and then Q8 = 5 and then R8 = 5 and then Cond3)
              or else (P8 = 3 and then Q8 = 3 and then R8 = 3 and then Cond1)
            then
               return 0;
            end if;
            if P8 = 1 and then Q8 = 1 and then R8 = 1 and then Cond3 then
               declare
                  C : constant Modular.Cornacchia_Result :=
                    Modular.Cornacchia (8, N);
               begin
                  if C.Defined and then C.Y mod 2 = 1 then
                     return 0;
                  end if;
               end;
            end if;
         elsif Is_Even and then Nfac = 3 then
            --  n = 2pqr. Lagrange 1974 (its 1 3 7 case is wrong: 13706 is
            --  congruent), Cheng and Guo 2018 Theorem 1.3.6.
            if (P8 = 1 and then Q8 = 3 and then R8 = 3 and then Kpq = -Kpr)
              or else (P8 = 1 and then Q8 = 5 and then R8 = 5
                       and then Kpq = -Kpr)
              or else (P8 = 3 and then Q8 = 5 and then R8 = 7
                       and then Krp = Krq)
              or else (P8 = 1 and then Q8 = 1 and then R8 = 1 and then Cond3
                       and then (P * Q * R) mod 16 = 9)
              or else (P8 = 5 and then Q8 = 7 and then R8 = 7
                       and then Kqp = Kqr and then Kqp = -Krp)
              or else (P8 = 1 and then Q8 = 1 and then R8 = 5 and then Cond3)
              or else (P8 = 3 and then Q8 = 3 and then R8 = 5 and then Cond1)
              or else (P8 = 5 and then Q8 = 5 and then R8 = 5 and then Cond2)
              or else (P8 = 1 and then Q8 = 3 and then R8 = 7
                       and then Kpq = -1 and then Kpr = -1
                       and then Kqr = -1)
            then
               return 0;
            end if;
         elsif Is_Odd and then Nfac = 4 then
            --  n = pqrs. Serf 1991, Cheng and Guo 2018 Theorems 1.3.1,
            --  1.2.5 and 1.1.2, Iskra 1996, Das 2020.
            if (P8 = 5 and then Q8 = 5 and then R8 = 7 and then S8 = 7
                and then ((Kpr = 1 and then Kqr = -1 and then Kps = -1)
                          or else (Kpr = -1 and then Kps = 1
                                   and then Kqs = -1)
                          or else (Kpr = -1 and then Kps = -1
                                   and then Kqr = -Kqs)))
              or else (P8 = 3 and then Q8 = 3 and then R8 = 5 and then S8 = 7
                       and then (Kpq = -1 or else Kqp = -1)
                       and then Kpr = -1 and then Kqr = -1 and then Kps = -1
                       and then Kqs = -1 and then Krs = -1)
              or else (P8 = 1 and then Q8 = 3 and then R8 = 3 and then S8 = 3
                       and then Kpq = -1 and then Kpr = -1 and then Kps = -1
                       and then Can_Order3 (Q, R, S))
              or else (P8 = 3 and then Q8 = 3 and then R8 = 3 and then S8 = 3
                       and then Can_Order4 (P, Q, R, S))
              or else (P8 = 1 and then Q8 = 3 and then R8 = 5 and then S8 = 7
                       and then (Kqs = -1 or else Ksq = -1)
                       and then Kpr = 1 and then Krp = 1 and then Kps = 1
                       and then Krq = 1 and then Kpq = -1 and then Krs = -1)
              or else (P8 = 1 and then Q8 = 1 and then R8 = 3 and then S8 = 3
                       and then (Krs = -1 or else Ksr = -1)
                       and then Kpq = 1 and then Kqp = 1
                       and then ((Kpr = -1 and then Kqs = -1
                                  and then Kps = 1 and then Kqr = 1)
                                 or else (Kqr = -1 and then Kps = -1
                                          and then Kqs = 1
                                          and then Kpr = 1)))
            then
               return 0;
            end if;
         elsif Is_Even and then Nfac = 4 then
            --  n = 2pqrs. Serf 1991, Cheng and Guo 2018 Theorems 1.3.2,
            --  1.3.8, 1.2.3, 1.2.6, 1.1.1, 1.1.3 and 1.2.1.
            if (P8 = 1 and then Q8 = 1 and then R8 = 3 and then S8 = 3
                and then ((Kpq = 1 and then Kpr = -Kps and then Kqr = -Kqs)
                          or else (Kpq = -1 and then Kpr = Kps
                                   and then Kqr = -Kqs)
                          or else (Kpq = -1 and then Kpr = -Kps)))
              or else (P8 = 3 and then Q8 = 5 and then R8 = 5 and then S8 = 7
                       and then (Kqr = -1 or else Krq = -1)
                       and then Kpq = -1 and then Kpr = -1 and then Kps = -1
                       and then Kqs = -1 and then Krs = -1)
              or else (P8 = 1 and then Q8 = 3 and then R8 = 3 and then S8 = 5
                       and then (Kqr = -1 or else Krq = -1)
                       and then Kpq = -1 and then Kpr = -1 and then Kps = -1
                       and then Kqs = -1 and then Krs = -1)
              or else (P8 = 3 and then Q8 = 3 and then R8 = 3 and then S8 = 7
                       and then Kps = -1 and then Kqs = -1 and then Krs = -1
                       and then Can_Order3 (P, Q, R))
              or else (P8 = 1 and then Q8 = 5 and then R8 = 5 and then S8 = 5
                       and then Kpq = -1 and then Kpr = -1 and then Kps = -1
                       and then Can_Order3 (Q, R, S))
              or else (P8 = 3 and then Q8 = 3 and then R8 = 3 and then S8 = 3
                       and then Can_Order4 (P, Q, R, S))
              or else (P8 = 5 and then Q8 = 5 and then R8 = 5 and then S8 = 5
                       and then Can_Order4 (P, Q, R, S))
              or else (P8 = 3 and then Q8 = 3 and then R8 = 5 and then S8 = 5
                       and then (Kpq = -1 or else Kqp = -1)
                       and then (Krs = -1 or else Ksr = -1)
                       and then Kpr = -1 and then Kqr = -1 and then Kps = -1
                       and then Kqs = -1)
            then
               return 0;
            end if;
         end if;
      end;
      return -1;
   end Congruent_Filter1;

   --  congruent_numbers.c: _is_congruent_number_filter2 (Iskra 1996 for
   --  odd n, Cheng and Guo 2019 Theorem 1.1.1 for even n).
   function Congruent_Filter2 (F : Factor_Table) return Integer;

   function Congruent_Filter2 (F : Factor_Table) return Integer
     with SPARK_Mode => Off
   is
      Off : constant Natural := Boolean'Pos (F.P (1) = 2);
      Odd : Prime_Array (0 .. F.Count - Off - 1);
   begin
      for I in Odd'Range loop
         Odd (I) := F.P (I + Off + 1);
      end loop;
      if (for all X of Odd => X mod 8 = 3) and then Can_Orderk (Odd) then
         return 0;
      end if;
      return -1;
   end Congruent_Filter2;

   --  congruent_numbers.c: _is_congruent_number_filter3 (Reinholz,
   --  Spearman and Yang 2013; Cheng and Guo 2018 and 2019; Das and
   --  Saikia 2020), on the ascending factor order as in C.
   function Congruent_Filter3 (F : Factor_Table; N : U64) return Integer;

   function Congruent_Filter3 (F : Factor_Table; N : U64) return Integer
     with SPARK_Mode => Off
   is
      Is_Odd : constant Boolean := N mod 2 = 1;
      Nfactors : constant Natural := F.Count;
      Fac : Prime_Array (0 .. Nfactors - 1);
      Off : constant Natural := (if Is_Odd then 0 else 1);
      Nodd : constant Natural := Nfactors - Off;
      All_Mod3 : Boolean := True;
      function Odd (I : Natural) return U64;
      function Odd (I : Natural) return U64 is (Fac (I + Off));
   begin
      for I in Fac'Range loop
         Fac (I) := F.P (I + 1);
      end loop;
      for I in 0 .. Nodd - 1 loop
         if Odd (I) mod 8 /= 3 then
            All_Mod3 := False;
         end if;
      end loop;
      --  Reinholz, Spearman and Yang 2013.
      if All_Mod3 and then Is_Odd then
         declare
            M : Natural := 2;
            Reinholz : Boolean;
         begin
            while M <= Nfactors loop
               Reinholz := True;
               for I in 1 .. Nfactors - 1 loop
                  for J in 0 .. I - 1 loop
                     if J = 0 and then I = M - 1 then
                        Reinholz := Reinholz
                          and then Kr (Fac (J), Fac (I)) = 1;
                     else
                        Reinholz := Reinholz
                          and then Kr (Fac (J), Fac (I)) = -1;
                     end if;
                  end loop;
               end loop;
               if Reinholz then
                  return 0;
               end if;
               M := M + 2;
            end loop;
         end;
      end if;
      --  Cheng and Guo 2019, "Some new families of non-congruent numbers".
      if All_Mod3 then
         for K in 2 .. Nodd loop
            for L in 1 .. K - 1 loop
               if (K - L) mod 2 = 1 then
                  declare
                     Cheng : Boolean := True;
                  begin
                     for I in 2 .. Nodd loop
                        for J in 1 .. I - 1 loop
                           if I = K and then J = L then
                              Cheng := Cheng
                                and then Kr (Odd (J - 1), Odd (I - 1)) = -1;
                           else
                              Cheng := Cheng
                                and then Kr (Odd (J - 1), Odd (I - 1)) = 1;
                           end if;
                        end loop;
                     end loop;
                     if Cheng then
                        return 0;
                     end if;
                  end;
               end if;
            end loop;
         end loop;
      end if;
      --  Cheng and Guo 2018, "The non-congruent numbers via Monsky's
      --  formula", Theorems 1.1 to 1.4.
      declare
         type Class_Lists is array (U64 range 0 .. 7) of Prime_Array (0 .. 19);
         Lists : Class_Lists := [others => [others => 0]];
         G : array (U64 range 0 .. 7) of Natural := [others => 0];
         Eps : constant Natural := (if Is_Odd then 1 else 2);
         Quad : Boolean := True;
         --  Every pair within class A (A = B) or across classes A and B
         --  has the symbol -1 (the symbol of the class A entry over the
         --  class B entry).
         function Pairs (A, B : U64) return Boolean;
         function Pairs (A, B : U64) return Boolean is
            Ok : Boolean := True;
         begin
            if A = B then
               for I in 2 .. G (A) loop
                  for J in 1 .. I - 1 loop
                     Ok := Ok and then
                       Kr (Lists (A) (J - 1), Lists (A) (I - 1)) = -1;
                  end loop;
               end loop;
            else
               for I in 1 .. G (B) loop
                  for J in 1 .. G (A) loop
                     Ok := Ok and then
                       Kr (Lists (A) (J - 1), Lists (B) (I - 1)) = -1;
                  end loop;
               end loop;
            end if;
            return Ok;
         end Pairs;
         function Even (V : Natural) return Boolean;
         function Even (V : Natural) return Boolean is (V mod 2 = 0);
         function Odd_Count (V : Natural) return Boolean;
         function Odd_Count (V : Natural) return Boolean is (V mod 2 = 1);
      begin
         for I in 0 .. Nodd - 1 loop
            declare
               M : constant U64 := Odd (I) mod 8;
            begin
               Lists (M) (G (M)) := Odd (I);
               G (M) := G (M) + 1;
            end;
         end loop;
         Quad := Pairs (1, 1) and then Pairs (3, 3) and then Pairs (5, 5)
           and then Pairs (7, 7) and then Pairs (1, 3) and then Pairs (1, 5)
           and then Pairs (1, 7) and then Pairs (3, 5) and then Pairs (3, 7)
           and then Pairs (5, 7);
         if Quad then
            declare
               G1 : constant Natural := G (1);
               G3 : constant Natural := G (3);
               G5 : constant Natural := G (5);
               G7 : constant Natural := G (7);
            begin
               --  Theorem 1.1.
               if (G1 = 0 and then G5 = 0 and then G7 = 0 and then Eps = 2
                   and then Even (G3))
                 or else (G1 = 0 and then G5 = 0 and then G7 = 0
                          and then Eps = 1)
                 or else (G1 = 0 and then G3 = 0 and then G7 = 0
                          and then Eps = 2 and then Even (G5))
               then
                  return 0;
               end if;
               --  Theorem 1.2.
               if (G1 = 0 and then G7 = 0 and then Eps = 1
                   and then Odd_Count (G3) and then G5 >= 1
                   and then Even (G5))
                 or else (G1 = 0 and then G7 = 0 and then Eps = 2
                          and then G3 >= 1 and then G5 >= 1
                          and then Even (G3) and then Even (G5))
                 or else (G1 = 0 and then G7 = 0 and then Eps = 2
                          and then G3 >= 1 and then G5 = 1
                          and then Even (G3))
                 or else (G1 = 0 and then G5 = 0 and then Eps = 2
                          and then G7 = 1 and then Odd_Count (G3))
                 or else (G1 = 0 and then G3 = 0 and then Eps = 1
                          and then G5 = 1 and then G7 = 1)
                 or else (G5 = 0 and then G7 = 0 and then Eps = 1
                          and then G1 > 1 and then Even (G1)
                          and then Odd_Count (G3))
                 or else (G5 = 0 and then G7 = 0 and then Eps = 1
                          and then G1 = 1 and then Odd_Count (G3))
                 or else (G3 = 0 and then G7 = 0 and then Eps = 2
                          and then G1 = 1 and then Odd_Count (G5))
                 or else (G3 = 0 and then G7 = 0 and then Eps = 2
                          and then G5 = 1 and then G1 > 1
                          and then Even (G1))
               then
                  return 0;
               end if;
               --  Theorem 1.3.
               if (G1 = 0 and then Eps = 1 and then G5 = 1 and then G7 = 1
                   and then G3 >= 1)
                 or else (G1 = 0 and then Eps = 1 and then G5 >= 2
                          and then G7 = 1 and then Odd_Count (G3)
                          and then Odd_Count (G5))
                 or else (G1 = 0 and then Eps = 2 and then G5 >= 1
                          and then G7 = 1 and then Odd_Count (G3)
                          and then Even (G5))
                 or else (G3 = 0 and then Eps = 1 and then G7 = 1
                          and then Odd_Count (G1) and then Odd_Count (G5))
                 or else (G3 = 0 and then Eps = 2 and then G5 = 1
                          and then G7 = 1 and then Odd_Count (G1))
                 or else (G5 = 0 and then Eps = 1 and then G1 >= 1
                          and then G3 >= 1 and then G7 = 1
                          and then Even (G1) and then Even (G3))
                 or else (G5 = 0 and then Eps = 2 and then G1 >= 1
                          and then G3 >= 1 and then G7 = 1
                          and then Odd_Count (G1) and then Odd_Count (G3))
                 or else (G7 = 0 and then Eps = 1 and then G1 >= 1
                          and then G5 >= 1 and then Even (G1)
                          and then Even (G5) and then Odd_Count (G3))
                 or else (G7 = 0 and then Eps = 2 and then G1 = 1
                          and then G3 >= 1 and then Even (G3)
                          and then Odd_Count (G5))
                 or else (G7 = 0 and then Eps = 2 and then G1 >= 1
                          and then G3 >= 1 and then G5 = 1
                          and then Even (G1) and then Even (G3))
               then
                  return 0;
               end if;
               --  Theorem 1.4.
               if (Eps = 1 and then G1 >= 1 and then G7 = 1
                   and then Even (G1) and then Odd_Count (G3)
                   and then Odd_Count (G5))
                 or else (Eps = 1 and then G3 >= 1 and then G7 = 1
                          and then Odd_Count (G1) and then Odd_Count (G5)
                          and then Even (G3))
               then
                  return 0;
               end if;
            end;
         end if;
      end;
      --  Das and Saikia 2020, extending Lagrange 1974 and Serf 1989.
      if Is_Odd and then Nfactors mod 2 = 0 and then Nfactors >= 4
        and then Nfactors <= 20
      then
         declare
            Cnt : array (U64 range 0 .. 7) of Natural := [others => 0];
         begin
            for I in Fac'Range loop
               Cnt (Fac (I) mod 8) := Cnt (Fac (I) mod 8) + 1;
            end loop;
            if Cnt (1) = Cnt (3) and then Cnt (5) = Cnt (7) then
               declare
                  Npairs : constant Natural := Nfactors / 2;
                  Pf, Qf : Prime_Array (0 .. 9) := [others => 0];
                  Pi1 : Natural := 0;
                  Pi5 : Natural := Cnt (1);
                  Qi3 : Natural := 0;
                  Qi7 : Natural := Cnt (1);
                  Das : Boolean := True;
               begin
                  for I in Fac'Range loop
                     case Fac (I) mod 8 is
                        when 1 =>
                           Pf (Pi1) := Fac (I);
                           Pi1 := Pi1 + 1;
                        when 5 =>
                           Pf (Pi5) := Fac (I);
                           Pi5 := Pi5 + 1;
                        when 3 =>
                           Qf (Qi3) := Fac (I);
                           Qi3 := Qi3 + 1;
                        when others =>
                           Qf (Qi7) := Fac (I);
                           Qi7 := Qi7 + 1;
                     end case;
                  end loop;
                  for I in 0 .. Npairs - 1 loop
                     Das := Das and then Kr (Pf (I), Qf (I)) = -1;
                  end loop;
                  for I in 0 .. Npairs - 1 loop
                     for J in 0 .. Npairs - 1 loop
                        if (I > J and then Kr (Qf (J), Qf (I)) /= -1)
                          or else (I /= J and then Kr (Pf (I), Pf (J)) /= 1)
                          or else (I /= J and then Kr (Pf (I), Qf (J)) /= 1)
                        then
                           Das := False;
                        end if;
                     end loop;
                  end loop;
                  if Das then
                     return 0;
                  end if;
               end;
            end if;
         end;
      end if;
      return -1;
   end Congruent_Filter3;

   --  congruent_numbers.c: _is_congruent_number_tunnell. N must be
   --  square-free. Every term is at most N (8 * Z * Z <= N, 2 * Y * Y and
   --  X * X <= N8z), so U64 is exact; a sum over Z is at most 8 * (Limy +
   --  1) < 2**36, and the two totals are U128, so no sum can wrap.
   function Tunnell (N : U64) return Boolean;

   function Tunnell (N : U64) return Boolean
     with SPARK_Mode => Off
   is
      X, Y, Z, Limz, Limy, Limx, N8z, Zsols : U64;
      Sols : array (0 .. 1) of U128 := [0, 0];
   begin
      if N mod 2 = 1 then
         Limz := Sqrtint (N / 8);
         Z := 0;
         while Z <= Limz loop
            Zsols := 0;
            N8z := N - 8 * Z * Z;
            Limy := Sqrtint (N8z / 2);
            Y := 0;
            while Y <= Limy loop
               X := N8z - 2 * Y * Y;
               if Is_Square (X) then
                  Zsols := Zsols + 2 ** (1 + Boolean'Pos (Y > 0)
                                           + Boolean'Pos (Z > 0));
               end if;
               Y := Y + 1;
            end loop;
            Sols (Natural (Z mod 2)) :=
              Sols (Natural (Z mod 2)) + U128 (Zsols);
            Z := Z + 1;
         end loop;
      else
         Limz := Sqrtint ((N / 2) / 8);
         Z := 0;
         while Z <= Limz loop
            Zsols := 0;
            N8z := N / 2 - 8 * Z * Z;
            Limx := Sqrtint (N8z);
            X := 1;
            while X <= Limx loop
               Y := N8z - X * X;
               if Y = 0 or else Is_Square (Y) then
                  Zsols := Zsols + 2 ** (1 + Boolean'Pos (Y > 0)
                                           + Boolean'Pos (Z > 0));
               end if;
               X := X + 2;
            end loop;
            Sols (Natural (Z mod 2)) :=
              Sols (Natural (Z mod 2)) + U128 (Zsols);
            Z := Z + 1;
         end loop;
      end if;
      return Sols (0) = Sols (1);
   end Tunnell;

   --  congruent_numbers.c: is_congruent_number_filter. The verdict of the
   --  three filters on the square-free part of N, -1 when none decides.
   function Is_Congruent_Number_Filter (N : U64)
     return Congruent_Filter_Result
     with SPARK_Mode => Off
   is
      F : Factor_Table;
      S : U64;
      Res : Integer;
   begin
      if N = 0 then
         return 0;
      end if;
      Square_Free (N, F, S);
      if S < 13 then
         return Boolean'Pos (S >= 5 and then S <= 7);
      end if;
      Res := Congruent_Filter1 (F, S);
      if Res /= -1 then
         return Res;
      end if;
      Res := Congruent_Filter2 (F);
      if Res /= -1 then
         return Res;
      end if;
      return Congruent_Filter3 (F, S);
   end Is_Congruent_Number_Filter;

   function Is_Congruent_Number_Tunnell (N : U64) return Boolean
     with SPARK_Mode => Off
   is
      F : Factor_Table;
      S : U64;
   begin
      if N = 0 then
         return False;
      end if;
      Square_Free (N, F, S);
      if S < 13 then
         return S >= 5 and then S <= 7;
      end if;
      return Tunnell (S);
   end Is_Congruent_Number_Tunnell;

   --  congruent_numbers.c: is_congruent_number. The filters first, then
   --  Tunnell's count for the square-free part that no filter decides.
   function Is_Congruent_Number (N : U64) return Boolean
     with SPARK_Mode => Off
   is
      Res : constant Congruent_Filter_Result :=
        Is_Congruent_Number_Filter (N);
   begin
      if Res /= -1 then
         return Res = 1;
      end if;
      return Is_Congruent_Number_Tunnell (N);
   end Is_Congruent_Number;

   ---------------------------------------------------------------------
   --  util.c: hclassno
   ---------------------------------------------------------------------

   --  Number of divisors of B2 in S .. Lim (util.c: _count_class_div).
   function Count_Class_Div (S, B2 : U64) return U64;

   function Count_Class_Div (S, B2 : U64) return U64
     with SPARK_Mode => Off
   is
      Lim : U64 := Sqrtint (B2);
      H : U64 := 0;
   begin
      if Lim * Lim = B2 then
         Lim := Lim - 1;
      end if;
      if S > Lim then
         return 0;
      end if;
      if Lim - S < 70 then
         for I in S .. Lim loop
            if B2 mod I = 0 then
               H := H + 1;
            end if;
         end loop;
         return H;
      end if;
      declare
         F : Factor_Table;
         Divs : array (1 .. 110_000) of U64;  --  d(n) <= 103_680 below 2**63
         Nd, Cur, Pw : U64;
      begin
         Factorize (B2, F);
         Divs (1) := 1;
         Nd := 1;
         for I in 1 .. F.Count loop
            Cur := Nd;
            Pw := 1;
            for E in 1 .. F.E (I) loop
               Pw := Pw * F.P (I);
               for K in 1 .. Cur loop
                  Nd := Nd + 1;
                  Divs (Natural (Nd)) := Divs (Natural (K)) * Pw;
               end loop;
            end loop;
         end loop;
         for I in 1 .. Natural (Nd) loop
            if Divs (I) >= S and then Divs (I) <= Lim then
               H := H + 1;
            end if;
         end loop;
      end;
      return H;
   end Count_Class_Div;

   --  12 * H(N) for 1 <= N < 2**63 (util.c: hclassno), exact in U128.
   function Hurwitz_Times_12 (N : U64) return U128;

   function Hurwitz_Times_12 (N : U64) return U128
     with SPARK_Mode => Off
   is
      Nmod4 : constant U64 := N mod 4;
      B, B2, H, Corr : U64;
      Square : U64;
      F : Factor_Table;
      Ndiv : U64 := 1;
   begin
      if Nmod4 = 1 or else Nmod4 = 2 then
         return 0;
      elsif N = 3 then
         return 4;
      end if;
      B := N and 1;
      B2 := (N + 1) / 4;
      Square := Boolean'Pos (Is_Square (B2));
      Factorize (B2, F);
      for I in 1 .. F.Count loop
         Ndiv := Ndiv * (F.E (I) + 1);
      end loop;
      H := Ndiv / 2;
      if B = 1 then
         H := 1 + Square + ((H - 1) * 2);
      end if;
      B := B + 2;
      loop
         B2 := (N + B * B) / 4;
         exit when 3 * B2 >= N;
         H := H + Boolean'Pos (B2 mod B = 0)
           + Boolean'Pos (Is_Square (B2))
           + Count_Class_Div (B + 1, B2) * 2;
         B := B + 2;
      end loop;
      Corr := (if B2 * 3 = N then 4
               elsif Square = 1 and then N mod 2 = 0 then 6 else 0);
      return 12 * U128 (H) + U128 (Corr);
   end Hurwitz_Times_12;
   function Hclassno (N : U64) return Optional_U64
     with SPARK_Mode => Off
   is
      R : U128;
   begin
      if N = 0 then
         return (Defined => False);
      end if;
      R := Hurwitz_Times_12 (N);
      if R > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (R));
   end Hclassno;
   function Hclassno_Wide (N : Math_Prime_Util.Int.I128)
     return Math_Prime_Util.Int.Optional_I128
     with SPARK_Mode => Off
   is
   begin
      if N < 0 then
         return (True, 0);
      elsif N = 0 then
         return (True, -1);
      end if;
      return (True, Math_Prime_Util.Int.I128
                      (Hurwitz_Times_12 (U64 (N))));
   end Hclassno_Wide;

   function Permtonum_Checked (P : Perm_Array) return Permtonum_Result is
   begin
      if P'Length > 20 then
         return (Status => Too_Long, Value => 0);
      end if;
      declare
         R : constant Optional_U64 := Permtonum (P);
      begin
         return (if R.Defined then (Status => Ok, Value => R.Value)
                 else (Status => Invalid_Input, Value => 0));
      end;
   end Permtonum_Checked;
   function Integer_Complexity_Checked (N : U64) return Optional_U64 is
     (if N >= 1 and then N <= Integer_Complexity_Limit
      then (Defined => True, Value => Integer_Complexity (N))
      else (Defined => False));
end Math_Prime_Util.Combinat;
