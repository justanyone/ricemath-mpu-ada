with Ada.Containers.Vectors;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Arith.Totients;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Functions;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Count;
with Math_Prime_Util.Factor.Classes;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Powers;
package body Math_Prime_Util.Big.Family_Counts with SPARK_Mode => Off is
   use type U64;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Fn renames Math_Prime_Util.Big.Functions;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nc renames Math_Prime_Util.Count;
   package Nf renames Math_Prime_Util.Families;
   package Cl renames Math_Prime_Util.Factor.Classes;
   package Np renames Math_Prime_Util.Powers;
   package Na renames Math_Prime_Util.Arith;
   package Nt renames Math_Prime_Util.Arith.Totients;
   use type Pr.Prime_Result;

   --  Bound of the exponents that can give a native almost prime count.
   Native_Exponent_Limit : constant := 64;

   function Small (N : Natural) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   function Nat (N : BI.Big_Integer) return Natural is
     (Natural (BI.To_Integer (N)));
   function Larger (A, B : BI.Big_Integer) return BI.Big_Integer is
     (if A > B then A else B);

   function Range_Supported (Low, High : BI.Big_Integer) return Boolean is
     (Low > High or else Fits_U64 (High) or else High - Low < Walk_Limit);

   function Root_Supported (N, K : BI.Big_Integer) return Boolean is
     (N < 4 or else K < 2 or else K > Small (Ar.Logint (N, 2))
      or else Ar.Rootint (N, K) <= Powerfree_Root_Limit);

   --  Walk Low .. High and count the integers that pass Test.
   generic
      with function Test (N : BI.Big_Integer) return Boolean;
   function Count_Where (Low, High : BI.Big_Integer) return BI.Big_Integer;
   function Count_Where (Low, High : BI.Big_Integer) return BI.Big_Integer is
      I : BI.Big_Integer := Low;
      Total : Natural := 0;
   begin
      while I <= High loop
         if Test (I) then
            Total := Total + 1;
         end if;
         I := I + 1;
      end loop;
      return Small (Total);
   end Count_Where;

   --  Walk Low .. High and add Term of every integer.
   generic
      with function Term (N : BI.Big_Integer) return BI.Big_Integer;
   function Sum_Of (Low, High : BI.Big_Integer) return BI.Big_Integer;
   function Sum_Of (Low, High : BI.Big_Integer) return BI.Big_Integer is
      I : BI.Big_Integer := Low;
      Total : BI.Big_Integer := 0;
   begin
      while I <= High loop
         Total := Total + Term (I);
         I := I + 1;
      end loop;
      return Total;
   end Sum_Of;

   --  Triangular number N (N + 1) / 2.
   function Triangle (N : BI.Big_Integer) return BI.Big_Integer is
     (N * (N + 1) / 2);

   --  Moebius function of a small positive integer, by trial division.
   function Small_Mu (K : Positive) return Integer;
   function Small_Mu (K : Positive) return Integer is
      M : Natural := K;
      P : Natural := 2;
      Sign : Integer := 1;
   begin
      while P * P <= M loop
         if M mod P = 0 then
            M := M / P;
            if M mod P = 0 then
               return 0;
            end if;
            Sign := -Sign;
         end if;
         P := P + 1;
      end loop;
      return (if M > 1 then -Sign else Sign);
   end Small_Mu;

   --  The first primes, enough for Phi_Native_Limit and one beyond.
   type Prime_Table is array (1 .. 41) of Positive;
   Primes : constant Prime_Table :=
     [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
      67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131, 137,
      139, 149, 151, 157, 163, 167, 173, 179];

   --  Number of the first primes that are at most Bound (zero to 41).
   function Primes_Up_To (Bound : BI.Big_Integer) return Natural;
   function Primes_Up_To (Bound : BI.Big_Integer) return Natural is
      Count : Natural := 0;
   begin
      for P of Primes loop
         exit when Small (P) > Bound;
         Count := Count + 1;
      end loop;
      return Count;
   end Primes_Up_To;

   --  PP.pm: legendre_phi, the plain recursion on the first A primes.
   function Phi (X : BI.Big_Integer; A : Natural) return BI.Big_Integer;
   function Phi (X : BI.Big_Integer; A : Natural) return BI.Big_Integer is
   begin
      if A = 0 or else X = 0 then
         return X;
      elsif X < Small (Primes (A + 1)) then
         return 1;
      end if;
      return Phi (X, A - 1) - Phi (X / Small (Primes (A)), A - 1);
   end Phi;

   --  Count of 1 .. M that use only the first Idx primes.
   function Smooth_Below (M : BI.Big_Integer; Idx : Natural)
      return BI.Big_Integer;
   function Smooth_Below (M : BI.Big_Integer; Idx : Natural)
      return BI.Big_Integer
   is
      Q : BI.Big_Integer := M;
      Total : BI.Big_Integer := 0;
   begin
      if M = 0 then
         return 0;
      elsif Idx = 0 then
         return 1;
      elsif M < Small (Primes (Idx + 1)) then
         return M;
      end if;
      while Q >= 1 loop
         Total := Total + Smooth_Below (Q, Idx - 1);
         Q := Q / Small (Primes (Idx));
      end loop;
      return Total;
   end Smooth_Below;

   --  Smallest prime factor of 0 .. Last (zero for zero and one).
   package Factor_Tables is new Ada.Containers.Vectors (Natural, Natural);

   function Smallest_Factors (Last : Natural) return Factor_Tables.Vector;
   function Smallest_Factors (Last : Natural) return Factor_Tables.Vector is
      V : Factor_Tables.Vector :=
        Factor_Tables.To_Vector (0, Ada.Containers.Count_Type (Last + 1));
      J : Natural;
   begin
      for I in 2 .. Last loop
         if V.Element (I) = 0 then
            J := I;
            while J <= Last loop
               if V.Element (J) = 0 then
                  V.Replace_Element (J, I);
               end if;
               exit when J > Last - I;
               J := J + I;
            end loop;
         end if;
      end loop;
      return V;
   end Smallest_Factors;

   --  Moebius function of I from the table; I is at least one.
   function Table_Mu (V : Factor_Tables.Vector; I : Positive) return Integer;
   function Table_Mu (V : Factor_Tables.Vector; I : Positive) return Integer is
      M : Natural := I;
      P : Natural;
      Sign : Integer := 1;
   begin
      while M > 1 loop
         P := V.Element (M);
         M := M / P;
         if M mod P = 0 then
            return 0;
         end if;
         Sign := -Sign;
      end loop;
      return Sign;
   end Table_Mu;

   --  PP.pm: _fprod. Product over the primes P of I of (1 - P**K).
   function Table_Fprod
     (V : Factor_Tables.Vector; I : Positive; K : Natural)
      return BI.Big_Integer;
   function Table_Fprod
     (V : Factor_Tables.Vector; I : Positive; K : Natural)
      return BI.Big_Integer
   is
      M : Natural := I;
      P : Natural;
      Result : BI.Big_Integer := 1;
   begin
      while M > 1 loop
         P := V.Element (M);
         Result := Result * (1 - Small (P) ** K);
         while M mod P = 0 loop
            M := M / P;
         end loop;
      end loop;
      return Result;
   end Table_Fprod;

   --  PP.pm: powerfree_count past the early exits; K is at least two and
   --  at most the base-2 logarithm of N, so the root is at least two.
   function Powerfree_Count_Through (N : BI.Big_Integer; K : Natural)
      return BI.Big_Integer;
   function Powerfree_Count_Through (N : BI.Big_Integer; K : Natural)
      return BI.Big_Integer
   is
      Root : constant Natural := Nat (Ar.Rootint (N, Small (K)));
      V : constant Factor_Tables.Vector := Smallest_Factors (Root);
      Total : BI.Big_Integer := N;
   begin
      for D in 2 .. Root loop
         case Table_Mu (V, D) is
            when 1 => Total := Total + N / Small (D) ** K;
            when -1 => Total := Total - N / Small (D) ** K;
            when others => null;
         end case;
      end loop;
      return Total;
   end Powerfree_Count_Through;

   function Powerfree_Count (N : BI.Big_Integer; K : BI.Big_Integer := 2)
      return BI.Big_Integer is
   begin
      if N <= 1 then
         return (if N = 1 then 1 else 0);
      elsif K < 2 then
         return 1;
      elsif K > Small (Ar.Logint (N, 2)) then
         return N;
      end if;
      return Powerfree_Count_Through (N, Nat (K));
   end Powerfree_Count;

   function Powerfree_Sum (N : BI.Big_Integer; K : BI.Big_Integer := 2)
      return BI.Big_Integer is
   begin
      if N < 1 then
         return 0;
      elsif N = 1 or else K < 2 then
         return 1;
      elsif K > Small (Ar.Logint (N, 2)) then
         return Triangle (N);
      end if;
      declare
         Power : constant Natural := Nat (K);
         Root : constant Natural := Nat (Ar.Rootint (N, K));
         V : constant Factor_Tables.Vector := Smallest_Factors (Root);
         Total : BI.Big_Integer := Triangle (N);
         Ik : BI.Big_Integer;
      begin
         for D in 2 .. Root loop
            Ik := Small (D) ** Power;
            case Table_Mu (V, D) is
               when 1 => Total := Total + Ik * Triangle (N / Ik);
               when -1 => Total := Total - Ik * Triangle (N / Ik);
               when others => null;
            end case;
         end loop;
         return Total;
      end;
   end Powerfree_Sum;

   function Powerfree_Part_Sum
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer is
   begin
      if N < 1 then
         return 0;
      elsif N = 1 or else K < 2 then
         return 1;
      elsif K > Small (Ar.Logint (N, 2)) then
         return Triangle (N);
      end if;
      declare
         Power : constant Natural := Nat (K);
         Root : constant Natural := Nat (Ar.Rootint (N, K));
         V : constant Factor_Tables.Vector := Smallest_Factors (Root);
         Total : BI.Big_Integer := Triangle (N);
      begin
         for D in 2 .. Root loop
            Total := Total
              + Table_Fprod (V, D, Power)
                * Triangle (N / Small (D) ** Power);
         end loop;
         return Total;
      end;
   end Powerfree_Part_Sum;

   --  Zeta (K) times 10**17, for K from two to sixty (Euler-Maclaurin
   --  from 30 terms); above that the excess is below the scale.
   Zeta_Scale : constant := 10 ** 17;
   function Zeta_Scaled (K : Natural) return BI.Big_Integer;
   function Zeta_Scaled (K : Natural) return BI.Big_Integer is
      Terms : constant := 30;
      Kf : constant Long_Float := Long_Float (K);
      M : constant Long_Float := Long_Float (Terms);
      Sum : Long_Float := 0.0;
      Tail, Whole, Frac : Long_Float;
   begin
      if K > 60 then
         return Small (1) * Zeta_Scale;
      end if;
      for I in 1 .. Terms - 1 loop
         Sum := Sum + 1.0 / (Long_Float (I) ** K);
      end loop;
      Tail := 0.5 / (M ** K) + M / ((Kf - 1.0) * (M ** K))
        + Kf / (12.0 * (M ** (K + 1)))
        - Kf * (Kf + 1.0) * (Kf + 2.0) / (720.0 * (M ** (K + 3)));
      Whole := Long_Float'Floor ((Sum + Tail) * 1.0E8);
      Frac := Long_Float'Floor (((Sum + Tail) * 1.0E8 - Whole) * 1.0E9);
      return Small (Integer (Whole)) * 1_000_000_000 + Small (Integer (Frac));
   end Zeta_Scaled;

   function Nth_Powerfree (N : BI.Big_Integer; K : BI.Big_Integer := 2)
      return Optional_Big is
   begin
      if N = 0 or else K < 2 then
         return Undefined;
      elsif N < 4 or else K > Small (Ar.Logint (N, 2)) then
         return (Defined => True, Value => N);
      end if;
      declare
         Power : constant Natural := Nat (K);
         Zeta : constant BI.Big_Integer := Zeta_Scaled (Power);
         Qk : BI.Big_Integer := N * Zeta / Zeta_Scale;
         Count : BI.Big_Integer := 0;
         Diff : BI.Big_Integer := 0;
         Adder : BI.Big_Integer;
      begin
         for Iteration in 1 .. 10 loop
            Count := Powerfree_Count (Qk, K);
            Diff := (if Count >= N then Count - N else N - Count);
            exit when Diff <= 300 or else Iteration = 10;
            if Count > N then
               Qk := Qk - Diff * Zeta / Zeta_Scale;
            else
               Qk := Qk + Diff * Zeta / Zeta_Scale;
            end if;
         end loop;
         while not Pd.Is_Powerfree (Qk, K) loop
            Qk := Qk - 1;
         end loop;
         Adder := (if Count < N then 1 else -1);
         while Count /= N loop
            loop
               Qk := Qk + Adder;
               exit when Pd.Is_Powerfree (Qk, K);
            end loop;
            Count := Count + Adder;
         end loop;
         return (Defined => True, Value => Qk);
      end;
   end Nth_Powerfree;

   --  PP.pm: _perfect_power_count. Perfect powers, one included, through N.
   function Powers_Through (N : BI.Big_Integer) return BI.Big_Integer;
   function Powers_Through (N : BI.Big_Integer) return BI.Big_Integer is
      Total : BI.Big_Integer := 1;
      Mu : Integer;
   begin
      if N < 8 then
         return (if N >= 4 then 2 elsif N >= 1 then 1 else 0);
      end if;
      for K in 2 .. Ar.Logint (N, 2) loop
         Mu := Small_Mu (K);
         if Mu /= 0 then
            Total := Total
              - BI.To_Big_Integer (Mu) * (Ar.Rootint (N, Small (K)) - 1);
         end if;
      end loop;
      return Total;
   end Powers_Through;

   function Perfect_Power_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if High < Low or else High = 0 then
         return 0;
      end if;
      return Powers_Through (High)
        - (if Low <= 1 then 0 else Powers_Through (Low - 1));
   end Perfect_Power_Count;

   function Perfect_Power_Count (N : BI.Big_Integer) return BI.Big_Integer
   is (Perfect_Power_Count (1, N));

   --  The perfect powers below eight, by index.
   Low_Powers : constant array (1 .. 7) of Positive :=
     [1, 4, 8, 9, 16, 25, 27];

   function Nth_Perfect_Power (N : BI.Big_Integer) return Optional_Big is
      Lo : BI.Big_Integer := 1;
      Hi : BI.Big_Integer := N * N;
      Mid : BI.Big_Integer;
   begin
      if N = 0 then
         return Undefined;
      elsif N < 8 then
         return (Defined => True, Value => Small (Low_Powers (Nat (N))));
      end if;
      while Lo < Hi loop
         Mid := (Lo + Hi) / 2;
         if Powers_Through (Mid) >= N then
            Hi := Mid;
         else
            Lo := Mid + 1;
         end if;
      end loop;
      return (Defined => True, Value => Lo);
   end Nth_Perfect_Power;

   function Legendre_Phi (X, A : BI.Big_Integer) return BI.Big_Integer is
   begin
      if Fits_U64 (X) and then A <= Phi_Native_Limit then
         return To_Big (Nc.Legendre_Phi (To_U64 (X), Nat (A)));
      end if;
      return Phi (X, Nat (A));
   end Legendre_Phi;

   function Smooth_Count (N, K : BI.Big_Integer) return BI.Big_Integer is
   begin
      if N < 1 then
         return 0;
      elsif K <= 1 then
         return 1;
      elsif K >= N then
         return N;
      elsif Fits_U64 (N) then
         return To_Big (Cl.Smooth_Count (To_U64 (N), To_U64 (K)));
      end if;
      return Smooth_Below (N, Primes_Up_To (K));
   end Smooth_Count;

   function Rough_Count (N, K : BI.Big_Integer) return BI.Big_Integer is
   begin
      if K <= 2 then
         return N;
      elsif K = 3 then
         return N - N / 2;
      elsif N < 1 then
         return 0;
      elsif K > N then
         return 1;
      elsif Fits_U64 (N) then
         return To_Big (Cl.Rough_Count (To_U64 (N), To_U64 (K)));
      end if;
      return Phi (N, Primes_Up_To (K - 1));
   end Rough_Count;

   --  Exponent limit for the native index of the almost and omega counts.
   function Native_K (K : BI.Big_Integer) return Boolean is
     (K <= Native_Exponent_Limit);

   function Almost_Prime_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Test (N : BI.Big_Integer) return Boolean is
        (Small (Fa.Prime_Bigomega (N)) = K);
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return (if Native_K (K)
                 then To_Big (Nf.Almost_Prime_Count
                                (Nat (K), To_U64 (Lo), To_U64 (High)))
                 else 0);
      end if;
      return Walk (Lo, High);
   end Almost_Prime_Count;

   function Almost_Prime_Count (K, N : BI.Big_Integer) return BI.Big_Integer
   is (Almost_Prime_Count (K, 1, N));

   function Omega_Prime_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Test (N : BI.Big_Integer) return Boolean is
        (Small (Fa.Prime_Omega (N)) = K);
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return (if Native_K (K)
                 then To_Big (Nf.Omega_Prime_Count
                                (Nat (K), To_U64 (Lo), To_U64 (High)))
                 else 0);
      end if;
      return Walk (Lo, High);
   end Omega_Prime_Count;

   function Omega_Prime_Count (K, N : BI.Big_Integer) return BI.Big_Integer
   is (Omega_Prime_Count (K, 1, N));

   --  Powerful numbers through a native N, by the native count.
   function Native_Powerful (N : U64; K : BI.Big_Integer) return U64 is
     (Nf.Powerful_Count (N, (if Fits_U64 (K) then To_U64 (K) else U64'Last)));

   function Powerful_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Test (N : BI.Big_Integer) return Boolean is
        (Pd.Is_Powerful (N, K));
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Native_Powerful (To_U64 (High), K))
           - (if Lo = 1 then 0
              else To_Big (Native_Powerful (To_U64 (Lo - 1), K)));
      end if;
      return Walk (Lo, High);
   end Powerful_Count;

   function Powerful_Count (N : BI.Big_Integer; K : BI.Big_Integer := 2)
      return BI.Big_Integer
   is (Powerful_Count (K, 1, N));

   function Sumpowerful (K, Low, High : BI.Big_Integer) return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Term (N : BI.Big_Integer) return BI.Big_Integer is
        (if Pd.Is_Powerful (N, K) then N else 0);
      function Walk is new Sum_Of (Term);
      function Native (N : U64) return BI.Big_Integer is
        (To_Big (Nf.Sumpowerful
                   (N, (if Fits_U64 (K) then To_U64 (K) else U64'Last))));
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return Native (To_U64 (High))
           - (if Lo = 1 then 0 else Native (To_U64 (Lo - 1)));
      end if;
      return Walk (Lo, High);
   end Sumpowerful;

   function Sumpowerful (N : BI.Big_Integer; K : BI.Big_Integer := 2)
      return BI.Big_Integer
   is (Sumpowerful (K, 1, N));

   function Prime_Count (Low, High : BI.Big_Integer) return BI.Big_Integer is
      Lo : constant BI.Big_Integer := Larger (Low, 2);
      function Test (N : BI.Big_Integer) return Boolean is
        (Pr.Is_Prime (N) /= 0);
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Nc.Prime_Count (To_U64 (Lo), To_U64 (High)));
      end if;
      return Walk (Lo, High);
   end Prime_Count;

   function Prime_Count (N : BI.Big_Integer) return BI.Big_Integer
   is (Prime_Count (2, N));

   function Prime_Power_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 2);
      function Test (N : BI.Big_Integer) return Boolean is
        (Pd.Is_Prime_Power (N) > 0);
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Np.Prime_Power_Count (To_U64 (Lo), To_U64 (High)));
      end if;
      return Walk (Lo, High);
   end Prime_Power_Count;

   function Prime_Power_Count (N : BI.Big_Integer) return BI.Big_Integer
   is (Prime_Power_Count (2, N));

   function Semiprime_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 4);
      function Test (N : BI.Big_Integer) return Boolean is
        (Pd.Is_Semiprime (N));
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Nf.Semiprime_Count (To_U64 (Lo), To_U64 (High)));
      end if;
      return Walk (Lo, High);
   end Semiprime_Count;

   function Semiprime_Count (N : BI.Big_Integer) return BI.Big_Integer
   is (Semiprime_Count (2, N));

   function Twin_Prime_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 3);
      function Test (N : BI.Big_Integer) return Boolean is
        (Pr.Is_Prime (N) /= 0 and then Pr.Is_Prime (N + 2) /= 0);
      function Walk is new Count_Where (Test);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Nf.Twin_Prime_Count (To_U64 (Lo), To_U64 (High)));
      end if;
      return Walk (Lo, High);
   end Twin_Prime_Count;

   function Twin_Prime_Count (N : BI.Big_Integer) return BI.Big_Integer
   is (Twin_Prime_Count (2, N));

   --  Native sum of primes; a sum beyond U64 is split in halves.
   function Native_Prime_Sum (Lo, Hi : U64) return BI.Big_Integer;
   function Native_Prime_Sum (Lo, Hi : U64) return BI.Big_Integer is
      Sum : constant Math_Prime_Util.Int.Optional_U64 :=
        Nc.Sum_Primes (Lo, Hi);
      Mid : U64;
   begin
      if Sum.Defined then
         return To_Big (Sum.Value);
      elsif Lo >= Hi then
         raise Constraint_Error with "prime sum of one value overflows";
      end if;
      Mid := Lo + (Hi - Lo) / 2;
      return Native_Prime_Sum (Lo, Mid) + Native_Prime_Sum (Mid + 1, Hi);
   end Native_Prime_Sum;

   function Sum_Primes (Low, High : BI.Big_Integer) return BI.Big_Integer is
      Lo : constant BI.Big_Integer := Larger (Low, 2);
      function Term (N : BI.Big_Integer) return BI.Big_Integer is
        (if Pr.Is_Prime (N) /= 0 then N else 0);
      function Walk is new Sum_Of (Term);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return Native_Prime_Sum (To_U64 (Lo), To_U64 (High));
      end if;
      return Walk (Lo, High);
   end Sum_Primes;

   function Sum_Primes (N : BI.Big_Integer) return BI.Big_Integer
   is (Sum_Primes (2, N));

   function Mertens (Low, High : BI.Big_Integer) return BI.Big_Integer is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Term (N : BI.Big_Integer) return BI.Big_Integer is
        (BI.To_Big_Integer (Fa.Moebius (N)));
      function Walk is new Sum_Of (Term);
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return To_Big (Na.Mertens (To_U64 (Lo), To_U64 (High)));
      end if;
      return Walk (Lo, High);
   end Mertens;

   function Mertens (N : BI.Big_Integer) return BI.Big_Integer
   is (Mertens (1, N));

   function Sumliouville (Low, High : BI.Big_Integer) return BI.Big_Integer
   is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Term (N : BI.Big_Integer) return BI.Big_Integer is
        (BI.To_Big_Integer (Fn.Liouville (N)));
      function Walk is new Sum_Of (Term);
      function Through (N : BI.Big_Integer) return BI.Big_Integer is
        (if N = 0 then 0 else To_Big (Nt.Sumliouville (To_U64 (N))));
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return Through (High) - Through (Lo - 1);
      end if;
      return Walk (Lo, High);
   end Sumliouville;

   function Sumliouville (N : BI.Big_Integer) return BI.Big_Integer
   is (Sumliouville (1, N));

   function Sumtotient (Low, High : BI.Big_Integer) return BI.Big_Integer is
      Lo : constant BI.Big_Integer := Larger (Low, 1);
      function Walk is new Sum_Of (Fa.Euler_Phi);
      function Through (N : BI.Big_Integer) return BI.Big_Integer is
        (if N = 0 then 0 else To_Big (Nt.Sumtotient (To_U64 (N))));
   begin
      if Lo > High then
         return 0;
      elsif Fits_U64 (High) then
         return Through (High) - Through (Lo - 1);
      end if;
      return Walk (Lo, High);
   end Sumtotient;

   function Sumtotient (N : BI.Big_Integer) return BI.Big_Integer
   is (Sumtotient (1, N));
end Math_Prime_Util.Big.Family_Counts;
