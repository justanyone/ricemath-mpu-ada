with Ada.Containers;
with Ada.Containers.Vectors;
with Ada.Numerics.Generic_Elementary_Functions;
with Math_Prime_Util.Count.Lmo;
with Math_Prime_Util.Sieve;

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
   --  real.c and prime_counts.c compute in long double (LNV) and in
   --  double (NV). Wide is long double: Long_Long_Float, the 80-bit x87
   --  type of GNAT on x86-64. Double is double: Long_Float. A double
   --  literal of the C code is written Wide (Double'(...)).
   subtype Wide is Long_Long_Float;
   subtype Double is Long_Float;
   package Ef is new Ada.Numerics.Generic_Elementary_Functions (Wide);
   use Ef;

   --  float.h: LDBL_EPSILON, 2**(-63) for the 80-bit type.
   Ldbl_Epsilon : constant Wide := 2.0 ** (-63);
   --  real.c: euler_mascheroni and li2.
   Euler_Mascheroni : constant Wide :=
     0.57721566490153286060651209008240243104215933593992;
   Li2 : constant Wide := 1.045163780117492784844588889194613136522615578151;

   --  math.h: powl, which real.c calls. Generic_Elementary_Functions."**"
   --  takes other steps (Sqrt for 0.5, integer powers), so the C
   --  function is imported for an exact match.
   function Powl (X, Y : Wide) return Wide
     with Import, Convention => C, External_Name => "powl";

   --  real.c: SUM_INIT, SUM_ADD and SUM_FINAL with SUM_TYPE_NEUMAIER.
   type Accumulator is record
      Sum : Wide := 0.0;
      Correction : Wide := 0.0;
   end record;

   procedure Add (S : in out Accumulator; Term : Wide);

   procedure Add (S : in out Accumulator; Term : Wide) is
      T : constant Wide := S.Sum + Term;
   begin
      if abs S.Sum >= abs Term then
         S.Correction := S.Correction + ((S.Sum - T) + Term);
      else
         S.Correction := S.Correction + ((Term - T) + S.Sum);
      end if;
      S.Sum := T;
   end Add;

   function Final (S : Accumulator) return Wide is (S.Sum + S.Correction);

   --  real.c: _ei_series_convergent. _Ei takes this branch for
   --  0 < X < -2 * log (LDBL_EPSILON) (about 87.3), which holds for the
   --  log of every argument that _Li passes here (X <= 1.0E37).
   function Ei_Series_Convergent (X : Wide) return Wide
     with Pre => X > 0.0 and then X < 87.0;

   function Ei_Series_Convergent (X : Wide) return Wide is
      S : Accumulator;
      Fact_N : Wide := X;
      Invn, Term : Wide;
   begin
      for N in 2 .. 400 loop
         Invn := 1.0 / Wide (N);
         Fact_N := Fact_N * (X * Invn);
         Term := Fact_N * Invn;
         Add (S, Term);
         exit when abs Term < Ldbl_Epsilon * abs Final (S);
      end loop;
      Add (S, Euler_Mascheroni);
      Add (S, Log (abs X));
      Add (S, X);
      return Final (S);
   end Ei_Series_Convergent;

   --  real.c: _Li in long double, for X > 1: li2 at 2, Ramanujan's
   --  series up to 1.0E16, _Ei (log (X)) above.
   function Li_Long (X : Wide) return Wide
     with Pre => X > 1.0 and then X <= 1.0E37;

   function Li_Long (X : Wide) return Wide is
      Logx : Wide;
      Sum : Wide := 0.0;
      Old_Sum : Wide;
      Factorial, Power2 : Wide := 1.0;
      Q : Wide;
      P : Wide := -1.0;
      K : Natural := 0;
      Inner : Accumulator;
   begin
      if X = 2.0 then
         return Li2;
      elsif X > 1.0E16 then
         return Ei_Series_Convergent (Log (X));
      end if;
      Logx := Log (X);
      for N in 1 .. 199 loop
         Factorial := Factorial * Wide (N);
         P := P * (-Logx);
         Q := Factorial * Power2;
         Power2 := Power2 * 2.0;
         while K <= (N - 1) / 2 loop
            Add (Inner, 1.0 / Wide (2 * K + 1));
            K := K + 1;
         end loop;
         Old_Sum := Sum;
         Sum := Sum + (P / Q) * Final (Inner);
         exit when abs (Sum - Old_Sum) <= Ldbl_Epsilon;
      end loop;
      return Euler_Mascheroni + Log (Logx) + Sqrt (X) * Sum;
   end Li_Long;

   --  real.c: Li, NV Li (NV x) { return (NV) _Li ((LNV) x); }. The
   --  argument and the result are rounded to double.
   function Li_Double (X : Double) return Double
     with Pre => X > 1.0;

   function Li_Double (X : Double) return Double is
     (Double (Li_Long (Wide (X))));

   --  real.c: riemann_zeta_table (zeta minus one).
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

   --  real.c: ld_riemann_zeta for an integral X >= 57, the values past
   --  riemann_zeta_table that RiemannR asks for. The Cephes loop adds
   --  powl (i, -X) for i = 2, 3, ...; it returns by i = 5, as
   --  (2 / 5)**X < LDBL_EPSILON, so the (2k)!/B_2k tail of the C
   --  function is not reached and is not ported.
   function Zeta_Minus_One (X : Wide) return Wide
     with Pre => X >= 57.0 and then X <= 17_000.0;

   function Zeta_Minus_One (X : Wide) return Wide is
      S : Wide := 0.0;
      B : Wide;
   begin
      for I in 2 .. 10 loop
         B := Powl (Wide (I), -X);
         S := S + B;
         exit when abs B < abs (Ldbl_Epsilon * S);
      end loop;
      return S;
   end Zeta_Minus_One;

   --  moebius.c: range_moebius (0, 100), one value at a time.
   function Moebius (N : Positive) return Integer
     with Post => Moebius'Result in -1 .. 1;

   function Moebius (N : Positive) return Integer is
      V : Positive := N;
      M : Integer := 1;
   begin
      for P in 2 .. N loop
         if V mod P = 0 then
            V := V / P;
            M := -M;
            if V mod P = 0 then
               return 0;
            end if;
         end if;
      end loop;
      return M;
   end Moebius;

   --  real.c: RiemannR, step by step. Above 1.0E19 the sum of
   --  mu (k) / k * _Li (x**(1/k)); else the Gram series with the term
   --  part_term *= log (x) / k, term = part_term / (k + k * zeta_m1).
   --  Both sums are Neumaier sums. Eps is raised to LDBL_EPSILON.
   function Riemann_R (X : Wide; Eps : Wide) return Wide
     with Pre => X >= 2.0 and then X <= 1.0E37;

   function Riemann_R (X : Wide; Eps : Wide) return Wide is
      Tol : constant Wide := Wide'Max (Eps, Ldbl_Epsilon);
      S : Accumulator;
      Part_Term, Term, Flogx, Ki, Old_Sum : Wide;
      Mu : Integer;
   begin
      if X > 1.0E19 then
         Add (S, Li_Long (X));
         for K in 2 .. 100 loop
            Mu := Moebius (K);
            if Mu /= 0 then
               Ki := 1.0 / Wide (K);
               --  The C check part_term > LDBL_MAX cannot hold: X is
               --  finite and Ki < 1.
               Part_Term := Powl (X, Ki);
               Term := Wide (Mu) * Ki * Li_Long (Part_Term);
               Old_Sum := Final (S);
               Add (S, Term);
               exit when abs (Final (S) - Old_Sum) <= Tol;
            end if;
         end loop;
         return Final (S);
      end if;
      Add (S, 1.0);
      Flogx := Log (X);
      Part_Term := 1.0;
      for K in 1 .. 10_000 loop
         Ki := (if K - 1 <= Zeta_Table'Last then Zeta_Table (K - 1)
                else Zeta_Minus_One (Wide (K + 1)));
         Part_Term := Part_Term * (Flogx / Wide (K));
         Term := Part_Term / (Wide (K) + Wide (K) * Ki);
         Old_Sum := Final (S);
         Add (S, Term);
         exit when abs (Final (S) - Old_Sum) <= Tol;
      end loop;
      return Final (S);
   end Riemann_R;

   function Prime_Count_Lower (High : U64) return U64 is
      Fn : constant Wide := Wide (High);
      Fl1, Fl2, A, Lower : Wide;
   begin
      if High < 33_000 then
         return Prime_Count (High);
      end if;
      Fl1 := Log (Fn);
      Fl2 := Fl1 * Fl1;
      if High <= 300_070 then
         --  The C conditional has type double (int and double operands).
         A := Wide (Double'(if High < 69_720 then 905.0
                            elsif High < 70_120 then 961.0
                            elsif High < 88_800 then 918.2
                            elsif High < 176_000 then 887.7
                            elsif High < 299_270 then 839.46
                            else 846.66));
         Lower := Fn / (Fl1 - 1.0 - 1.0 / Fl1
                        - Wide (Double'(2.975666)) / Fl2
                        - Wide (Double'(13.024334)) / (Fl1 * Fl2)
                        + A / (Fl2 * Fl2));
      elsif High < 4_000_000_000 then
         A := (if High < 303_000 then 5.0
               elsif High < 1_100_000 then -7.0
               elsif High < 4_500_000 then -37.0
               elsif High < 10_200_000 then -70.0
               elsif High < 36_900_000 then -53.0
               elsif High < 38_100_000 then -29.0 else -84.0);
         Lower := Wide (Li_Double (Double (Fn)))
           - (Sqrt (Fn) / Fl1) * (1.94 + 2.50 / Fl1 + A / Fl2);
      else
         --  Dusart 2018 Lemma 2.2.
         Lower := Wide (Li_Double (Double (Fn))) - 2.0 * Sqrt (Fn) / Fl1;
      end if;
      return U64 (Wide'Ceiling (Lower));
   end Prime_Count_Lower;

   function Prime_Count_Upper (High : U64) return U64 is
      Fn : constant Wide := Wide (High);
      Fl1, Fl2, A, Upper : Wide;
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
      Fl1 := Log (Fn);
      Fl2 := Fl1 * Fl1;
      if High <= 821_800_000 then
         --  Dusart 2010, page 2.
         A := 2.334;
         for B of Bounds loop
            if High < B.N then
               A := Wide (B.A);
               exit;
            end if;
         end loop;
         Upper := Fn / Fl1 * (1.0 + 1.0 / Fl1 + A / Fl2);
      elsif High < 101_260_000_000 then
         A := Wide (Double'(if High < 1_100_000_000 then 0.032
                            elsif High < 10_010_000_000 then 0.027
                            else 0.021));
         Upper := Wide (Li_Double (Double (Fn)))
           - A * Fl1 * Sqrt (Fn) / 25.132741228718345907701147;
      else
         --  Buthe 2015 and Dusart 2018: pi (x) <= Li (x) to 10**20.
         Upper := Wide (Li_Double (Double (Fn)));
      end if;
      return U64 (Wide'Floor (Upper));
   end Prime_Count_Upper;

   function Prime_Count_Approx (High : U64) return U64 is
   begin
      if High < 3_000_000 then
         return Prime_Count (High);
      end if;
      return U64 (Wide'Truncation
        (Riemann_R (Wide (High), Wide (Double'(1.0E-6))) + 0.5));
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
      --  prime_counts.c: MPU_MAX_PRIME once upper >= (long double)
      --  UV_MAX (N <= MPU_MAX_PRIME_IDX by the Pre).
      if Value >= Wide (U64'Last) then
         return Max_Prime;
      end if;
      return U64 (Wide'Floor (Value));
   end Nth_Prime_Upper;

   function Nth_Prime_Approx (N : U64) return U64 is
      Lx : constant Wide := Wide (N);
      T, Dn, Term, R : Wide;
      Old_Term : Wide := 0.0;
   begin
      if N < 306 then
         return Nth_Prime (N);
      end if;
      --  real.c: ld_inverse_R. N >= 306, so lx > 50: the rough estimate
      --  is lx * log (lx), times 1.15 below 1000, else one step of
      --  inverse Li.
      T := Lx * Log (Lx);
      if Lx < 1000.0 then
         T := T * Wide (Double'(1.15));
      else
         Dn := Li_Long (T) - Lx;
         Term := Dn * Log (T) / (1.0 + Dn / (2.0 * T));
         T := T - Term;
      end if;
      --  Halley's method until the step grows.
      for I in 0 .. 99 loop
         Dn := Riemann_R (T, Wide (Double'(1.0E-12))) - Lx;
         Term := Dn * Log (T) / (1.0 + Dn / (2.0 * T));
         if I > 0 and then abs Term >= abs Old_Term then
            T := T - Term / 4.0;
            exit;
         end if;
         Old_Term := Term;
         T := T - Term;
      end loop;
      --  real.c: inverse_R. UV_MAX when ceill (t) >= (long double) UV_MAX.
      R := Wide'Ceiling (T);
      if R >= Wide (U64'Last) then
         return U64'Last;
      end if;
      return U64 (R);
   end Nth_Prime_Approx;

   --  real.c: _cheby_theta (lines 785-910 of reference/mpu/real.c),
   --  122 points n and theta (n), copied verbatim from the C source.
   type Theta_Point is record
      N : U64;
      Theta : Wide;
   end record;
   type Theta_Table is array (Natural range <>) of Theta_Point;
   Cheby_Theta : constant Theta_Table :=
     [(67_108_864,
        67100507.6357700963903836828562472350035880),
      (100_000_000,
        99987730.0180220043832124342600487053812729),
      (134_217_728,
        134204014.5735572091791081610859055728165544),
      (268_435_456,
        268419741.6134308193112682817754501071404173),
      (536_870_912,
        536842885.8045763840625719515011160692495056),
      (1_000_000_000,
        999968978.5775661447991262386023331863364793),
      (1_073_741_824,
        1073716064.8860663337617909073555831842945484),
      (2_147_483_648,
        2147432200.2475857676814950053003448716360822),
      (4_294_967_296,
        4294889489.1735446386752045191908417183337360),
      (8_589_934_592,
        8589863179.5654263491545135406516173629373070),
      (10_000_000_000,
        9999939830.6577573841592219954033850595228736),
      (12_884_901_888,
        12884796620.4324254952601520445848183460347362),
      (17_179_869_184,
        17179757715.9924077567777285147574707468995695),
      (21_474_836_480,
        21474693322.0998273969188369449626287713082943),
      (25_769_803_776,
        25769579799.3751535467593954636665656772211515),
      (30_064_771_072,
        30064545001.2305211029215168703433831598544454),
      (34_359_738_368,
        34359499180.0126643918259085362039638823175054),
      (51_539_607_552,
        51539356394.9531019037592855639826469993402730),
      (68_719_476_736,
        68719165213.6369838785284711480925219076501720),
      (85_899_345_920,
        85899083852.3471545629838432726841470626910905),
      (100_000_000_000,
        99999737653.1074446948519125729820679772770146),
      (103_079_215_104,
        103079022007.113299711630969211422868856259124),
      (120_259_084_288,
        120258614516.787336970535750737470005730125261),
      (137_438_953_472,
        137438579206.444595884982301543904849253294539),
      (171_798_691_840,
        171798276885.585945657918751085729734540334501),
      (206_158_430_208,
        206158003808.160276853604927822609009916573462),
      (240_518_168_576,
        240517893445.995868018331936763125264759516048),
      (274_877_906_944,
        274877354651.045354829956619821889825596300686),
      (309_237_645_312,
        309237050379.850690561796126460858271984023198),
      (343_597_383_680,
        343596855806.595496630500062749631211394707114),
      (377_957_122_048,
        377956498560.227794386327526022452943941537993),
      (412_316_860_416,
        412316008796.349553568121442261222464590518293),
      (446_676_598_784,
        446675972485.936512329625489223180824947531484),
      (481_036_337_152,
        481035608287.572961376833237046440177624505864),
      (515_396_075_520,
        515395302740.633513931333424447688399032397200),
      (549_755_813_888,
        549755185085.539613556787409928561107952681488),
      (584_115_552_256,
        584115015741.698143680148976236958207248900725),
      (618_475_290_624,
        618474400071.621528348965919774195984612254220),
      (652_835_028_992,
        652834230470.583317059774197550110194348469358),
      (687_194_767_360,
        687193697328.927006867624832386534836384752774),
      (721_554_505_728,
        721553211683.605313067593521060195071837766347),
      (755_914_244_096,
        755913502349.878525212441903698096011352015192),
      (790_273_982_464,
        790273042590.053075430445971969285969445183076),
      (824_633_720_832,
        824633080997.428352876758261549475609957696369),
      (858_993_459_200,
        858992716288.318498931165663742671579465316192),
      (893_353_197_568,
        893352235882.851072417721659027263613727927680),
      (927_712_935_936,
        927711881043.628817668337317445143018372892386),
      (962_072_674_304,
        962071726126.508938539006575212272731584070786),
      (996_432_412_672,
        996431411588.361462717402562171913706963939018),
      (1_099_511_627_776,
        1099510565082.05800550569923209414874779035972),
      (1_168_231_104_512,
        1168230478726.83399452743801182220790107593115),
      (1_236_950_581_248,
        1236949680081.02610603189530371762093291521116),
      (1_305_670_057_984,
        1305668780900.04255251887970870257110498423202),
      (1_374_389_534_720,
        1374388383792.63751003694755359184583212193880),
      (1_443_109_011_456,
        1443107961091.80955496949174183091839841371227),
      (1_511_828_488_192,
        1511827317611.91227277802426032456922797572429),
      (1_580_547_964_928,
        1580546753969.30607547506449941085747942395437),
      (1_649_267_441_664,
        1649265973878.75361554498682516738256005501353),
      (1_717_986_918_400,
        1717985403764.24562741452793071287954107946922),
      (1_786_706_395_136,
        1786704769212.04241689416220650800274263053933),
      (1_855_425_871_872,
        1855425013030.54920163513184322741954734357404),
      (1_924_145_348_608,
        1924143701943.02957992419280264060220278182021),
      (1_992_864_825_344,
        1992863373568.84039296068619447120308124302086),
      (2_061_584_302_080,
        2061583632335.91985095534685076604018573279204),
      (2_130_303_778_816,
        2130302689187.98942222669372308202312951989559),
      (2_199_023_255_552,
        2199021399611.18488312543276191461914978761981),
      (2_267_742_732_288,
        2267740947106.05038218811506263712808318234921),
      (2_336_462_209_024,
        2336460081480.34962633829077377680844065198307),
      (2_405_181_685_760,
        2405179969505.38642629423585641169740223940265),
      (2_473_901_162_496,
        2473899311193.37872375168104562948639924654178),
      (2_542_620_639_232,
        2542619362554.88893589220737167756411653816418),
      (2_611_340_115_968,
        2611338370515.94936514022501267847930999670553),
      (2_680_059_592_704,
        2680057722824.52981820001574883706268873541107),
      (2_748_779_069_440,
        2748777610452.18903407570165081726781627254885),
      (2_817_498_546_176,
        2817497017165.31924616507392971415494161401775),
      (2_886_218_022_912,
        2886216579432.32232322707222172612181994322081),
      (2_954_937_499_648,
        2954936100812.97301730406598982753121204977388),
      (3_023_656_976_384,
        3023654789503.82041452274471455184651411931920),
      (3_298_534_883_328,
        3298533215621.76606493931157388037915263658637),
      (3_573_412_790_272,
        3573411344351.74163523704886736624674718378131),
      (3_848_290_697_216,
        3848288415701.82534219216958446478503907262807),
      (4_123_168_604_160,
        4123166102085.86116301709394219323327831487542),
      (4_398_046_511_104,
        4398044965678.05143041707871320554940671182665),
      (4_672_924_418_048,
        4672922414672.04998927945349278916525727295687),
      (4_947_802_324_992,
        4947800056419.04384937181159608905993450182729),
      (5_222_680_231_936,
        5222678728087.69487334278665824384732845008859),
      (5_497_558_138_880,
        5497555766573.55159115560501595606332808978878),
      (5_772_436_045_824,
        5772433560746.27053256770924553245647027548204),
      (6_047_313_952_768,
        6047310750621.24497633828761530843255989494448),
      (6_322_191_859_712,
        6322189275338.39747421237532473168802646234745),
      (6_597_069_766_656,
        6597067738119.01413317907499608668386316810764),
      (6_871_947_673_600,
        6871945430474.61791600096091374271286154432006),
      (7_146_825_580_544,
        7146823258390.34361980709600216319269118247416),
      (7_421_703_487_488,
        7421700443390.35536080251964387835425662360121),
      (7_696_581_394_432,
        7696578975137.73249441643024336954233783264803),
      (7_971_459_301_376,
        7971457197928.90863708984184849978605273042512),
      (8_246_337_208_320,
        8246333982863.77146812177727648999195989358960),
      (8_521_215_115_264,
        8521211918388.35152642268180078699290717668582),
      (8_796_093_022_208,
        8796089836425.34909684634625258535266362465034),
      (9_070_970_929_152,
        9070967770510.88594820767938657938561323289892),
      (9_345_848_836_096,
        9345845828116.77456046925508587313534817937977),
      (9_620_726_743_040,
        9620723272631.31334368819250451504680638108357),
      (9_895_604_649_984,
        9895601077915.26821447819584407149565820201587),
      (10_000_000_000_000,
        9999996988293.03419965318214160283774190475659),
      (15_000_000_000_000,
        14999996482301.7098815115045166858),
      (20_000_000_000_000,
        19999995126082.2286880312461318496),
      (25_000_000_000_000,
        24999994219058.4086216020475916538),
      (30_000_000_000_000,
        29999995531389.8454274046657200568),
      (35_000_000_000_000,
        34999992921190.8049427456456479005),
      (40_000_000_000_000,
        39999993533724.3168289589273168844),
      (45_000_000_000_000,
        44999993567606.9795798378256194424),
      (50_000_000_000_000,
        49999992543194.2636545758235373677),
      (55_000_000_000_000,
        54999990847877.2435105757522625171),
      (60_000_000_000_000,
        59999990297033.6261976055811111726),
      (65_000_000_000_000,
        64999990861395.5522142429859245014),
      (70_000_000_000_000,
        69999994316409.8717306521862685981),
      (75_000_000_000_000,
        74999990126219.8344899338374090165),
      (80_000_000_000_000,
        79999990160858.3042387288372250950),
      (85_000_000_000_000,
        84999987096970.5915212896832780715),
      (90_000_000_000_000,
        89999989501395.0738966599857919767),
      (95_000_000_000_000,
        94999990785908.6672552042792168144),
      (100_000_000_000_000,
        99999990573246.9785384070303475639)];

   --  util.c: primes_small (NPRIMES_SMALL = 306); its last entry 2011.
   Small_Theta_Limit : constant U64 := 2_011;

   function Chebyshev_Theta (N : U64) return Long_Float
     with SPARK_Mode => Off
   is
      S : Accumulator;
      Prod : Wide := 1.0;
      --  As in real.c, one counter serves as the table index and then
      --  as the count of primes in Prod.
      I : Natural := 0;
      Start : U64;
      Initial_Sum : Wide := 0.0;
   begin
      if N < Small_Theta_Limit then
         --  real.c: the primes_small loop, four primes before a log.
         declare
            Ps : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (N);
         begin
            for J in 1 .. Natural (Ps.Length) loop
               if J mod 4 /= 0 then
                  Prod := Prod * Wide (Ps.Element (Ps.First_Index + J - 1));
               else
                  Add (S, Log (Prod));
                  Prod := Wide (Ps.Element (Ps.First_Index + J - 1));
               end if;
            end loop;
         end;
         if Prod > 1.0 then
            Add (S, Log (Prod));
         end if;
         return Long_Float (Final (S));
      end if;
      if N >= Cheby_Theta (Cheby_Theta'First).N then
         I := 1;
         while I <= Cheby_Theta'Last and then N >= Cheby_Theta (I).N loop
            I := I + 1;
         end loop;
         if I <= Cheby_Theta'Last and then N = Cheby_Theta (I).N - 1 then
            --  Every table point is even: theta (n - 1) = theta (n).
            return Long_Float (Cheby_Theta (I).Theta);
         end if;
         Start := Cheby_Theta (I - 1).N;
         Initial_Sum := Cheby_Theta (I - 1).Theta;
      else
         Add (S, Log (Wide (30_030)));
         Start := 17;
      end if;
      --  real.c start_segment_primes (startn, n): the primes in
      --  Start .. N, eight primes before a log. Start is 17 or an even
      --  table point, so only odd numbers are sieved, 2**19 of them per
      --  segment, by the primes up to sqrt (N). The C segment size does
      --  not change the result: the count of primes in Prod runs on
      --  across segments.
      declare
         Half : constant := 2 ** 19;
         type Flags is array (U64 range 0 .. Half - 1) of Boolean;
         Composite : Flags;
         Base : constant Sieve.Prime_Vectors.Vector :=
           Sieve.Primes (Int.Sqrtint (N));
         First : U64 := Start + 1 - Start mod 2;
         Count, Seg_Last, P, Off : U64;
      begin
         while First <= N loop
            Count := U64'Min (Half, (N - First) / 2 + 1);
            Seg_Last := First + 2 * (Count - 1);
            Composite (0 .. Count - 1) := [others => False];
            for J in Base.First_Index + 1 .. Base.Last_Index loop
               P := Base.Element (J);
               exit when P > Seg_Last / P;
               --  Off: from First to the first odd multiple of P that is
               --  at least max (First, P * P).
               if P * P >= First then
                  Off := P * P - First;
               else
                  Off := (P - First mod P) mod P;
                  if Off mod 2 = 1 then
                     Off := Off + P;
                  end if;
               end if;
               while Off <= Seg_Last - First loop
                  Composite (Off / 2) := True;
                  Off := Off + 2 * P;
               end loop;
            end loop;
            for J in 0 .. Count - 1 loop
               if not Composite (J) then
                  Prod := Prod * Wide (First + 2 * J);
                  I := I + 1;
                  if I >= 8 then
                     Add (S, Log (Prod));
                     Prod := 1.0;
                     I := 0;
                  end if;
               end if;
            end loop;
            exit when N - Seg_Last < 2;
            First := Seg_Last + 2;
         end loop;
      end;
      if Prod > 1.0 then
         Add (S, Log (Prod));
      end if;
      if Initial_Sum > 0.0 then
         Add (S, Initial_Sum);
      end if;
      return Long_Float (Final (S));
   end Chebyshev_Theta;

   function Chebyshev_Psi (N : U64) return Long_Float is
      S : Accumulator;
   begin
      --  real.c: chebyshev_psi, a Neumaier sum for k = log2floor (n)
      --  down to 1. log2floor (0) = 0, so N < 2 gives 0.
      if N < 2 then
         return 0.0;
      end if;
      for K in reverse 1 .. Natural (Int.Logint (N, 2)) loop
         Add (S, Wide (Chebyshev_Theta (Int.Rootint (N, U64 (K)))));
      end loop;
      return Long_Float (Final (S));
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
