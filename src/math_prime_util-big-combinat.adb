with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
package body Math_Prime_Util.Big.Combinat is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   subtype Big is BI.Big_Integer;
   type Big_Array is array (Natural range <>) of Big;
   package Native is new BI.Signed_Conversions (Long_Long_Integer);

   function Nat (X : Big) return Natural is
     (Natural (BI.To_Integer (X)))
   with Pre => X >= 0 and then X <= Max_Index;

   function Big_Of (X : Integer) return Big is (BI.To_Big_Integer (X));

   --  Floor of the square root of a native value.
   function Native_Sqrt (N : Long_Long_Integer) return Long_Long_Integer
     with Pre => N >= 0 and then N <= 2 ** 62;
   --  Reduce a fraction by the gcd of its parts.
   function Reduced (Num, Den : Big) return Fraction;
   --  PP.pm _falling_factorial: M is a nonnegative index that fits U64.
   function Falling (N, M : Big) return Big
     with Pre => M >= 0 and then Fits_U64 (M);
   --  Fredrik Johansson's binary split: the sum of 1/K for K in A .. B - 1,
   --  reduced at each level to stay inside the Big_Integers size limit.
   function Harmonic_Split (A, B : Big) return Fraction
     with Pre => B > A and then A >= 1;
   --  Twelve times the Hurwitz class number H (N), PP.pm hclassno.
   function Hclassno (N : Long_Long_Integer) return Long_Long_Integer
     with Pre => N >= 0 and then N <= 2 ** 62;
   --  Cohen's formula for tau of a prime, after PP.pm _tauprime.
   function Tau_Prime (P : Big) return Big
     with Pre => P >= 2;
   --  Tau of P ** E by the recurrence of PP.pm _taupower.
   function Tau_Power (P : Big; E : Positive) return Big
     with Pre => P >= 2;

   function Native_Sqrt (N : Long_Long_Integer) return Long_Long_Integer is
      X : Long_Long_Integer := N;
      Y : Long_Long_Integer;
   begin
      if N < 2 then
         return N;
      end if;
      Y := (X + 1) / 2;
      while Y < X loop
         X := Y;
         Y := (X + N / X) / 2;
      end loop;
      return X;
   end Native_Sqrt;

   function Bell_Number (N : Big) return Big is
      Last : constant Natural := Nat (N);
      Prev : Big_Array (0 .. Last) := [others => 0];
      Cur : Big_Array (0 .. Last) := [others => 0];
   begin
      Prev (0) := 1;
      for K in 1 .. Last loop
         Cur (0) := Prev (K - 1);
         for I in 1 .. K loop
            Cur (I) := Cur (I - 1) + Prev (I - 1);
         end loop;
         Prev (0 .. K) := Cur (0 .. K);
      end loop;
      return Prev (0);
   end Bell_Number;

   function Reduced (Num, Den : Big) return Fraction is
      G : constant Big := Ar.Gcd (Num, Den);
   begin
      if G > 1 then
         return (Num => Num / G, Den => Den / G);
      end if;
      return (Num => Num, Den => Den);
   end Reduced;

   function Bernfrac (N : Big) return Fraction is
      Last : constant Natural := Nat (N);
   begin
      if Last = 0 then
         return (Num => 1, Den => 1);
      elsif Last = 1 then
         return (Num => 1, Den => 2);
      elsif Last mod 2 = 1 then
         return (Num => 0, Den => 1);
      end if;
      declare
         D : Big_Array (0 .. Last / 2 + 2) := [others => 0];
         H : Natural := 1;
         W : Natural := 1;
         Count : Natural := 0;
      begin
         D (1) := 1;
         while Count < Last loop
            Count := Count + 1;
            W := 1 - W;
            if W /= 0 then
               for I in 1 .. H - 1 loop
                  D (I) := D (I) + D (I - 1);
               end loop;
            else
               W := H;
               H := H + 1;
               loop
                  W := W - 1;
                  exit when W = 0;
                  D (W) := D (W) + D (W + 1);
               end loop;
            end if;
         end loop;
         declare
            Num : Big := D (H - 1);
            Den : constant Big := 2 ** (Last + 1) - 2;
            Part : constant Fraction := Reduced (Num, Den);
         begin
            Num := Part.Num;
            if Last mod 4 = 0 then
               Num := -Num;
            end if;
            return (Num => Num, Den => Part.Den);
         end;
      end;
   end Bernfrac;

   function Catalan_Number (N : Big) return Big is
   begin
      if N <= 1 then
         return 1;
      end if;
      return Ar.Binomial (2 * N, N) / (N + 1);
   end Catalan_Number;

   function Falling (N, M : Big) return Big is
      Result : Big := N;
   begin
      if M = 0 then
         return 1;
      elsif M = 1 then
         return N;
      elsif N >= 0 and then M > N then
         return 0;
      elsif M < 250 then
         for I in 1 .. Nat (M) - 1 loop
            Result := Result * (N - Big_Of (I));
         end loop;
         return Result;
      end if;
      return Ar.Binomial (N, M) * Ar.Factorial (M);
   end Falling;

   function Falling_Factorial (N, M : Big) return Big is (Falling (N, M));

   function Rising_Factorial (N, M : Big) return Big is
     (Falling (N + M - 1, M));

   function Fubini (N : Big) return Big is
      Last : constant Natural := Nat (N);
      F : Big_Array (0 .. Last) := [others => 0];
      T : Big;
      Sum : Big;
   begin
      F (0) := 1;
      for M in 1 .. Last loop
         T := 1;
         Sum := 0;
         for I in 0 .. M - 1 loop
            Sum := Sum + T * F (I);
            T := T * Big_Of (M - I) / Big_Of (I + 1);
         end loop;
         F (M) := Sum;
      end loop;
      return F (Last);
   end Fubini;

   function Harmonic_Split (A, B : Big) return Fraction is
      Mid : Big;
   begin
      if B - A = 1 then
         return (Num => 1, Den => A);
      elsif B - A = 2 then
         return (Num => 2 * A + 1, Den => A * A + A);
      end if;
      Mid := (A + B) / 2;
      declare
         Left : constant Fraction := Harmonic_Split (A, Mid);
         Right : constant Fraction := Harmonic_Split (Mid, B);
      begin
         return Reduced (Left.Num * Right.Den + Left.Den * Right.Num,
                         Left.Den * Right.Den);
      end;
   end Harmonic_Split;

   function Harmfrac (N : Big) return Fraction is
   begin
      if N <= 0 then
         return (Num => 0, Den => 1);
      end if;
      declare
         Sum : constant Fraction := Harmonic_Split (1, N + 1);
      begin
         return Reduced (Sum.Num, Sum.Den);
      end;
   end Harmfrac;

   function Multifactorial (N, K : Big) return Big is
      Term : Big := N;
      Result : Big := 1;
   begin
      if N = 0 then
         return 1;
      end if;
      loop
         Result := Result * Term;
         exit when Term <= K;
         Term := Term - K;
      end loop;
      return Result;
   end Multifactorial;

   function Numtoperm (N, K : Big) return Math_Prime_Util.Vec.Int_Vector is
      Result : Math_Prime_Util.Vec.Int_Vector;
   begin
      if N = 0 then
         return Result;
      elsif N = 1 then
         Result.Append (0);
         return Result;
      end if;
      declare
         Size : constant Natural := Nat (N);
         F : Big := Ar.Factorial (N - 1);
         Rank : Big := K;
         S : array (0 .. Size - 1) of Natural;
         Left : Natural := Size;
         Pick : Natural;
      begin
         if K < 0 or else K / F >= N then
            Rank := K mod (F * N);
         end if;
         for I in S'Range loop
            S (I) := I;
         end loop;
         while Left > 0 loop
            Pick := Nat (Rank / F);
            Result.Append (Big_Of (S (Pick)));
            S (Pick .. Left - 2) := S (Pick + 1 .. Left - 1);
            Left := Left - 1;
            exit when Left = 0;
            Rank := Rank - Big_Of (Pick) * F;
            F := F / Big_Of (Left);
         end loop;
         return Result;
      end;
   end Numtoperm;

   function Partitions (N : Big) return Big is
      Last : constant Natural := Nat (N);
      Part : Big_Array (0 .. Last) := [others => 0];
      Plus : Big;
      Minus : Big;
      Pent : Natural;
      Index : Natural;
   begin
      Part (0) := 1;
      for J in 1 .. Last loop
         Plus := 0;
         Minus := 0;
         Index := 1;
         loop
            --  Generalized pentagonal numbers k (3k - 1) / 2 and
            --  k (3k + 1) / 2 in order.
            Pent := (if Index mod 2 = 1
                     then ((Index + 1) / 2) * (3 * ((Index + 1) / 2) - 1) / 2
                     else (Index / 2) * (3 * (Index / 2) + 1) / 2);
            exit when Pent > J;
            if (Index - 1) mod 4 < 2 then
               Plus := Plus + Part (J - Pent);
            else
               Minus := Minus + Part (J - Pent);
            end if;
            Index := Index + 1;
         end loop;
         Part (J) := Plus - Minus;
      end loop;
      return Part (Last);
   end Partitions;

   function Partitionsq (N : Big) return Big is
      Last : constant Natural := Nat (N);
      Part : Big_Array (0 .. Last) := [others => 0];
      Pos : Big;
      Neg : Big;
      A : Long_Long_Integer;
      B : Long_Long_Integer;
      I : Long_Long_Integer;
      Positive_Sign : Boolean;
   begin
      Part (0) := 1;
      for J in 1 .. Last loop
         Pos := 0;
         Neg := 0;
         I := 1;
         Positive_Sign := True;
         loop
            A := (I * (3 * I - 1)) / 2;
            exit when A > Long_Long_Integer (J);
            B := (I * (3 * I + 1)) / 2;
            if Positive_Sign then
               Pos := Pos + Part (J - Natural (A));
               if B <= Long_Long_Integer (J) then
                  Pos := Pos + Part (J - Natural (B));
               end if;
            else
               Neg := Neg + Part (J - Natural (A));
               if B <= Long_Long_Integer (J) then
                  Neg := Neg + Part (J - Natural (B));
               end if;
            end if;
            --  The correction of E (x**2): nonzero when J / 2 is
            --  pentagonal; its sign is opposite to the recurrence sign.
            if A * 2 = Long_Long_Integer (J)
              or else B * 2 = Long_Long_Integer (J)
            then
               if Positive_Sign then
                  Neg := Neg + 1;
               else
                  Pos := Pos + 1;
               end if;
            end if;
            I := I + 1;
            Positive_Sign := not Positive_Sign;
         end loop;
         Part (J) := Pos - Neg;
      end loop;
      return Part (Last);
   end Partitionsq;

   function Permtonum (P : Math_Prime_Util.Vec.Int_Vector) return Big is
      Size : constant Natural := Natural (P.Length);
      Seen : array (0 .. Size) of Boolean := [others => False];
      Entries : array (0 .. Size) of Natural := [others => 0];
      F : Big;
      Rank : Big := 0;
      Below : Natural;
   begin
      if Size = 0 then
         return 0;
      end if;
      for I in 0 .. Size - 1 loop
         declare
            V : constant Big := P.Element (I + 1);
         begin
            if V < 0 or else V >= Big_Of (Size) then
               raise Constraint_Error with "permtonum: invalid permutation";
            end if;
            Entries (I) := Nat (V);
         end;
         if Seen (Entries (I)) then
            raise Constraint_Error with "permtonum: invalid permutation";
         end if;
         Seen (Entries (I)) := True;
      end loop;
      F := Ar.Factorial (Big_Of (Size - 1));
      for I in 0 .. Size - 2 loop
         Below := 0;
         for J in I + 1 .. Size - 1 loop
            if Entries (J) < Entries (I) then
               Below := Below + 1;
            end if;
         end loop;
         Rank := Rank + Big_Of (Below) * F;
         F := F / Big_Of (Size - I - 1);
      end loop;
      return Rank;
   end Permtonum;

   function Hclassno (N : Long_Long_Integer) return Long_Long_Integer is
      Table : constant array (1 .. 30) of Long_Long_Integer :=
        [2, 3, 6, 6, 6, 8, 12, 9, 6, 12, 18, 12, 8, 12, 18, 18, 12, 15, 24,
         12, 6, 24, 30, 20, 12, 12, 24, 24, 18, 24];
      H : Long_Long_Integer := 0;
      Square : Boolean := False;
      B : Long_Long_Integer := N mod 2;
      B2 : Long_Long_Integer := (N + 1) / 4;
      Lim : Long_Long_Integer;
      Root : Long_Long_Integer;
   begin
      if N = 0 then
         return -1;
      elsif N mod 4 = 1 or else N mod 4 = 2 then
         return 0;
      elsif N <= 60 then
         return 2 * Table (Integer (N / 2));
      end if;
      if B = 0 then
         Lim := Native_Sqrt (B2);
         if Lim * Lim = B2 then
            Square := True;
            Lim := Lim - 1;
         end if;
         for K in 1 .. Lim loop
            if B2 mod K = 0 then
               H := H + 1;
            end if;
         end loop;
         B := 2;
         B2 := (N + 4) / 4;
      end if;
      while B2 * 3 < N loop
         if B2 mod B = 0 then
            H := H + 1;
         end if;
         Root := Native_Sqrt (B2);
         Lim := Root;
         if Root * Root = B2 then
            H := H + 1;
            Lim := Lim - 1;
         end if;
         for K in B + 1 .. Lim loop
            if B2 mod K = 0 then
               H := H + 2;
            end if;
         end loop;
         B := B + 2;
         B2 := (N + B * B) / 4;
      end loop;
      if B2 * 3 = N then
         return 12 * H + 4;
      elsif Square then
         return 12 * H + 6;
      end if;
      return 12 * H;
   end Hclassno;

   function Tau_Prime (P : Big) return Big is
      Limit : constant Big := 2 ** 60;
   begin
      if P = 2 then
         return -24;
      elsif P > Limit then
         raise Constraint_Error with "ramanujan_tau: prime factor too large";
      end if;
      declare
         Prime : constant Long_Long_Integer := Native.From_Big_Integer (P);
         Sum : Big := 0;
         P9 : constant Big := 9 * P;
         Pp7 : constant Big := 7 * P * P;
         V : Long_Long_Integer;
         T2 : Big;
         T3 : Big;
         Four_T : Big;
      begin
         for T in 1 .. Native_Sqrt (Prime) loop
            V := Prime - T * T;
            T2 := Native.To_Big_Integer (T * T);
            Four_T := 4 * T2 * T2 - P9 * T2 + Pp7;
            if V mod 4 = 0 then
               T3 := Native.To_Big_Integer
                 (2 * Hclassno (V) + Hclassno (4 * V));
            elsif V mod 4 = 3 then
               T3 := Native.To_Big_Integer
                 ((if V mod 8 = 3 then 6 else 4) * Hclassno (V));
            else
               T3 := Native.To_Big_Integer (Hclassno (4 * V));
            end if;
            Sum := Sum + T2 ** 3 * Four_T * T3;
         end loop;
         return 28 * P ** 6 - 28 * P ** 5 - 90 * P ** 4 - 35 * P ** 3 - 1
           - 32 * (Sum / 3);
      end;
   end Tau_Prime;

   function Tau_Power (P : Big; E : Positive) return Big is
      Tp : constant Big := Tau_Prime (P);
      P11 : constant Big := P ** 11;
      T : Big_Array (0 .. Natural'Max (E, 4)) := [others => 0];
      F3 : Big;
      F4 : Big;
   begin
      T (0) := 1;
      T (1) := Tp;
      T (2) := Tp ** 2 - P11;
      T (3) := Tp ** 3 - 2 * Tp * P11;
      T (4) := Tp ** 4 - 3 * Tp ** 2 * P11 + P11 ** 2;
      F3 := T (3);
      F4 := P11 * P11 - Tp * Tp * P11;
      for I in 5 .. E loop
         T (I) := F3 * T (I - 3) + F4 * T (I - 4);
      end loop;
      return T (E);
   end Tau_Power;

   function Ramanujan_Tau (N : Big) return Big is
      Result : Big := 1;
   begin
      if N <= 0 then
         return 0;
      end if;
      for Item of Fa.Factor_Exp (N) loop
         Result := Result * Tau_Power (Item.Prime, Item.Exponent);
      end loop;
      return Result;
   end Ramanujan_Tau;

   function Stirling (N, K : Big; Kind : Stirling_Kind := 1) return Big is
      M : constant Big := N - K;
   begin
      if K = N then
         return 1;
      elsif N = 0 or else K = 0 or else K > N then
         return 0;
      elsif K = 1 then
         if Kind = 2 then
            return 1;
         elsif Kind = 3 then
            return Ar.Factorial (N);
         elsif N mod 2 = 1 then
            return Ar.Factorial (N - 1);
         end if;
         return -Ar.Factorial (N - 1);
      end if;
      case Kind is
         when 3 =>
            return Ar.Binomial (N, K) * Ar.Binomial (N - 1, K - 1)
              * Ar.Factorial (M);
         when 2 =>
            if K = N - 1 then
               return Ar.Binomial (N, 2);
            end if;
            declare
               Count : constant Natural := Nat (K);
               Sum : Big := 0;
               Term : Big;
            begin
               for J in 1 .. Count loop
                  Term := Big_Of (J) ** Nat (N)
                    * Ar.Binomial (K, Big_Of (J));
                  if (Count - J) mod 2 = 1 then
                     Sum := Sum - Term;
                  else
                     Sum := Sum + Term;
                  end if;
               end loop;
               return Sum / Ar.Factorial (K);
            end;
         when 1 =>
            declare
               Result : Big := 0;
            begin
               if N <= 21 or else K < M then
                  declare
                     Size : constant Natural := Nat (N);
                     S : Big_Array (0 .. Size) := [others => 0];
                  begin
                     S (1) := 1;
                     for Row in 2 .. Size loop
                        for I in reverse 1 .. Row loop
                           S (I) := Big_Of (Row - 1) * S (I) + S (I - 1);
                        end loop;
                     end loop;
                     Result := S (Nat (K));
                  end;
               else
                  for J in 1 .. Nat (M) loop
                     Result := Result
                       + Ar.Binomial (M - N, M + Big_Of (J))
                       * Ar.Binomial (M + N, M - Big_Of (J))
                       * Stirling (M + Big_Of (J), Big_Of (J), 2);
                  end loop;
               end if;
               if M mod 2 = 1 then
                  Result := -Result;
               end if;
               return Result;
            end;
      end case;
   end Stirling;

   function Subfactorial (N : Big) return Big is
      Result : Big := 0;
   begin
      if N <= 3 then
         return (if N = 0 then 1 else N - 1);
      end if;
      for K in 2 .. Nat (N) loop
         Result := Result * Big_Of (K);
         if K mod 2 = 1 then
            Result := Result - 1;
         else
            Result := Result + 1;
         end if;
      end loop;
      return Result;
   end Subfactorial;
end Math_Prime_Util.Big.Combinat;
