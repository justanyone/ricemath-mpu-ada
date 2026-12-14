with Ada.Numerics.Long_Long_Elementary_Functions;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Family_Counts;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Count;
with Math_Prime_Util.Families;
with Math_Prime_Util.Powers;
with Math_Prime_Util.Sieve;
package body Math_Prime_Util.Big.Family_Nth with SPARK_Mode => Off is
   use type U64;
   use type U128;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Bc renames Math_Prime_Util.Big.Counts;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Fc renames Math_Prime_Util.Big.Family_Counts;
   package Nc renames Math_Prime_Util.Count;
   package Sv renames Math_Prime_Util.Sieve;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nf renames Math_Prime_Util.Families;
   package Np renames Math_Prime_Util.Powers;
   package Vc renames Math_Prime_Util.Vec;
   package Sorting is new Vc.Int_Vectors.Generic_Sorting;
   subtype Big is BI.Big_Integer;
   use Ada.Numerics.Long_Long_Elementary_Functions;
   Two : constant Big := BI.To_Big_Integer (2);
   --  Two to the 64th power: the first integer above U64.
   Two_64 : constant Big := To_Big (U64'Last) + 1;
   U64_Max : constant Big := To_Big (U64'Last);
   Three : constant Big := BI.To_Big_Integer (3);
   function Small (N : Natural) return Big is (BI.To_Big_Integer (N));
   function Nat (X : Big) return Natural is (Natural (BI.To_Integer (X)));
   function Larger (A, B : Big) return Big is (if A > B then A else B);
   --  Raised where no stated algorithm reaches the value.
   procedure Unsupported (Why : String)
     with No_Return;
   procedure Unsupported (Why : String) is
   begin
      raise Constraint_Error with Why;
   end Unsupported;
   function Defined_Value (X : Big) return Optional_Big is (True, X);
   --  Marks of the squarefree table, one bit each.
   type Mark_Array is array (Positive range <>) of Boolean with Pack;
   --  Largest index of nth_prime above the native limit that is walked.
   Nth_Prime_Index_Limit : constant Big :=
     Value ("425656284035217743")
     + BI.To_Big_Integer (Bc.Nth_Prime_Chain_Limit);
   --  A078843, as _first_3 in almost_primes.c: the smallest index N at
   --  which the first N K-almost primes no longer all carry a factor two
   --  is First_Three (K); below it nth_almost_prime (K, N) is twice
   --  nth_almost_prime (K - 1, N).
   First_Three : constant array (0 .. 49) of U64 :=
     [1, 2, 3, 5, 8, 14, 23, 39, 64, 103, 169, 269, 427, 676, 1065, 1669,
      2628, 4104, 6414, 10023, 15608, 24281, 37733, 58503, 90616, 140187,
      216625, 334527, 516126, 795632, 1225641, 1886570, 2901796, 4460359,
      6851532, 10518476, 16138642, 24748319, 37932129, 58110457, 88981343,
      136192537, 208364721, 318653143, 487128905, 744398307, 1137129971,
      1736461477, 2650785552, 4045250962];
   --  The first seven semiprimes, and the first seven three-almost
   --  primes (PP.pm: _fast_small_nth_almost_prime).
   Semi : constant array (1 .. 7) of Natural := [4, 6, 9, 10, 14, 15, 21];
   Triple : constant array (1 .. 7) of Natural :=
     [8, 12, 18, 20, 27, 28, 30];
   --  Product of the first K primes (one for K of zero).
   function Primorial (K : Natural) return Big;
   function Primorial (K : Natural) return Big is
      P : Big := 1;
      Total : Big := 1;
   begin
      for I in 1 .. K loop
         P := Pr.Next_Prime (P);
         Total := Total * P;
      end loop;
      return Total;
   end Primorial;
   --  Widest bracket that is walked integer by integer.
   Walk_Width : constant := 16_384;
   --  PP.pm: nth_almost_prime for K of three or more, by _inverse_interpolate
   --  on the exact almost_prime_count. The bracket starts at the native
   --  lower bound and grows by the estimated ratio; linear interpolation
   --  runs while the count at the top is above N and bisection after it
   --  (the count is a step function, where Ridder's method of PP.pm needs
   --  two counts for each halving), and the last Walk_Width integers are
   --  tested by their factor count. Undefined above U64.
   function Find_Almost (K : Natural; N : U64) return Int.Optional_U64;
   function Find_Almost (K : Natural; N : U64) return Int.Optional_U64 is
      Lower : constant Int.Optional_U64 := Nf.Nth_Almost_Prime_Lower (K, N);
      Lo, Hi, Mid, Rlo, Rhi, Rmid : U64;
      Ratio : U128;
      Steps : Natural := 0;
      function Count (X : U64) return U64 is (Nf.Almost_Prime_Count (K, X));
      procedure Place (X, Rx : U64);
      procedure Place (X, Rx : U64) is
      begin
         if Rx >= N then
            Hi := X;
            Rhi := Rx;
         else
            Lo := X;
            Rlo := Rx;
         end if;
      end Place;
   begin
      if not Lower.Defined or else Lower.Value < 2 then
         return Nf.Nth_Almost_Prime (K, N);
      end if;
      Lo := Lower.Value;
      Rlo := Count (Lo);
      while Rlo >= N and then Lo > 1 loop
         Lo := Lo / 2;
         Rlo := Count (Lo);
      end loop;
      loop
         Ratio := (if Rlo = 0 then 256 else U128 (N) * 256 / U128 (Rlo) - 1);
         Ratio := U128'Min (2_048, U128'Max (257, Ratio));
         Mid := (if U128 (Lo) * Ratio / 256 > U128 (U64'Last) then U64'Last
                 else U64 (U128 (Lo) * Ratio / 256));
         if Mid = Lo then
            return (Defined => False);
         end if;
         Rmid := Count (Mid);
         Place (Mid, Rmid);
         exit when Rmid >= N;
         if Mid = U64'Last then
            return (Defined => False);
         end if;
      end loop;
      while Hi - Lo > Walk_Width loop
         Steps := Steps + 1;
         if Rhi > N and then Steps < 64 then
            Mid := Lo + U64 (U128 (N - Rlo) * U128 (Hi - Lo)
                             / U128 (Rhi - Rlo));
            if Mid <= Lo then
               Mid := Lo + U64'Max (1, (Hi - Lo) / 100);
            elsif Mid >= Hi then
               Mid := Hi - U64'Max (1, (Hi - Lo) / 100);
            end if;
            Place (Mid, Count (Mid));
         else
            Mid := Lo + (Hi - Lo) / 2;
            Place (Mid, Count (Mid));
         end if;
      end loop;
      for X in Lo + 1 .. Hi loop
         if Fa.Prime_Bigomega (To_Big (X)) = K then
            Rlo := Rlo + 1;
            if Rlo = N then
               return (True, X);
            end if;
         end if;
      end loop;
      return (Defined => False);
   end Find_Almost;
   --  Visit the primes of Lo .. Hi in segments while Go stays True.
   generic
      with procedure Visit (P : U64; Go : in out Boolean);
   procedure Each_Prime (Lo, Hi : U64; Go : in out Boolean);
   procedure Each_Prime (Lo, Hi : U64; Go : in out Boolean) is
      Low : U64 := Lo;
      High : U64;
   begin
      while Go and then Low <= Hi loop
         High := (if Hi - Low > 65_535 then Low + 65_535 else Hi);
         for P of Sv.Primes (Low, High) loop
            Visit (P, Go);
            exit when not Go;
         end loop;
         exit when High = Hi;
         Low := High + 1;
      end loop;
   end Each_Prime;
   --  The native prime count of X; above U64 Ok becomes False.
   function Pi (X : Big; Ok : in out Boolean) return Big;
   function Pi (X : Big; Ok : in out Boolean) return Big is
   begin
      if Fits_U64 (X) then
         return To_Big (Nc.Prime_Count (To_U64 (X)));
      end if;
      Ok := False;
      return 0;
   end Pi;
   --  PP.pm: _kapc_count and _kapc_final. Count of the M with Pdiv * M
   --  <= N that have K prime factors (K of two or more, with
   --  multiplicity), none below the prime Lo. Ok becomes False where a
   --  prime count above U64 is needed.
   function Kap_Count
     (N, Pdiv : Big; Lo : U64; K : Positive; Ok : in out Boolean) return Big;
   function Kap_Count
     (N, Pdiv : Big; Lo : U64; K : Positive; Ok : in out Boolean) return Big
   is
      Top : constant Big :=
        (if K = 2 then Ar.Sqrtint (N / Pdiv)
         else Ar.Rootint (N / Pdiv, Small (K)));
      Sum : Big := 0;
      Pc : Big := 0;
      Go : Boolean := True;
      procedure Visit (P : U64; Go : in out Boolean);
      procedure Visit (P : U64; Go : in out Boolean) is
      begin
         if K = 2 then
            Sum := Sum + Pi (N / (Pdiv * To_Big (P)), Ok) - Pc;
            Pc := Pc + 1;
         else
            Sum := Sum + Kap_Count (N, Pdiv * To_Big (P), P, K - 1, Ok);
         end if;
         Go := Ok;
      end Visit;
      procedure Walk is new Each_Prime (Visit);
   begin
      if not Fits_U64 (Top) then
         Ok := False;
         return 0;
      elsif K = 2 then
         Pc := Pi (To_Big (Lo), Ok) - 1;
      end if;
      Walk (Lo, To_U64 (Top), Go);
      return Sum;
   end Kap_Count;
   --  almost_prime_count (K, X) for any X: the K-almost primes up to X are
   --  twice the (K - 1)-almost primes up to X / 2 and the odd ones. The
   --  halving runs (PP.pm: _kap_reduce_count while X is below 3**K) until
   --  X fits U64, where Big.Family_Counts.Almost_Prime_Count gives the
   --  native count. The odd part needs prime counts up to X / 3**(K - 1);
   --  undefined where that is above U64 (or K is one).
   function Almost_Count (K : Natural; X : Big) return Optional_Big;
   function Almost_Count (K : Natural; X : Big) return Optional_Big is
      Kk : Natural := K;
      Xx : Big := X;
      Total : Big := 0;
      Ok : Boolean := True;
   begin
      loop
         if Kk = 0 then
            return Defined_Value (if Xx >= 1 then Total + 1 else Total);
         elsif Fits_U64 (Xx) then
            return Defined_Value
              (Total + Fc.Almost_Prime_Count (Small (Kk), 1, Xx));
         elsif Xx >= Three ** Kk then
            if Kk = 1 or else Xx / Three ** (Kk - 1) > U64_Max then
               return Undefined;
            end if;
            Total := Total + Kap_Count (Xx, 1, 3, Kk, Ok);
            if not Ok then
               return Undefined;
            end if;
         end if;
         Xx := Xx / 2;
         Kk := Kk - 1;
      end loop;
   end Almost_Count;
   --  PP.pm: _omega_prime_count_rec. Count of the T = M * (prime powers
   --  of K distinct primes, the smallest P, the J-th prime, through S)
   --  with T <= N. Ok becomes False where a prime count above U64 is
   --  needed.
   function Omega_Rec
     (K : Positive; N, M : Big; First : U64; S, J : Big;
      Ok : in out Boolean) return Big;
   function Omega_Rec
     (K : Positive; N, M : Big; First : U64; S, J : Big;
      Ok : in out Boolean) return Big
   is
      Count : Big := 0;
      P : U64 := First;
      Index : Big := J;
      R, R2 : U64;
      T, W, U : Big;
      --  The prime after Q (Q is far below U64 here).
      function Next (Q : U64) return U64 is (Sv.Next_Prime (Q).Value);
   begin
      while Ok and then To_Big (P) <= S loop
         R := Next (P);
         T := M * To_Big (P);
         while Ok and then T <= N loop
            if K = 2 then
               W := N / T;
               exit when To_Big (R) > W;
               Count := Count + Pi (W, Ok) - Index;
               R2 := R;
               while To_Big (R2) <= W loop
                  U := T * To_Big (R2) * To_Big (R2);
                  exit when U > N;
                  while U <= N loop
                     Count := Count + 1;
                     U := U * To_Big (R2);
                  end loop;
                  R2 := Next (R2);
               end loop;
            else
               W := Ar.Rootint (N / T, Small (K - 1));
               exit when To_Big (R) > W;
               Count := Count
                 + Omega_Rec (K - 1, N, T, R, W, Index + 1, Ok);
            end if;
            T := T * To_Big (P);
         end loop;
         P := R;
         Index := Index + 1;
      end loop;
      return Count;
   end Omega_Rec;
   --  omega_prime_count (K, X) for any X, given Least = Primorial (K)
   --  and Below = Primorial (K - 1): native through
   --  Big.Family_Counts.Omega_Prime_Count when X fits U64, else the
   --  recursion of PP.pm, whose prime counts reach X / Below; undefined
   --  where that is above U64 (or K is one).
   function Omega_Count (K : Natural; X, Least, Below : Big)
      return Optional_Big;
   function Omega_Count (K : Natural; X, Least, Below : Big)
      return Optional_Big
   is
      Ok : Boolean := True;
      Total : Big;
   begin
      if K = 0 then
         return Defined_Value (Small (if X >= 1 then 1 else 0));
      elsif Fits_U64 (X) then
         return Defined_Value (Fc.Omega_Prime_Count (Small (K), 1, X));
      elsif X < Least then
         return Defined_Value (0);
      elsif K = 1 or else X / Below > U64_Max then
         return Undefined;
      end if;
      Total := Omega_Rec (K, X, 1, 2, Ar.Rootint (X, Small (K)), 1, Ok);
      return (if Ok then Defined_Value (Total) else Undefined);
   end Omega_Count;
   --  The least X at or above Lower whose Count reaches N, given that
   --  Count (Lower - 1) is below N: the bracket Lower - 1 .. 2 * Lower
   --  doubles until its top reaches N, then it narrows to one integer:
   --  linear interpolation of the counts (aimed half a step below N) for
   --  two steps of three while the counts at the ends differ by two or
   --  more, else halving. Undefined where a count is undefined.
   generic
      with function Count (X : Big) return Optional_Big;
   function Least_Reaching (Lower, N : Big) return Optional_Big;
   function Least_Reaching (Lower, N : Big) return Optional_Big is
      Lo : Big := Lower - 1;
      Hi : Big := 2 * Lower;
      Rlo, Rhi, Mid : Big := 0;
      Steps : Natural := 0;
      R : Optional_Big := Count (Lo);
   begin
      if not R.Defined then
         return Undefined;
      end if;
      Rlo := R.Value;
      R := Count (Hi);
      loop
         if not R.Defined then
            return Undefined;
         end if;
         exit when R.Value >= N;
         Lo := Hi;
         Rlo := R.Value;
         Hi := 2 * Hi;
         R := Count (Hi);
      end loop;
      Rhi := R.Value;
      while Hi - Lo > 1 loop
         Steps := Steps + 1;
         if Rhi - Rlo >= 2 and then Steps mod 3 /= 0 then
            Mid := BI.Max
              (Lo + 1,
               BI.Min (Hi - 1,
                       Lo + (2 * (N - Rlo) - 1) * (Hi - Lo)
                            / (2 * (Rhi - Rlo))));
         else
            Mid := Lo + (Hi - Lo) / 2;
         end if;
         R := Count (Mid);
         if not R.Defined then
            return Undefined;
         elsif R.Value >= N then
            Hi := Mid;
            Rhi := R.Value;
         else
            Lo := Mid;
            Rlo := R.Value;
         end if;
      end loop;
      return Defined_Value (Hi);
   end Least_Reaching;
   --  The value of nth_almost_prime for K of one or more and an index
   --  that no longer reduces: native where it fits U64, else the least X
   --  above U64 whose almost prime count reaches N. Undefined where that
   --  search needs a prime count above U64.
   function Reduced_Almost (K : Natural; N : Big) return Optional_Big;
   function Reduced_Almost (K : Natural; N : Big) return Optional_Big is
      R : Int.Optional_U64;
      function Count (X : Big) return Optional_Big is (Almost_Count (K, X));
      function Search is new Least_Reaching (Count);
   begin
      if K = 1 then
         --  A prime above the nth prime limit needs prime counts above U64.
         return (if N > Nth_Prime_Index_Limit then Undefined
                 else Bc.Nth_Prime (N));
      elsif Fits_U64 (N) and then K < 64 then
         R := (if K = 2 then Nf.Nth_Semiprime (To_U64 (N))
               else Find_Almost (K, To_U64 (N)));
         if R.Defined then
            return Defined_Value (To_Big (R.Value));
         end if;
      end if;
      return Search (Larger (Two_64, Two ** K), N);
   end Reduced_Almost;
   function Nth_Almost_Prime (K, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N = 1 then
         return Defined_Value (Two ** Nat (K));
      elsif K = 0 then
         return Undefined;
      elsif K = 1 then
         return Reduced_Almost (1, N);
      elsif N < 8 then
         declare
            I : constant Positive := Nat (N);
         begin
            return Defined_Value
              (if K = 2 then Small (Semi (I))
               else Small (Triple (I)) * Two ** (Nat (K) - 3));
         end;
      end if;
      declare
         --  The largest index Kr not above K with First_Three (Kr) <= N.
         Kr : Natural := Nat (K);
         R : Optional_Big;
      begin
         if Fits_U64 (N) then
            if Kr > 49 and then To_U64 (N) < First_Three (49) then
               Kr := 49;
            end if;
            if Kr <= 49 then
               while To_U64 (N) < First_Three (Kr) loop
                  Kr := Kr - 1;
               end loop;
            end if;
         end if;
         if Kr = 0 then
            Kr := 1;
         end if;
         R := Reduced_Almost (Kr, N);
         if not R.Defined then
            return Undefined;
         end if;
         return Defined_Value (R.Value * Two ** (Nat (K) - Kr));
      end;
   end Nth_Almost_Prime;
   function Nth_Omega_Prime (K, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N = 1 then
         return Defined_Value (Primorial (Nat (K)));
      elsif K = 0 then
         return Undefined;
      elsif K = 1 then
         if Fits_U64 (N) then
            declare
               R : constant Int.Optional_U64 :=
                 Np.Nth_Prime_Power (To_U64 (N));
            begin
               if R.Defined then
                  return Defined_Value (To_Big (R.Value));
               end if;
            end;
         end if;
         --  A prime power above U64 needs prime counts above U64.
         return Undefined;
      end if;
      declare
         Kn : constant Natural := Nat (K);
         Least : constant Big := Primorial (Kn);
         Below : constant Big := Primorial (Kn - 1);
         function Count (X : Big) return Optional_Big is
           (Omega_Count (Kn, X, Least, Below));
         function Search is new Least_Reaching (Count);
      begin
         --  A value in U64 needs a primorial in U64.
         if Least <= U64_Max and then Fits_U64 (N) then
            declare
               R : constant Int.Optional_U64 :=
                 Nf.Nth_Omega_Prime (Kn, To_U64 (N));
            begin
               if R.Defined then
                  return Defined_Value (To_Big (R.Value));
               end if;
            end;
         end if;
         return Search (Larger (Least, Two_64), N);
      end;
   end Nth_Omega_Prime;
   function Powerful_Range_Supported (Low, High, K : BI.Big_Integer)
      return Boolean
   is
      Lo : constant Big := Larger (Low, 1);
   begin
      if High < Lo then
         return True;
      elsif K <= 1 then
         return High - Lo < Powerful_List_Limit;
      elsif K > Small (Ar.Logint (High, Two)) or else Fits_U64 (High) then
         return True;
      end if;
      return Ar.Rootint (High, K + 1) <= Powerful_Root_Limit;
   end Powerful_Range_Supported;
   subtype Real is Long_Long_Float;
   --  The nearest Real of X, through chunks of thirty bits.
   function To_Real (X : Big) return Real;
   function To_Real (X : Big) return Real is
      Chunk : constant Big := Two ** 30;
   begin
      if X < Chunk then
         return Real (BI.To_Integer (X));
      end if;
      return To_Real (X / Chunk) * 1_073_741_824.0
        + Real (BI.To_Integer (X mod Chunk));
   end To_Real;
   --  powerful.c and PP.pm: _pcg. Every K-powerful integer in Lo .. Hi
   --  as M * V**R, with R from 2K-1 down to K, V squarefree and prime to M
   --  above K. Hi is above U64, and the roots are within the limits.
   --  The integer roots come from Real estimates (Mf is M as a Real); the
   --  exact integer root decides wherever an estimate is within rounding
   --  error of an integer, so the Real values only skip and never choose.
   function Powerful_Walk (Lo, Hi : Big; K : Natural) return Vc.Int_Vector;
   function Powerful_Walk (Lo, Hi : Big; K : Natural) return Vc.Int_Vector is
      Result : Vc.Int_Vector;
      Lo_F : constant Real := To_Real (Lo);
      Hi_F : constant Real := To_Real (Hi);
      Table_Size : constant Natural :=
        Nat (Ar.Rootint (Hi, Small (K + 1)));
      --  Free (V) is true for the squarefree V in 1 .. Table_Size.
      Free : Mark_Array (1 .. Table_Size) := [others => True];
      --  Rounding allowance for an estimate of size E.
      function Slack (E : Real) return Real is (1.0E-3 + E * 1.0E-12);
      --  Floor of the R-th root of Hi / M.
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big;
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big is
         Est : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
      begin
         if abs (Est - Real'Rounding (Est)) < Slack (Est) then
            return Ar.Rootint (Hi / M, Small (R));
         end if;
         return Small (Natural (Real'Floor (Est)));
      end Root_Of;
      --  False when no V gives a value in Lo .. Hi at M * V**R.
      function Possible (Mf : Real; R : Natural) return Boolean;
      function Possible (Mf : Real; R : Natural) return Boolean is
         A_Hi : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
         A_Lo : constant Real :=
           (if Lo_F <= Mf then 0.0 else (Lo_F / Mf) ** (1.0 / Real (R)));
      begin
         return Real'Floor (A_Hi + Slack (A_Hi))
           >= Real'Ceiling (A_Lo - Slack (A_Hi));
      end Possible;
      procedure Walk (M : Big; Mf : Real; R : Natural);
      procedure Walk (M : Big; Mf : Real; R : Natural) is
         Beg : Big := 1;
         Ende : Big;
      begin
         if R <= K then
            if not Possible (Mf, R) then
               return;
            end if;
            Ende := Ar.Rootint (Hi / M, Small (R));
            if Lo > M then
               declare
                  Lom : constant Big := (Lo + M - 1) / M;
               begin
                  if Lom < Two ** R then
                     Beg := 2;
                  else
                     Beg := Ar.Rootint (Lom, Small (R));
                     if Beg ** R /= Lom then
                        Beg := Beg + 1;
                     end if;
                  end if;
               end;
            end if;
            while Beg <= Ende loop
               Result.Append (M * Beg ** R);
               Beg := Beg + 1;
            end loop;
            return;
         end if;
         Ende := Root_Of (M, Mf, R);
         for V in 1 .. Nat (Ende) loop
            if Free (V)
              and then (M = 1 or else Ar.Gcd (M, Small (V)) = 1)
            then
               Walk (M * Small (V) ** R, Mf * Real (V) ** R, R - 1);
            end if;
         end loop;
      end Walk;
   begin
      for P in 2 .. Table_Size loop
         exit when P > Table_Size / P;
         for J in 1 .. Table_Size / (P * P) loop
            Free (J * P * P) := False;
         end loop;
      end loop;
      Walk (1, 1.0, 2 * K - 1);
      Sorting.Sort (Result);
      return Result;
   end Powerful_Walk;
   --  Count a supported above-U64 range with the same nested-root
   --  decomposition as Powerful_Walk, retaining no generated values.
   function Powerful_Walk_Count
     (Lo, Hi : Big; K : Natural) return Big
     with Pre => Lo >= 0 and then Hi >= Lo and then K >= 2;
   function Powerful_Walk_Count
     (Lo, Hi : Big; K : Natural) return Big
   is
      Lo_F : constant Real := To_Real (Lo);
      Hi_F : constant Real := To_Real (Hi);
      Table_Size : constant Natural := Nat (Ar.Rootint (Hi, Small (K + 1)));
      Free : Mark_Array (1 .. Table_Size) := [others => True];
      Total : Big := 0;
      function Slack (E : Real) return Real;
      function Slack (E : Real) return Real is (1.0E-3 + E * 1.0E-12);
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big;
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big is
         Est : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
      begin
         if abs (Est - Real'Rounding (Est)) < Slack (Est) then
            return Ar.Rootint (Hi / M, Small (R));
         end if;
         return Small (Natural (Real'Floor (Est)));
      end Root_Of;
      function Possible (Mf : Real; R : Natural) return Boolean;
      function Possible (Mf : Real; R : Natural) return Boolean is
         A_Hi : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
         A_Lo : constant Real :=
           (if Lo_F <= Mf then 0.0 else (Lo_F / Mf) ** (1.0 / Real (R)));
      begin
         return Real'Floor (A_Hi + Slack (A_Hi))
           >= Real'Ceiling (A_Lo - Slack (A_Hi));
      end Possible;
      procedure Walk (M : Big; Mf : Real; R : Natural);
      procedure Walk (M : Big; Mf : Real; R : Natural) is
         Beg : Big := 1;
         Ende : Big;
      begin
         if R <= K then
            if not Possible (Mf, R) then
               return;
            end if;
            Ende := Ar.Rootint (Hi / M, Small (R));
            if Lo > M then
               declare
                  Lom : constant Big := (Lo + M - 1) / M;
               begin
                  if Lom < Two ** R then
                     Beg := 2;
                  else
                     Beg := Ar.Rootint (Lom, Small (R));
                     if Beg ** R /= Lom then
                        Beg := Beg + 1;
                     end if;
                  end if;
               end;
            end if;
            if Ende >= Beg then
               Total := Total + Ende - Beg + 1;
            end if;
            return;
         end if;
         Ende := Root_Of (M, Mf, R);
         for V in 1 .. Nat (Ende) loop
            if Free (V)
              and then (M = 1 or else Ar.Gcd (M, Small (V)) = 1)
            then
               Walk (M * Small (V) ** R, Mf * Real (V) ** R, R - 1);
            end if;
         end loop;
      end Walk;
   begin
      for P in 2 .. Table_Size loop
         exit when P > Table_Size / P;
         for J in 1 .. Table_Size / (P * P) loop
            Free (J * P * P) := False;
         end loop;
      end loop;
      Walk (1, 1.0, 2 * K - 1);
      return Total;
   end Powerful_Walk_Count;
   function Powerful_Numbers
     (Low, High : BI.Big_Integer; K : BI.Big_Integer := 2)
      return Math_Prime_Util.Vec.Int_Vector
   is
      Lo : constant Big := Larger (Low, 1);
      Result : Vc.Int_Vector;
   begin
      if High < Lo then
         return Result;
      elsif K <= 1 then
         declare
            I : Big := Lo;
         begin
            while I <= High loop
               Result.Append (I);
               I := I + 1;
            end loop;
         end;
      elsif K > Small (Ar.Logint (High, Two)) then
         if Lo = 1 then
            Result.Append (1);
         end if;
      elsif Fits_U64 (High) then
         declare
            Native : constant Nf.Family_Vectors.Vector :=
              Nf.Powerful_Numbers (To_U64 (Lo), To_U64 (High), To_U64 (K));
         begin
            for I in 0 .. Natural (Native.Length) - 1 loop
               Result.Append (To_Big (Native.Element (I)));
            end loop;
         end;
      else
         Result := Powerful_Walk (Lo, High, Nat (K));
      end if;
      return Result;
   end Powerful_Numbers;
   function Powerful_Numbers (High : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector is
     (Powerful_Numbers (1, High, 2));
   --  Most values that one window of Powerful_Above_U64 is sized to hold.
   Powerful_Window_Values : constant := 65_536;
   --  Largest factor by which one estimate moves away from its start.
   Powerful_Growth_Limit : constant Real := 4_294_967_296.0;
   --  An integer near a nonnegative X: exact below 2**30, and within a
   --  relative error of 2**(-30) above; only estimates use it.
   function From_Real (X : Real) return Big
     with Pre => X >= 0.0;
   function From_Real (X : Real) return Big is
     (if X < 1_073_741_824.0 then Small (Natural (Real'Floor (X)))
      else From_Real (X / 1_073_741_824.0) * Two ** 30);
   --  The N-th K-powerful integer where it is above U64. Low is a point
   --  with the exact count Count of K-powerful integers in 1 .. Low (first
   --  2**64 - 1 and the native count). The count grows as X**(1/K), so the
   --  point with the count Target is near Low * (Target / Count)**K. While
   --  more than Powerful_Window_Values integers remain, a step goes to the
   --  estimate for an index a margin below N and counts Low + 1 .. Estimate
   --  exactly; the step is halved toward Low while that count reaches N.
   --  Then windows above Low, sized by the same estimate, are listed one at
   --  a time (each list is released after use) until one holds the index.
   --  Constraint_Error where the window that holds the value is not within
   --  Powerful_Range_Supported.
   --  An upper bound of the count of K-powerful integers in 1 .. X, where
   --  X = (Powerful_Root_Limit + 1)**(K + 1) - 1 is the largest High that
   --  Powerful_Range_Supported accepts. A K-powerful N up to X is r**K * s
   --  with r = rad (N) at most R = X**(1/K), at most T primes in r (the
   --  primorial of T is at most R), and s a product of those primes with
   --  at most L = log2 (X) factors. So the count is at most
   --  R * Binomial (L + T, T); R and L are rounded up.
   function Powerful_Count_Bound (K : Natural) return Big
     with Pre => K >= 2;
   function Powerful_Count_Bound (K : Natural) return Big is
      type Prime_Table is array (1 .. 16) of Positive;
      Primes : constant Prime_Table :=
        [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53];
      --  2**24 is above Powerful_Root_Limit + 1.
      L : constant Big := Small (24 * (K + 1));
      Root : constant Big := From_Real
        (Exp (Real (K + 1) / Real (K)
              * Log (Real (Powerful_Root_Limit + 1)))) + 1;
      Primorial : Big := 1;
      Choose : Big := 1;
      T : Natural := 0;
   begin
      for P of Primes loop
         exit when Primorial * Small (P) > Root;
         Primorial := Primorial * Small (P);
         T := T + 1;
         Choose := Choose * (L + Small (T)) / Small (T);
      end loop;
      return Root * Choose;
   end Powerful_Count_Bound;
   function Powerful_Above_U64 (N : Big; K : Natural) return Big
     with Pre => K >= 2 and then N > 3;
   function Powerful_Above_U64 (N : Big; K : Natural) return Big is
      Kb : constant Big := Small (K);
      Low : Big := Two_64 - 1;
      --  The native count includes one; no integer above one reaches U64
      --  when K is above 63.
      Count : Big :=
        (if K > 63 then 1 else To_Big (Nf.Powerful_Count (U64'Last, U64 (K))));
      Rest, Est, High : Big;
      Total : Big := 0;
      Moved : Boolean;
      --  A point above Low whose count is near Target (above Count).
      function Estimate (Target : Big) return Big;
      function Estimate (Target : Big) return Big is
         Ratio : constant Real := To_Real (Target) / To_Real (Count);
         Factor : constant Real :=
           (if Real (K) * Log (Ratio) >= Log (Powerful_Growth_Limit)
            then Powerful_Growth_Limit else Ratio ** K);
      begin
         return Low + Larger
           (From_Real (To_Real (Low) * Real'Max (Factor - 1.0, 0.0)), 1);
      end Estimate;
   begin
      --  No supported window holds a value whose index is above the bound;
      --  the search past that bound would not end in time.
      if N > Powerful_Count_Bound (K) then
         Unsupported ("nth_powerful: index above the supported range");
      end if;
      loop
         Rest := N - Count;
         Moved := False;
         if Rest > Powerful_Window_Values then
            Est := Estimate (N - Rest / 32 - 1_024);
            while Est > Low loop
               if Powerful_Range_Supported (Low + 1, Est, Kb) then
                  Total := Count + Powerful_Walk_Count (Low + 1, Est, K);
                  exit when Total < N;
               end if;
               Est := Low + (Est - Low) / 2;
            end loop;
            if Est > Low then
               Low := Est;
               Count := Total;
               Moved := True;
            end if;
         end if;
         if not Moved then
            Rest := (if Rest > Powerful_Window_Values
                     then Small (Powerful_Window_Values) else Rest);
            High := Estimate (Count + Rest + Rest / 4 + 16);
            while not Powerful_Range_Supported (Low + 1, High, Kb)
              and then High - Low > 1
            loop
               High := Low + (High - Low) / 2;
            end loop;
            if not Powerful_Range_Supported (Low + 1, High, Kb) then
               Unsupported ("nth_powerful: roots above the limit");
            end if;
            declare
               Found : constant Vc.Int_Vector :=
                 Powerful_Numbers (Low + 1, High, Kb);
               Size : constant Big := Small (Natural (Found.Length));
            begin
               if Size >= N - Count then
                  return Found.Element (Nat (N - Count));
               end if;
               Count := Count + Size;
               Low := High;
            end;
         end if;
      end loop;
   end Powerful_Above_U64;
   function Nth_Powerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif K <= 1 or else N <= 1 then
         return Defined_Value (N);
      elsif N = 2 then
         return Defined_Value (Two ** Nat (K));
      elsif N = 3 then
         return Defined_Value (Two ** (Nat (K) + 1));
      end if;
      declare
         Kn : constant Natural := Nat (K);
         Native : Int.Optional_U64;
      begin
         if Fits_U64 (N) then
            Native := Nf.Nth_Powerful (To_U64 (N), U64 (Kn));
            if Native.Defined then
               return Defined_Value (To_Big (Native.Value));
            end if;
         end if;
         return Defined_Value (Powerful_Above_U64 (N, Kn));
      end;
   end Nth_Powerful;
end Math_Prime_Util.Big.Family_Nth;
