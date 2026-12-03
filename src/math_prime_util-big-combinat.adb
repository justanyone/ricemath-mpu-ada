with Ada.Containers.Ordered_Maps;
with Ada.Containers.Ordered_Sets;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Functions;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Count;
with Math_Prime_Util.Int;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;
package body Math_Prime_Util.Big.Combinat is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Fu renames Math_Prime_Util.Big.Functions;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nc renames Math_Prime_Util.Combinat;
   package Np renames Math_Prime_Util.Primality;
   subtype Big is BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type Np.Prime_Result;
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
   --  Largest signed native value, the limit of the PP.pm croaks.
   Sint_Max : constant Big := 2 ** 63 - 1;
   package Seen_Sets is new Ada.Containers.Ordered_Sets
     (Element_Type => Big);
   package Divisor_Maps is new Ada.Containers.Ordered_Maps
     (Key_Type => Big, Element_Type => Math_Prime_Util.Vec.Int_Vector,
      "=" => Math_Prime_Util.Vec.Int_Vectors."=");
   package Sum_Maps is new Ada.Containers.Ordered_Maps
     (Key_Type => Big, Element_Type => Big);
   package Int_Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting;
   --  Result of the prime signature generator: the list or the count.
   type Generated is record
      Items : Math_Prime_Util.Vec.Int_Vector;
      Total : Big := 0;
   end record;
   function Hclassno (N : Big) return Big is
   begin
      if N > Sint_Max then
         raise Constraint_Error
           with "hclassno: n must fit in native signed integer";
      elsif N < 0 then
         return 0;
      end if;
      declare
         R : constant Math_Prime_Util.Int.Optional_I128 :=
           Nc.Hclassno_Wide (To_I128 (N));
      begin
         return To_Big (R.Value);
      end;
   end Hclassno;
   function Integer_Complexity (N : Big) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N > Sint_Max then
         raise Constraint_Error
           with "integer_complexity: n must fit in native signed integer";
      elsif N > To_Big (Nc.Integer_Complexity_Limit) then
         raise Constraint_Error
           with "integer_complexity: n is above the native table limit";
      end if;
      return (Defined => True,
              Value => To_Big (Nc.Integer_Complexity (To_U64 (N))));
   end Integer_Complexity;
   function Is_Happy
     (N : Big; Base : Big := 10; Exponent : Big := 2) return Big is
      K : constant Natural := Natural (BI.To_Integer (Exponent));
      Seen : Seen_Sets.Set;
      Current : Big := N;
      Height : Natural := 1;
   begin
      while Current > 1 and then not Seen.Contains (Current) loop
         Seen.Insert (Current);
         declare
            Sum : Big := 0;
            Rest : Big := Current;
            Digit : Big;
         begin
            while Rest >= 1 loop
               Digit := Rest mod Base;
               Sum := Sum + Digit ** K;
               Rest := (Rest - Digit) / Base;
            end loop;
            Current := Sum;
         end;
         Height := Height + 1;
      end loop;
      return (if Current = 1 then Big_Of (Height) else 0);
   end Is_Happy;
   function Is_Pillai (N : Big) return Big is
   begin
      if N < 23 or else N mod 2 = 0 or else N mod 3 = 0
        or else N mod 5 = 0 or else N mod 7 = 0
      then
         return 0;
      elsif Fits_U64 (N) then
         return To_Big (Nc.Is_Pillai (To_U64 (N)));
      end if;
      declare
         Pm1 : constant Big := N - 1;
         Factorial : Big := 5040 mod N;
         I : Big := 8;
      begin
         while I < N loop
            Factorial := (Factorial * I) mod N;
            if Factorial = Pm1 and then N mod I /= 1 then
               return I;
            end if;
            I := I + 1;
         end loop;
      end;
      return 0;
   end Is_Pillai;
   function Is_Catalan_Pseudoprime (N : Big) return Boolean is
   begin
      if N < 4 then
         return N >= 2;
      elsif N mod 2 = 0 then
         return False;
      elsif Fits_U64 (N) then
         return Np.Is_Catalan_Pseudoprime (To_U64 (N));
      end if;
      raise Constraint_Error
        with "is_catalan_pseudoprime: n above 2**64 needs binomialmod";
   end Is_Catalan_Pseudoprime;
   --  Product of the primes with an odd exponent in N (N at least one).
   function Squarefree_Part (N : Big) return Big
     with Pre => N >= 1;
   function Squarefree_Part (N : Big) return Big is
      F : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (N);
      R : Big := 1;
   begin
      for I in 1 .. Natural (F.Length) loop
         if F.Element (I).Exponent mod 2 = 1 then
            R := R * F.Element (I).Prime;
         end if;
      end loop;
      return R;
   end Squarefree_Part;
   --  A square root of A modulo the odd prime P (Tonelli and Shanks);
   --  undefined when A is not a square modulo P.
   function Sqrt_Mod_Prime (A, P : Big) return Optional_Big
     with Pre => P >= 3 and then A >= 0 and then A < P;
   function Sqrt_Mod_Prime (A, P : Big) return Optional_Big is
      function Pw (B, E : Big) return Big is (Ar.Powmod (B, E, P).Value);
      Q : Big := P - 1;
      S : Natural := 0;
      Z : Big := 2;
   begin
      if A = 0 then
         return (Defined => True, Value => 0);
      elsif Ar.Kronecker (A, P) /= 1 then
         return Undefined;
      end if;
      while Q mod 2 = 0 loop
         Q := Q / 2;
         S := S + 1;
      end loop;
      while Ar.Kronecker (Z, P) /= -1 loop
         Z := Z + 1;
      end loop;
      declare
         C : Big := Pw (Z, Q);
         T : Big := Pw (A, Q);
         R : Big := Pw (A, (Q + 1) / 2);
         M : Natural := S;
      begin
         while T /= 1 loop
            declare
               I : Natural := 0;
               Steps : Integer;
               T2 : Big := T;
               B : Big := C;
            begin
               while T2 /= 1 loop
                  T2 := T2 * T2 mod P;
                  I := I + 1;
               end loop;
               Steps := M - I - 1;
               while Steps > 0 loop
                  B := B * B mod P;
                  Steps := Steps - 1;
               end loop;
               R := R * B mod P;
               C := B * B mod P;
               T := T * C mod P;
               M := I;
            end;
         end loop;
         return (Defined => True, Value => R);
      end;
   end Sqrt_Mod_Prime;
   --  Tunnell's count for a square-free N, PP.pm is_congruent_number, with
   --  the native count where N fits its range.
   function Tunnell (N : Big) return Boolean
     with Pre => N >= 13;
   function Tunnell (N : Big) return Boolean is
      Sols : array (0 .. 1) of Big := [0, 0];
      Z : Big := 0;
      Limit : Big;
      --  Weight of one solution: two, four or eight.
      function Weight (Y, Zv : Big) return Big is
        (2 ** (1 + Boolean'Pos (Y > 0) + Boolean'Pos (Zv > 0)));
      --  Solutions of x + 2 y ** 2 = N8z with x a square, N odd.
      function Odd_Row (N8z, Zv : Big) return Big
        with Pre => N8z >= 0 and then Zv >= 0;
      function Odd_Row (N8z, Zv : Big) return Big is
         Limit_Y : constant Big := Ar.Sqrtint (N8z / 2);
         Y : Big := 0;
         Total : Big := 0;
      begin
         while Y <= Limit_Y loop
            if Ar.Is_Square (N8z - 2 * Y * Y) then
               Total := Total + Weight (Y, Zv);
            end if;
            Y := Y + 1;
         end loop;
         return Total;
      end Odd_Row;
      --  Solutions of x ** 2 + y = N8z with odd x and y a square or zero.
      function Even_Row (N8z, Zv : Big) return Big
        with Pre => N8z >= 0 and then Zv >= 0;
      function Even_Row (N8z, Zv : Big) return Big is
         Limit_X : constant Big := Ar.Sqrtint (N8z);
         X : Big := 1;
         Total : Big := 0;
      begin
         while X <= Limit_X loop
            if N8z - X * X = 0 or else Ar.Is_Square (N8z - X * X) then
               Total := Total + Weight (N8z - X * X, Zv);
            end if;
            X := X + 2;
         end loop;
         return Total;
      end Even_Row;
      Half : constant Big := N / 2;
   begin
      if N <= 2 ** 32 - 1 then
         return Nc.Is_Congruent_Number (To_U64 (N));
      end if;
      Limit := Ar.Sqrtint ((if N mod 2 = 1 then N else Half) / 8);
      while Z <= Limit loop
         declare
            Slot : constant Natural := Natural (BI.To_Integer (Z mod 2));
         begin
            if N mod 2 = 1 then
               Sols (Slot) := Sols (Slot) + Odd_Row (N - 8 * Z * Z, Z);
            else
               Sols (Slot) := Sols (Slot) + Even_Row (Half - 8 * Z * Z, Z);
            end if;
         end;
         Z := Z + 1;
      end loop;
      return Sols (0) = Sols (1);
   end Tunnell;
   function Is_Congruent_Number (N : Big) return Boolean is
      N8 : constant Big := N mod 8;
   begin
      if N < 13 then
         return N >= 5 and then N <= 7;
      elsif N8 >= 5 then
         return True;
      end if;
      declare
         Part : constant Big := Squarefree_Part (N);
      begin
         if Part /= N then
            return Is_Congruent_Number (Part);
         end if;
      end;
      declare
         Half : constant Big := N / 2;
      begin
         if N mod 2 = 0 and then Pr.Is_Prime (Half) /= 0 then
            if Half mod 8 = 3 or else Half mod 8 = 7 then
               return True;
            elsif Half mod 8 = 5 or else Half mod 16 = 9 then
               return False;
            end if;
         elsif Pr.Is_Prime (N) /= 0 then
            if N8 = 3 then
               return False;
            end if;
            declare
               Root : constant Optional_Big := Sqrt_Mod_Prime (2, N);
            begin
               if Root.Defined
                 and then Ar.Kronecker (1 + Root.Value, N) = -1
               then
                  return False;
               end if;
            end;
         else
            declare
               F : constant Math_Prime_Util.Vec.Int_Vector := Fa.Factor (N);
            begin
               if F.Length = 2 then
                  declare
                     P : constant Big := F.Element (1);
                     Q : constant Big := F.Element (2);
                     P8 : constant Big := P mod 8;
                     Q8 : constant Big := Q mod 8;
                  begin
                     if (P8 = 3 and then Q8 = 3)
                       or else (P8 = 1 and then Q8 = 3
                                and then Ar.Kronecker (P, Q) = -1)
                       or else (P8 = 3 and then Q8 = 1
                                and then Ar.Kronecker (Q, P) = -1)
                     then
                        return False;
                     end if;
                  end;
               elsif F.Length = 3 and then F.Element (1) = 2 then
                  declare
                     P : constant Big := F.Element (2);
                     Q : constant Big := F.Element (3);
                     P8 : constant Big := P mod 8;
                     Q8 : constant Big := Q mod 8;
                  begin
                     if (P8 = 5 and then Q8 = 5)
                       or else (P8 = 1 and then Q8 = 5
                                and then Ar.Kronecker (P, Q) = -1)
                       or else (P8 = 5 and then Q8 = 1
                                and then Ar.Kronecker (Q, P) = -1)
                     then
                        return False;
                     end if;
                  end;
               end if;
            end;
         end if;
      end;
      return Tunnell (N);
   end Is_Congruent_Number;
   --  Floor of the K-th root of N for any positive K: one when 2 ** K
   --  already exceeds N.
   function Root_Floor (N, K : Big) return Big
     with Pre => N >= 0 and then K > 0;
   function Root_Floor (N, K : Big) return Big is
   begin
      if N <= 1 then
         return N;
      elsif K > Big_Of (Ar.Logint (N, 2)) then
         return 1;
      end if;
      return Ar.Rootint (N, K);
   end Root_Floor;
   --  Ceiling of the K-th root of N for any positive K: two when 2 ** K
   --  is at least N and N is above one.
   function Root_Ceil (N, K : Big) return Big
     with Pre => N >= 0 and then K > 0;
   function Root_Ceil (N, K : Big) return Big is
   begin
      if N <= 1 then
         return N;
      elsif K > Big_Of (Ar.Logint (N, 2)) + 1 then
         return 2;
      end if;
      return Fu.Crootint (N, K);
   end Root_Ceil;
   --  Next prime above a nonnegative value, searched with the Big tier.
   function Prime_After (N : Big) return Big is (Pr.Next_Prime (N))
     with Pre => N >= 0;
   --  Primes of Lo .. Hi, ascending.
   function Primes_Between (Lo, Hi : Big)
      return Math_Prime_Util.Vec.Int_Vector;
   function Primes_Between (Lo, Hi : Big)
      return Math_Prime_Util.Vec.Int_Vector
   is
      Result : Math_Prime_Util.Vec.Int_Vector;
   begin
      if Hi < 2 or else Lo > Hi then
         return Result;
      elsif Fits_U64 (Hi) then
         declare
            Found : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
              Math_Prime_Util.Sieve.Primes
                ((if Lo < 2 then 2 else To_U64 (Lo)), To_U64 (Hi));
         begin
            for I in 0 .. Natural (Found.Length) - 1 loop
               Result.Append (To_Big (Found.Element (I)));
            end loop;
         end;
         return Result;
      end if;
      declare
         P : Big := Prime_After ((if Lo >= 1 then Lo - 1 else 0));
      begin
         while P <= Hi loop
            Result.Append (P);
            P := Prime_After (P);
         end loop;
      end;
      return Result;
   end Primes_Between;
   --  Number of primes in Lo .. Hi; the native count takes every range
   --  within U64.
   function Count_Primes (Lo, Hi : Big) return Big;
   function Count_Primes (Lo, Hi : Big) return Big is
   begin
      if Hi < 2 or else Lo > Hi then
         return 0;
      elsif Fits_U64 (Hi) then
         declare
            Low : constant U64 := (if Lo < 2 then 2 else To_U64 (Lo));
            High : constant U64 := To_U64 (Hi);
         begin
            return To_Big (Math_Prime_Util.Count.Prime_Count (Low, High));
         end;
      end if;
      declare
         Total : Big := 0;
         P : Big := Prime_After ((if Lo >= 1 then Lo - 1 else 0));
      begin
         while P <= Hi loop
            Total := Total + 1;
            P := Prime_After (P);
         end loop;
         return Total;
      end;
   end Count_Primes;
   --  PP.pm _inverse_sigma0_generate: every N in Low .. High with exactly
   --  K divisors, by the prime signatures of K. K is at least three.
   function Generate (K, Low, High : Big; Want_List : Boolean)
      return Generated
     with Pre => K >= 3 and then Low >= 1 and then High >= Low;
   function Generate (K, Low, High : Big; Want_List : Boolean)
      return Generated
   is
      Result : Generated;
      Divs : Divisor_Maps.Map;
      Minsum : Sum_Maps.Map;
      function Divisors_Above_One (R : Big)
         return Math_Prime_Util.Vec.Int_Vector
        with Pre => R >= 1;
      function Divisors_Above_One (R : Big)
         return Math_Prime_Util.Vec.Int_Vector is
         Cur : constant Divisor_Maps.Cursor := Divs.Find (R);
      begin
         if Divisor_Maps.Has_Element (Cur) then
            return Divisor_Maps.Element (Cur);
         end if;
         declare
            Every : constant Math_Prime_Util.Vec.Int_Vector :=
              Fa.Divisors (R);
            Kept : Math_Prime_Util.Vec.Int_Vector;
         begin
            for I in 1 .. Natural (Every.Length) loop
               if Every.Element (I) >= 2 then
                  Kept.Append (Every.Element (I));
               end if;
            end loop;
            Divs.Insert (R, Kept);
            return Kept;
         end;
      end Divisors_Above_One;
      --  Sum of (p - 1) over the prime factors of R, the least exponent
      --  total that the remaining divisor count R forces.
      function Least_Sum (R : Big) return Big
        with Pre => R >= 1;
      function Least_Sum (R : Big) return Big is
         Cur : constant Sum_Maps.Cursor := Minsum.Find (R);
      begin
         if Sum_Maps.Has_Element (Cur) then
            return Sum_Maps.Element (Cur);
         end if;
         declare
            F : constant Math_Prime_Util.Vec.Int_Vector := Fa.Factor (R);
            Sum : Big := 0;
         begin
            for I in 1 .. Natural (F.Length) loop
               Sum := Sum + F.Element (I) - 1;
            end loop;
            Minsum.Insert (R, Sum);
            return Sum;
         end;
      end Least_Sum;
      procedure Recurse (N, Pmin, Remaining : Big)
        with Pre => N >= 1 and then Pmin >= 2 and then Remaining >= 1;
      procedure Recurse (N, Pmin, Remaining : Big) is
      begin
         if Remaining = 1 then
            if N >= Low then
               if Want_List then
                  Result.Items.Append (N);
               else
                  Result.Total := Result.Total + 1;
               end if;
            end if;
            return;
         end if;
         declare
            D : constant Math_Prime_Util.Vec.Int_Vector :=
              Divisors_Above_One (Remaining);
            Maxpow : constant Big := High / N;
         begin
            if D.Length = 1 then
               --  The last exponent is Remaining - 1, for one prime.
               declare
                  E : constant Big := Remaining - 1;
                  Minpow : constant Big :=
                    (if N >= Low then 1 else (Low + N - 1) / N);
                  Plo : Big :=
                    (if E = 1 then Minpow else Root_Ceil (Minpow, E));
                  Phi : constant Big :=
                    (if E = 1 then Maxpow else Root_Floor (Maxpow, E));
               begin
                  if Plo < Pmin then
                     Plo := Pmin;
                  end if;
                  if Plo > Phi then
                     return;
                  end if;
                  if Want_List then
                     declare
                        List : constant Math_Prime_Util.Vec.Int_Vector :=
                          Primes_Between (Plo, Phi);
                     begin
                        for I in 1 .. Natural (List.Length) loop
                           Result.Items.Append
                             (N * List.Element (I) ** Natural
                                (BI.To_Integer (E)));
                        end loop;
                     end;
                  else
                     Result.Total := Result.Total + Count_Primes (Plo, Phi);
                  end if;
                  return;
               end;
            end if;
            for I in 1 .. Natural (D.Length) loop
               declare
                  Divisor : constant Big := D.Element (I);
                  E : constant Big := Divisor - 1;
                  Next : constant Big := Remaining / Divisor;
                  Phi : constant Big :=
                    Root_Floor (Maxpow, E + Least_Sum (Next));
               begin
                  if Pmin <= Phi then
                     declare
                        List : constant Math_Prime_Util.Vec.Int_Vector :=
                          Primes_Between (Pmin, Phi);
                     begin
                        for J in 1 .. Natural (List.Length) loop
                           Recurse
                             (N * List.Element (J) ** Natural
                                (BI.To_Integer (E)),
                              List.Element (J) + 1, Next);
                        end loop;
                     end;
                  end if;
               end;
            end loop;
         end;
      end Recurse;
   begin
      Recurse (1, 2, K);
      if Want_List then
         Int_Sorting.Sort (Result.Items);
      end if;
      return Result;
   end Generate;
   --  Divisor count of N from its prime factorization.
   function Divisor_Count (N : Big) return Big
     with Pre => N >= 1;
   function Divisor_Count (N : Big) return Big is
      F : constant Fa.Prime_Power_Vector := Fa.Factor_Exp (N);
      Tau : Big := 1;
   begin
      for I in 1 .. Natural (F.Length) loop
         Tau := Tau * Big_Of (F.Element (I).Exponent + 1);
      end loop;
      return Tau;
   end Divisor_Count;
   --  The scan of PP.pm: factor every integer of Lo .. Hi.
   function Scan (K, Lo, Hi : Big; Want_List : Boolean) return Generated
     with Pre => Lo >= 1;
   function Scan (K, Lo, Hi : Big; Want_List : Boolean) return Generated is
      Result : Generated;
      N : Big := Lo;
   begin
      while N <= Hi loop
         if Divisor_Count (N) = K then
            if Want_List then
               Result.Items.Append (N);
            else
               Result.Total := Result.Total + 1;
            end if;
         end if;
         N := N + 1;
      end loop;
      return Result;
   end Scan;
   --  Shared body of Inverse_Sigma0 and Inverse_Sigma0_Count.
   function Inverse (K, Low, High : Big; Want_List : Boolean)
      return Generated
     with Pre => K >= 0 and then Low >= 0 and then High >= 0;
   function Inverse (K, Low, High : Big; Want_List : Boolean)
      return Generated
   is
      Lo : constant Big := (if Low < 1 then 1 else Low);
      Result : Generated;
   begin
      if K = 0 or else High < 1 then
         return Result;
      elsif K = 1 then
         if Lo <= 1 then
            Result.Items.Append (1);
            Result.Total := 1;
         end if;
         return Result;
      elsif K = 2 then
         if Want_List then
            Result.Items := Primes_Between (Lo, High);
         else
            Result.Total := Count_Primes (Lo, High);
         end if;
         return Result;
      elsif Lo > High or else K > High then
         return Result;
      elsif Fits_U64 (K) and then Lo <= High / 2 then
         return Generate (K, Lo, High, Want_List);
      end if;
      return Scan (K, Lo, High, Want_List);
   end Inverse;
   function Inverse_Sigma0 (K, Low, High : Big)
      return Math_Prime_Util.Vec.Int_Vector is
     (Inverse (K, Low, High, True).Items);
   function Inverse_Sigma0_Count (K, Low, High : Big) return Big is
     (Inverse (K, Low, High, False).Total);
end Math_Prime_Util.Big.Combinat;
