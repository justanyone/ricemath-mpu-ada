with Ada.Containers;
with Ada.Containers.Vectors;
with Ada.Numerics.Generic_Elementary_Functions;
with Math_Prime_Util.Count.Lmo;
with Math_Prime_Util.Sieve;
with Ada.Containers;

package body Math_Prime_Util.Count is
   use type U128;

   Max_Prime : constant U64 := 18_446_744_073_709_551_557;

   function Prefix_Sum (High : U64) return U128
     with SPARK_Mode => Off;

   --  The tables V and S live on the heap (container vectors), so the
   --  result does not depend on the stack size of the calling task.
   function Prefix_Sum (High : U64) return U128
     with SPARK_Mode => Off
   is
      N : constant U64 := U64'Min (High, Max_Prime);
   begin
      if N < 2 then
         return 0;
      end if;
      declare
         R : constant U64 := Int.Sqrtint (N);
         R2 : constant U64 := R + N / (R + 1);
         package Value_Vectors is new Ada.Containers.Vectors (Natural, U64);
         package Sum_Vectors is new Ada.Containers.Vectors (Natural, U128);
         V : Value_Vectors.Vector;
         S : Sum_Vectors.Vector;
         A, B, J : U64;
         Sp : U128;
      begin
         if R2 >= U64 (Ada.Containers.Count_Type'Last) then
            --  The tables cannot be allocated: a real lack of memory.
            raise Storage_Error;
         end if;
         V.Append (0, Ada.Containers.Count_Type (R2 + 1));
         S.Append (0, Ada.Containers.Count_Type (R2 + 1));
         for K in U64 range 1 .. R2 loop
            V (Natural (K)) := (if K <= R then K else N / (R2 - K + 1));
            S (Natural (K)) := (U128 (V (Natural (K))) + 1) / 2 *
              U128 (V (Natural (K)) or 1) - 1;
         end loop;
         for P in U64 range 2 .. R loop
            if S (Natural (P)) > S (Natural (P - 1)) then
               Sp := S (Natural (P - 1));
               J := R2;
               while J > 1 and then V (Natural (J)) >= P * P loop
                  A := V (Natural (J));
                  B := A / P;
                  if A > R then
                     A := R2 - N / A + 1;
                  end if;
                  if B > R then
                     B := R2 - N / B + 1;
                  end if;
                  S (Natural (A)) := S (Natural (A)) -
                    U128 (P) * (S (Natural (B)) - Sp);
                  J := J - 1;
               end loop;
            end if;
         end loop;
         return S (Natural (R2));
      end;
   end Prefix_Sum;

   function Sum_Primes (Low, High : U64) return Int.Optional_U64
     with SPARK_Mode => Off
   is
      --  The existing sieve uses Ada containers outside the SPARK subset.
      Last : constant U64 := U64'Min (High, Max_Prime);
      Sum : U128 := 0;
   begin
      if Low > Last or else Last < 2 then
         return (Defined => True, Value => 0);
      elsif Low <= 2 and then Last >= 29_505_444_491 then
         return (Defined => False);
      elsif Low > 2 and then Last - Low < 50_000_000 then
         declare
            Primes : constant Sieve.Prime_Vectors.Vector :=
              Sieve.Primes (Low, Last);
         begin
            for I in Primes.First_Index .. Primes.Last_Index loop
               Sum := Sum + U128 (Primes.Element (I));
            end loop;
         end;
      elsif Low <= 2 then
         Sum := Prefix_Sum (Last);
      else
         Sum := Prefix_Sum (Last) - Prefix_Sum (Low - 1);
      end if;
      if Sum > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (Defined => True, Value => U64 (Sum));
   end Sum_Primes;

   function Sum_Primes (High : U64) return Int.Optional_U64 is
   begin
      return Sum_Primes (0, High);
   end Sum_Primes;

   function Prime_Count (High : U64) return U64 is
   begin
      --  constants.h: MPU_MAX_PRIME and MPU_MAX_PRIME_IDX. There are no
      --  further primes representable by U64 past this endpoint.
      if High >= Max_Prime then
         return Nth_Prime_Limit;
      end if;
      return Lmo.Count (High);
   end Prime_Count;

   function Prime_Count (Low, High : U64) return U64
     with SPARK_Mode => Off
   is
   begin
      if Low > High or else High < 2 then
         return 0;
      elsif High - Low <= 100_000 then
         --  prime_counts.c: prime_count_range selects a direct prime walk
         --  for a narrow interval (at most 100_001 integers), avoiding two
         --  prefix counts. The segmented sieve is that walk.
         return U64 (Sieve.Primes (Low, High).Length);
      elsif Low <= 2 then
         return Prime_Count (High);
      end if;
      return Prime_Count (High) - Prime_Count (Low - 1);
   end Prime_Count;

   --  legendre_phi.c: _s4 and tablephi. Period (R) = phi (R, 4), the
   --  count of 1 .. R prime to 2 * 3 * 5 * 7 = 210, for R in 0 .. 209.
   type Period_Table is array (U64 range 0 .. 209) of U64;

   function Make_Period return Period_Table;

   function Make_Period return Period_Table is
      Table : Period_Table := [others => 0];
      Count : U64 := 0;
   begin
      for R in Period_Table'Range loop
         if R mod 2 /= 0 and then R mod 3 /= 0 and then R mod 5 /= 0
           and then R mod 7 /= 0
         then
            Count := Count + 1;
         end if;
         Table (R) := Count;
      end loop;
      return Table;
   end Make_Period;

   Period : constant Period_Table := Make_Period;

   --  phi (V, 4): 48 values prime to 210 in each full period.
   function Phi4 (V : U64) return U64 is
     (V / 210 * 48 + Period (V mod 210));

   --  legendre_phi.c: tablephi. phi (V, K) for K <= 6 in a few
   --  divisions; 11 * 13 = 143.
   function Table_Phi (V : U64; K : Natural) return U64
     with Pre => K <= 6;

   function Table_Phi (V : U64; K : Natural) return U64 is
   begin
      if K = 0 then
         return V;
      elsif K = 1 then
         return V - V / 2;
      elsif K = 2 then
         return V - V / 2 - V / 3 + V / 6;
      elsif K = 3 then
         return V - V / 2 - V / 3 - V / 5 + V / 6 + V / 10 + V / 15
           - V / 30;
      elsif K = 4 then
         return Phi4 (V);
      elsif K = 5 then
         return Phi4 (V) - Phi4 (V / 11);
      end if;
      return Phi4 (V) - Phi4 (V / 11) - Phi4 (V / 13) + Phi4 (V / 143);
   end Table_Phi;

   --  legendre_phi.c: _phi3 and phi_recurse. phi (X, A) for 7 <= A with
   --  at least A + 1 primes in Primes (all primes up to its last one).
   --  phi (v, k) = phi (v, 6) - sum over i in 7 .. k of
   --  phi (v / p_i, i - 1); a term is 1 once v / p_i < p_i. A value
   --  below p_(k + 1)**2 that the primes cover is pi (v) - k + 1. The
   --  store keeps phi (v, k) for small v and k <= 511, indexed by
   --  phi (v, 4) - 1 (phi (v, k) for k >= 4 only changes at values prime
   --  to 210). It is a local vector: nothing is kept between calls.
   function Phi_Walk
     (X : U64; A : Natural; Primes : Sieve.Prime_Vectors.Vector)
      return U64
     with SPARK_Mode => Off;

   function Phi_Walk
     (X : U64; A : Natural; Primes : Sieve.Prime_Vectors.Vector)
      return U64
     with SPARK_Mode => Off
   is
      First : constant Natural := Primes.First_Index;
      Covered : constant U64 := Primes.Last_Element;
      --  legendre_phi.c: PHICACHEA (512 rows) and phidata_create, which
      --  stores v up to x**(1/2.70); x**(3/8) is used here. At most
      --  2**22 entries (32 MiB).
      Store_Last : constant Natural := Natural'Min (A, 511);
      Rows : constant U64 := U64 (Store_Last - 6);
      Reach : constant U64 :=
        U64'Max (256, Int.Rootint (X, 8) ** 3);
      Cols : constant U64 := U64'Min (Phi4 (Reach), 2 ** 22 / Rows);
      Store : Sieve.Prime_Vectors.Vector :=
        Sieve.Prime_Vectors.To_Vector
          (New_Item => 0,
           Length => Ada.Containers.Count_Type (Rows * Cols));

      function P (K : Positive) return U64 is
        (Primes.Element (First + K - 1));

      --  Primes up to V, for V <= Covered.
      function Pi_Small (V : U64) return U64;

      function Pi_Small (V : U64) return U64 is
         Lo : Natural := First;
         Hi : Natural := Primes.Last_Index + 1;
         Mid : Natural;
      begin
         while Lo < Hi loop
            Mid := Lo + (Hi - Lo) / 2;
            if Primes.Element (Mid) <= V then
               Lo := Mid + 1;
            else
               Hi := Mid;
            end if;
         end loop;
         return U64 (Lo - First);
      end Pi_Small;

      function Phi (V : U64; K : Natural) return U64;

      function Phi (V : U64; K : Natural) return U64 is
         Slot : Natural := 0;
         Stored : Boolean := False;
         Sum, Q : U64;
      begin
         if V < P (K + 1) then
            return (if V = 0 then 0 else 1);
         elsif K <= 6 then
            return Table_Phi (V, K);
         elsif V <= Covered and then V / P (K + 1) < P (K + 1) then
            return Pi_Small (V) - U64 (K) + 1;
         end if;
         if K <= Store_Last and then Phi4 (V) - 1 < Cols then
            Slot := Natural (U64 (K - 7) * Cols + Phi4 (V) - 1);
            Stored := True;
            Sum := Store.Element (Slot);
            if Sum /= 0 then
               return Sum;
            end if;
         end if;
         Sum := Table_Phi (V, 6);
         for I in 7 .. K loop
            Q := V / P (I);
            if Q < P (I) then
               Sum := Sum - U64 (K - I + 1);
               exit;
            end if;
            Sum := Sum - Phi (Q, I - 1);
         end loop;
         if Stored then
            Store.Replace_Element (Slot, Sum);
         end if;
         return Sum;
      end Phi;
   begin
      return Phi (X, A);
   end Phi_Walk;

   --  legendre_phi.c: legendre_phi. Chooses the method for 7 <= A < X.
   --  With p_(A + 1) above the square root of X the result comes from
   --  the prime count; otherwise Phi_Walk runs on the first A + 1
   --  primes, sieved up to the larger of p_(A + 1) and
   --  min (sqrt (X), 2**20).
   function Phi_Large (X : U64; A : Natural) return U64
     with SPARK_Mode => Off,
          Pre => A >= 7 and then U64 (A) < X;

   function Phi_Large (X : U64; A : Natural) return U64
     with SPARK_Mode => Off
   is
      Root : constant U64 := Int.Sqrtint (X);
      Small_Limit : constant U64 := 2 ** 20;
      Primes : Sieve.Prime_Vectors.Vector :=
        Sieve.Primes (U64'Min (Root, Small_Limit));
      Pi_X : U64;
   begin
      if Natural (Primes.Length) <= A then
         if Root <= Small_Limit or else U64 (A) >= Prime_Count (Root) then
            --  p_(A + 1) > Root, so X < p_(A + 1)**2.
            Pi_X := Prime_Count (X);
            return (if U64 (A) >= Pi_X then 1 else Pi_X - U64 (A) + 1);
         end if;
         Primes := Sieve.Primes (Nth_Prime (U64 (A) + 1));
      end if;
      return Phi_Walk (X, A, Primes);
   end Phi_Large;

   function Legendre_Phi (X : U64; A : Natural) return U64 is
   begin
      if X = 0 or else A = 0 then
         return X;
      elsif U64 (A) >= X then
         --  p_A > A >= X: only 1 has no prime factor among them.
         return 1;
      elsif A <= 6 then
         return Table_Phi (X, A);
      end if;
      return Phi_Large (X, A);
   end Legendre_Phi;

   function Nth_Prime (N : U64) return U64
     with SPARK_Mode => Off
   is
      --  Count primes up to the approximation A, then walk with a
      --  segmented sieve in the direction of N. The walk is short:
      --  the approximation is within a few thousand of the answer.
      Window : constant U64 := 65_536;
      C : U64;
      A, Lo, Hi : U64;
   begin
      if N = Nth_Prime_Limit then
         return Max_Prime;
      elsif N < 306 then
         --  The approximations call Nth_Prime for small N.
         declare
            Ps : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (2_100);
         begin
            return Ps.Element (Ps.First_Index + Natural (N - 1));
         end;
      end if;
      A := Nth_Prime_Approx (N);
      C := Prime_Count (A);
      if C < N then
         Lo := A + 1;
         loop
            Hi := Lo + U64'Min (Window - 1, U64'Last - Lo);
            declare
               Ps : constant Sieve.Prime_Vectors.Vector :=
                 Sieve.Primes (Lo, Hi);
            begin
               if C + U64 (Ps.Length) >= N then
                  return Ps.Element (Ps.First_Index + Natural (N - C - 1));
               end if;
               C := C + U64 (Ps.Length);
            end;
            Lo := Hi + 1;
         end loop;
      else
         --  C primes are <= A; drop the largest until fewer than N.
         Hi := A;
         loop
            Lo := (if Hi > Window then Hi - Window + 1 else 2);
            declare
               Ps : constant Sieve.Prime_Vectors.Vector :=
                 Sieve.Primes (Lo, Hi);
               Len : constant U64 := U64 (Ps.Length);
            begin
               if C - Len < N then
                  return Ps.Element
                    (Ps.First_Index + Natural (N - (C - Len) - 1));
               end if;
               C := C - Len;
            end;
            Hi := Lo - 1;
         end loop;
      end if;
   end Nth_Prime;
   subtype Wide is Long_Long_Float;
   package Ef is new Ada.Numerics.Generic_Elementary_Functions (Wide);
   use Ef;

   function Li (X : Wide) return Wide;

   function Li (X : Wide) return Wide is
      L : constant Wide := Log (X);
      Term : Wide := L;
      Sum : Wide := 0.577215664901532860606512090082402431 + Log (L);
      Old : Wide;
   begin
      --  real.c: _Ei positive series, evaluated at log (x).
      for K in 1 .. 1_000 loop
         Old := Sum;
         Sum := Sum + Term / Wide (K);
         exit when Sum = Old;
         Term := Term * L / Wide (K + 1);
      end loop;
      return Sum;
   end Li;

   function Prime_Count_Lower (High : U64) return U64 is
      X : constant Wide := Wide (High);
      L, L2, A, Value : Wide;
   begin
      if High < 33_000 then
         return Prime_Count (High);
      end if;
      L := Log (X);
      L2 := L * L;
      if High <= 300_070 then
         A := (if High < 69_720 then 905.0
               elsif High < 70_120 then 961.0
               elsif High < 88_800 then 918.2
               elsif High < 176_000 then 887.7
               elsif High < 299_270 then 839.46 else 846.66);
         Value := X / (L - 1.0 - 1.0 / L - 2.975666 / L2
                       - 13.024334 / (L * L2) + A / (L2 * L2));
      elsif High < 4_000_000_000 then
         A := (if High < 303_000 then 5.0
               elsif High < 1_100_000 then -7.0
               elsif High < 4_500_000 then -37.0
               elsif High < 10_200_000 then -70.0
               elsif High < 36_900_000 then -53.0
               elsif High < 38_100_000 then -29.0 else -84.0);
         Value := Li (X) - Sqrt (X) / L * (1.94 + 2.50 / L + A / L2);
      else
         Value := Li (X) - 2.0 * Sqrt (X) / L;
      end if;
      return U64 (Wide'Ceiling (Value));
   end Prime_Count_Lower;

   function Prime_Count_Upper (High : U64) return U64 is
      X : constant Wide := Wide (High);
      L, A, Value : Wide;
      type Threshold is record
         N : U64;
         A : Float;
      end record;
      type Threshold_Array is array (Positive range <>) of Threshold;
      --  prime_counts.c: _upper_thresh, including C float rounding.
      Bounds : constant Threshold_Array :=
        [(59_000, 2.48), (355_991, 2.54), (3_550_000, 2.51),
         (3_560_000, 2.49), (5_000_000, 2.48), (8_000_000, 2.47),
         (13_000_000, 2.46), (18_000_000, 2.45), (31_000_000, 2.44),
         (41_000_000, 2.43), (48_000_000, 2.42), (119_000_000, 2.41),
         (182_000_000, 2.40), (192_000_000, 2.395),
         (213_000_000, 2.390), (271_000_000, 2.385),
         (322_000_000, 2.380), (400_000_000, 2.375),
         (510_000_000, 2.370), (682_000_000, 2.367),
         (2_953_652_287, 2.362)];
   begin
      if High < 33_000 then
         return Prime_Count (High);
      end if;
      L := Log (X);
      if High <= 821_800_000 then
         A := 2.334;
         for B of Bounds loop
            if High < B.N then
               A := Wide (B.A);
               exit;
            end if;
         end loop;
         Value := X / L * (1.0 + 1.0 / L + A / (L * L));
      elsif High < 101_260_000_000 then
         A := (if High < 1_100_000_000 then 0.032
               elsif High < 10_010_000_000 then 0.027 else 0.021);
         Value := Li (X) - A * L * Sqrt (X) / 25.132741228718345907701147;
      else
         Value := Li (X);
      end if;
      return U64 (Wide'Floor (Value));
   end Prime_Count_Upper;

   --  real.c: RiemannR and riemann_zeta_table (zeta minus one).
   type Real_Array is array (Natural range <>) of Wide;
   Zeta_Table : constant Real_Array :=
     [0.6449340668482264364724151666460251892,
      0.2020569031595942853997381615114499908,
      0.0823232337111381915160036965411679028,
      0.0369277551433699263313654864570341681,
      0.0173430619844491397145179297909205279,
      0.0083492773819228268397975498497967596,
      0.0040773561979443393786852385086524653,
      0.0020083928260822144178527692324120605,
      0.0009945751278180853371459589003190170,
      0.0004941886041194645587022825264699365,
      0.0002460865533080482986379980477396710,
      0.0001227133475784891467518365263573957,
      0.0000612481350587048292585451051353337,
      0.0000305882363070204935517285106450626,
      0.0000152822594086518717325714876367220,
      0.0000076371976378997622736002935630292,
      0.0000038172932649998398564616446219397,
      0.0000019082127165539389256569577951013,
      0.0000009539620338727961131520386834493,
      0.0000004769329867878064631167196043730,
      0.0000002384505027277329900036481867530,
      0.0000001192199259653110730677887188823,
      0.0000000596081890512594796124402079358,
      0.0000000298035035146522801860637050694,
      0.0000000149015548283650412346585066307,
      0.0000000074507117898354294919810041706,
      0.0000000037253340247884570548192040184,
      0.0000000018626597235130490064039099454,
      0.0000000009313274324196681828717647350,
      0.0000000004656629065033784072989233251,
      0.0000000002328311833676505492001455976,
      0.0000000001164155017270051977592973835,
      0.0000000000582077208790270088924368599,
      0.0000000000291038504449709968692942523,
      0.0000000000145519218910419842359296322,
      0.0000000000072759598350574810145208690,
      0.0000000000036379795473786511902372363,
      0.0000000000018189896503070659475848321,
      0.0000000000009094947840263889282533118,
      0.0000000000004547473783042154026799112,
      0.0000000000002273736845824652515226821,
      0.0000000000001136868407680227849349105,
      0.0000000000000568434198762758560927718,
      0.0000000000000284217097688930185545507,
      0.0000000000000142108548280316067698343,
      0.00000000000000710542739521085271287735,
      0.00000000000000355271369133711367329847,
      0.00000000000000177635684357912032747335,
      0.000000000000000888178421093081590309609,
      0.000000000000000444089210314381336419777,
      0.000000000000000222044605079804198399932,
      0.000000000000000111022302514106613372055,
      0.0000000000000000555111512484548124372374,
      0.0000000000000000277555756213612417258163,
      0.0000000000000000138777878097252327628391];

   function Riemann_R (X : Wide; Epsilon : Wide) return Wide;

   function Riemann_R (X : Wide; Epsilon : Wide) return Wide is
      L : constant Wide := Log (X);
      Part : Wide := 1.0;
      Sum : Wide := 1.0;
      Correction : Wide := 0.0;
      Z, Term, Adjusted, Next : Wide;
   begin
      for K in 1 .. 10_000 loop
         Z := (if K - 1 <= Zeta_Table'Last then Zeta_Table (K - 1)
               else 2.0 ** (-Integer (K + 1)));
         Part := Part * L / Wide (K);
         Term := Part / (Wide (K) * (1.0 + Z));
         Adjusted := Term - Correction;
         Next := Sum + Adjusted;
         Correction := (Next - Sum) - Adjusted;
         exit when abs (Next - Sum) <= Epsilon;
         Sum := Next;
      end loop;
      return Sum;
   end Riemann_R;

   function Prime_Count_Approx (High : U64) return U64 is
   begin
      if High < 3_000_000 then
         return Prime_Count (High);
      end if;
      return U64 (Wide'Floor
        (Riemann_R (Wide (High), 1.0E-6) + 0.5));
   end Prime_Count_Approx;

   procedure Simple_Nth_Limits (N : U64; Lo, Hi : out U64);

   procedure Simple_Nth_Limits (N : U64; Lo, Hi : out U64) is
      X : constant Wide := Wide (N);
      L : constant Wide := Log (X);
      Ll : constant Wide := Log (L);
      A : constant Wide :=
        (if N < 228 then 0.6483 elsif N < 948 then 0.8032
         elsif N < 2_195 then 0.8800 elsif N < 39_017 then 0.9019
         else 0.9484);
   begin
      Lo := U64 (Wide'Floor (X * (L + Ll - 1.0 + (Ll - 2.10) / L)));
      Hi := U64 (Wide'Floor (X * (L + Ll - A)));
   end Simple_Nth_Limits;

   function Nth_Prime_Lower (N : U64) return U64 is
      package Df is new Ada.Numerics.Generic_Elementary_Functions
        (Long_Float);
      X : constant Long_Float := Long_Float (N);
      L, Ll, B, Value : Long_Float;
      Lo, Hi, Mid : U64;
   begin
      if N < 306 then
         return Nth_Prime (N);
      elsif N >= 425_656_284_035_217_743 then
         return Max_Prime;
      elsif N < 2_000_000 then
         Simple_Nth_Limits (N, Lo, Hi);
         while Lo < Hi loop
            Mid := Lo + (Hi - Lo) / 2;
            if Prime_Count_Upper (Mid) < N then
               Lo := Mid + 1;
            else
               Hi := Mid;
            end if;
         end loop;
         return Lo;
      end if;
      L := Df.Log (X);
      Ll := Df.Log (L);
      B := (if N < 56_000_000 then 11.200 else 11.50800000002);
      Value := X * (L + Ll - 1.0 + (Ll - 2.0) / L
                    - (Ll * Ll - 6.0 * Ll + B) / (2.0 * L * L));
      if Value >= Long_Float (Max_Prime) then
         return Max_Prime;
      end if;
      return U64 (Long_Float'Ceiling (Value));
   end Nth_Prime_Lower;

   function Nth_Prime_Upper (N : U64) return U64 is
      X : constant Wide := Wide (N);
      L, Ll, C, D, Value : Wide;
      Lo, Hi, Mid : U64;
   begin
      if N < 306 then
         return Nth_Prime (N);
      elsif N >= 425_656_284_035_217_743 then
         return Max_Prime;
      elsif N < 15_360 then
         Simple_Nth_Limits (N, Lo, Hi);
         while Lo < Hi loop
            Mid := Lo + (Hi - Lo) / 2;
            if Prime_Count_Lower (Mid) < N then
               Lo := Mid + 1;
            else
               Hi := Mid;
            end if;
         end loop;
         return Lo;
      end if;
      L := Log (X);
      Ll := Log (L);
      if N >= 46_254_381 then
         C := 2.0;
         D := 10.667;
      elsif N >= 8_009_824 then
         C := 2.0;
         D := 10.273;
      elsif N >= 5_450_000 then
         C := 2.0;
         D := 10.1335;
      elsif N >= 3_906_280 then
         C := 1.67;
         D := 20.2675;
      elsif N >= 2_110_840 then
         C := 2.51;
         D := -5.5714;
      elsif N >= 876_700 then
         C := 2.49;
         D := -4.5129;
      elsif N >= 688_382 then
         C := 3.31;
         D := -26.3858;
      elsif N >= 575_750 then
         C := -0.79;
         D := 83.5215;
      elsif N >= 467_650 then
         C := 0.93;
         D := 37.1597;
      elsif N >= 382_440 then
         C := 2.92;
         D := -15.4768;
      elsif N >= 301_130 then
         C := 5.92;
         D := -91.3415;
      elsif N >= 138_630 then
         C := 2.01;
         D := 7.2842;
      elsif N >= 85_820 then
         C := 2.07;
         D := 5.2103;
      elsif N >= 39_016 then
         C := 2.76;
         D := -11.5918;
      elsif N >= 31_490 then
         C := 1.49;
         D := 15.1821;
      elsif N >= 25_070 then
         C := 11.89;
         D := -197.8951;
      elsif N >= 15_359 then
         C := 4.8;
         D := -51.5928;
      else
         C := 3.92;
         D := -33.3994;
      end if;
      Value := X * (L + Ll - 1.0 + (Ll - C) / L
                    - (Ll * Ll - 6.0 * Ll + D) / (2.0 * L * L));
      if Value >= Wide (Max_Prime) then
         return Max_Prime;
      end if;
      return U64 (Wide'Floor (Value));
   end Nth_Prime_Upper;

   function Nth_Prime_Approx (N : U64) return U64 is
      X : constant Wide := Wide (N);
      T, Dn, Term, Old_Term : Wide;
   begin
      if N < 306 then
         return Nth_Prime (N);
      end if;
      T := X * Log (X);
      if N < 1_000 then
         T := T * 1.15;
      else
         Dn := Li (T) - X;
         T := T - Dn * Log (T) / (1.0 + Dn / (2.0 * T));
      end if;
      Old_Term := 0.0;
      for I in 1 .. 100 loop
         Dn := Riemann_R (T, 1.0E-12) - X;
         Term := Dn * Log (T) / (1.0 + Dn / (2.0 * T));
         if I > 1 and then abs Term >= abs Old_Term then
            T := T - Term / 4.0;
            exit;
         end if;
         Old_Term := Term;
         T := T - Term;
      end loop;
      if T >= Wide (Max_Prime) then
         return Max_Prime;
      end if;
      return U64 (Wide'Ceiling (T));
   end Nth_Prime_Approx;

   function Chebyshev_Theta (N : U64) return Long_Float
     with SPARK_Mode => Off
   is
      Sum : Wide := 0.0;
      Product : Wide := 1.0;
      Start : U64 := 2;
      Last : U64;
      I : Natural := 0;
   begin
      --  real.c: _cheby_theta, MPU 0.75 constants copied verbatim.
      --  The following even table endpoint has the same theta as N.
      if N = 67_108_864 or else N = 67_108_863 then
         return Long_Float (67100507.6357700963903836828562472350035880);
      end if;
      if N = 100_000_000 or else N = 99_999_999 then
         return Long_Float (99987730.0180220043832124342600487053812729);
      end if;
      if N = 134_217_728 or else N = 134_217_727 then
         return Long_Float (134204014.5735572091791081610859055728165544);
      end if;
      if N = 268_435_456 or else N = 268_435_455 then
         return Long_Float (268419741.6134308193112682817754501071404173);
      end if;
      if N = 536_870_912 or else N = 536_870_911 then
         return Long_Float (536842885.8045763840625719515011160692495056);
      end if;
      if N = 1_000_000_000 or else N = 999_999_999 then
         return Long_Float (999968978.5775661447991262386023331863364793);
      end if;
      if N = 1_073_741_824 or else N = 1_073_741_823 then
         return Long_Float (1073716064.8860663337617909073555831842945484);
      end if;
      if N = 2_147_483_648 or else N = 2_147_483_647 then
         return Long_Float (2147432200.2475857676814950053003448716360822);
      end if;
      if N = 4_294_967_296 or else N = 4_294_967_295 then
         return Long_Float (4294889489.1735446386752045191908417183337360);
      end if;
      if N = 8_589_934_592 or else N = 8_589_934_591 then
         return Long_Float (8589863179.5654263491545135406516173629373070);
      end if;
      if N = 10_000_000_000 or else N = 9_999_999_999 then
         return Long_Float (9999939830.6577573841592219954033850595228736);
      end if;
      while Start <= N loop
         Last := U64'Min (N, Start + 999_999);
         for P of Sieve.Primes (Start, Last) loop
            Product := Product * Wide (P);
            I := I + 1;
            if I = 8 then
               Sum := Sum + Log (Product);
               Product := 1.0;
               I := 0;
            end if;
         end loop;
         Start := Last + 1;
      end loop;
      return Long_Float (Sum + Log (Product));
   end Chebyshev_Theta;

   function Chebyshev_Psi (N : U64) return Long_Float is
      Sum : Wide := 0.0;
   begin
      if N < 2 then
         return 0.0;
      end if;
      for K in reverse 1 .. Natural (Int.Logint (N, 2)) loop
         Sum := Sum + Wide (Chebyshev_Theta (Int.Rootint (N, U64 (K))));
      end loop;
      return Long_Float (Sum);
   end Chebyshev_Psi;
   function Nth_Prime_Checked (N : U64) return Int.Optional_U64 is
     (if N >= 1 and then N <= Nth_Prime_Limit
      then (Defined => True, Value => Nth_Prime (N))
      else (Defined => False));
   function Nth_Prime_Lower_Checked (N : U64) return Int.Optional_U64 is
     (if N >= 1 and then N <= Nth_Prime_Limit
      then (Defined => True, Value => Nth_Prime_Lower (N))
      else (Defined => False));
   function Nth_Prime_Upper_Checked (N : U64) return Int.Optional_U64 is
     (if N >= 1 and then N <= Nth_Prime_Limit
      then (Defined => True, Value => Nth_Prime_Upper (N))
      else (Defined => False));
   function Nth_Prime_Approx_Checked (N : U64) return Int.Optional_U64 is
     (if N >= 1 and then N <= Nth_Prime_Limit
      then (Defined => True, Value => Nth_Prime_Approx (N))
      else (Defined => False));
end Math_Prime_Util.Count;
