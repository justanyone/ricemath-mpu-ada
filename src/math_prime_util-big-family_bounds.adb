with Ada.Numerics.Long_Elementary_Functions;
with Ada.Numerics.Long_Long_Elementary_Functions;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Fixed;
with Math_Prime_Util.Families;
with Math_Prime_Util.Powers;
with Math_Prime_Util.Real;
package body Math_Prime_Util.Big.Family_Bounds with SPARK_Mode => Off is
   use type U64;
   package Bc renames Math_Prime_Util.Big.Counts;
   package Nf renames Math_Prime_Util.Families;
   package Ba renames Math_Prime_Util.Big.Arith;
   package Na renames Math_Prime_Util.Arith;
   package Np renames Math_Prime_Util.Powers;
   package Fx renames Math_Prime_Util.Big.Fixed;
   package Nr renames Math_Prime_Util.Real;
   package Ef renames Ada.Numerics.Long_Elementary_Functions;
   package Wf renames Ada.Numerics.Long_Long_Elementary_Functions;
   subtype Big is BI.Big_Integer;
   --  A Perl double (NV): IEEE binary64.
   subtype Double is Long_Float;
   --  The wider float that stands in for Math::BigFloat in the first guess
   --  of the nth bounds (only a starting point of the search).
   subtype Wide is Long_Long_Float;
   Two : constant Big := BI.To_Big_Integer (2);
   Ten : constant Big := BI.To_Big_Integer (10);
   Two_64 : constant Big := To_Big (U64'Last) + 1;
   --  2**64 as a double: Perl's int() of a double at or above it stays a
   --  double, and vecsum croaks on its "e+" text.
   Two_64_Double : constant Double := 18_446_744_073_709_551_616.0;
   function Small (N : Natural) return Big is (BI.To_Big_Integer (N));
   function Nat (X : Big) return Natural is (Natural (BI.To_Integer (X)));
   function Defined_Value (X : Big) return Optional_Big is (True, X);
   function Is_Native (X : Big) return Boolean is (X <= To_Big (U64'Last));
   procedure Croak (Why : String)
     with No_Return;
   procedure Croak (Why : String) is
   begin
      raise Constraint_Error with Why;
   end Croak;
   --  Number of binary digits of N (zero for N of zero).
   function Bit_Length (N : Big) return Natural
     with Pre => N >= 0;
   function Bit_Length (N : Big) return Natural is
      X : Big := N;
      Bits : Natural := 0;
      V : U64;
   begin
      while X >= Two_64 loop
         X := X / Two_64;
         Bits := Bits + 64;
      end loop;
      V := To_U64 (X);
      while V /= 0 loop
         V := V / 2;
         Bits := Bits + 1;
      end loop;
      return Bits;
   end Bit_Length;
   --  Perl's numeric value of the decimal text of N: the nearest double,
   --  ties to even. Constraint_Error at or above the double range.
   function To_Double (N : Big) return Double
     with Pre => N >= 0;
   function To_Double (N : Big) return Double is
      L : constant Natural := Bit_Length (N);
      Shift : Natural;
      Q, R, Half : Big;
   begin
      if L <= 53 then
         return Double (To_U64 (N));
      end if;
      Shift := L - 53;
      Q := N / Two ** Shift;
      R := N - Q * Two ** Shift;
      Half := Two ** (Shift - 1);
      if R > Half or else (R = Half and then Q mod 2 = 1) then
         Q := Q + 1;
      end if;
      if L > 1024 or else (L = 1024 and then Q = Two ** 53) then
         Croak ("almost prime bound: argument above the double range");
      end if;
      return Double'Scaling (Double (To_U64 (Q)), Shift);
   end To_Double;
   --  The double of an integer difference that may be negative.
   function Signed_Double (N : Big) return Double is
     (if N >= 0 then To_Double (N) else -To_Double (-N));
   --  The exact value of a finite positive double as Num / Den.
   procedure Exact (D : Double; Num, Den : out Big)
     with Pre => D > 0.0;
   procedure Exact (D : Double; Num, Den : out Big) is
      E : constant Integer := Double'Exponent (D);
      M : constant Big :=
        To_Big (U64 (Double'Scaling (Double'Fraction (D), 53)));
   begin
      if E >= 53 then
         Num := M * Two ** (E - 53);
         Den := 1;
      else
         Num := M;
         Den := Two ** (53 - E);
      end if;
   end Exact;
   function Finite (D : Double) return Boolean is
     (D >= -Double'Last and then D <= Double'Last);
   --  Perl's int() of a non-negative double below 2**64: truncation.
   function Perl_Int (D : Double) return Big
     with Pre => D >= 0.0 and then D < Two_64_Double;
   function Perl_Int (D : Double) return Big is
      Num, Den : Big;
   begin
      if D < 1.0 then
         return 0;
      end if;
      Exact (D, Num, Den);
      return Num / Den;
   end Perl_Int;
   --  The value of the 15-digit text that Perl prints for D ("%.15g",
   --  rounded half to even on the exact binary value) as Num / Den.
   procedure Text_Value (D : Double; Num, Den : out Big)
     with Pre => D > 0.0;
   procedure Text_Value (D : Double; Num, Den : out Big) is
      A, B, Q, R : Big;
      P : Integer := 0;
      S : Integer;
   begin
      Exact (D, A, B);
      if A >= B then
         P := Image (A / B)'Length - 1;
      else
         loop
            P := P - 1;
            exit when A * Ten ** (-P) >= B;
         end loop;
      end if;
      S := 14 - P;
      if S >= 0 then
         A := A * Ten ** S;
      else
         B := B * Ten ** (-S);
      end if;
      Q := A / B;
      R := A - Q * B;
      if 2 * R > B or else (2 * R = B and then Q mod 2 = 1) then
         Q := Q + 1;
      end if;
      if S >= 0 then
         Num := Q;
         Den := Ten ** S;
      else
         Num := Q * Ten ** (-S);
         Den := 1;
      end if;
   end Text_Value;
   --  PP.pm toint of a double: the 15-digit text, truncated toward zero.
   --  A double that is not finite has no integer text: Constraint_Error.
   function Toint (D : Double) return Big;
   function Toint (D : Double) return Big is
      Num, Den : Big;
   begin
      if not Finite (D) then
         Croak ("almost prime bound: toint of a non-finite double");
      elsif D <= 0.0 then
         return 0;
      end if;
      Text_Value (D, Num, Den);
      return Num / Den;
   end Toint;
   --  Perl compares a double with an integer exactly where the double is
   --  integral, and Math::BigInt compares the 15-digit text of the double
   --  with a value above U64 (a fraction there gives NaN, never less).
   function Less (D : Double; X : Big) return Boolean;
   function Less (D : Double; X : Big) return Boolean is
      Num, Den : Big;
   begin
      if D <= 0.0 then
         return X > 0 or else D < 0.0;
      elsif Is_Native (X) then
         Exact (D, Num, Den);
      else
         Text_Value (D, Num, Den);
         if Num mod Den /= 0 then
            return False;
         end if;
      end if;
      return Num < X * Den;
   end Less;
   function Greater (D : Double; X : Big) return Boolean;
   function Greater (D : Double; X : Big) return Boolean is
      Num, Den : Big;
   begin
      if D <= 0.0 then
         return False;
      elsif Is_Native (X) then
         Exact (D, Num, Den);
      else
         Text_Value (D, Num, Den);
         if Num mod Den /= 0 then
            return False;
         end if;
      end if;
      return Num > X * Den;
   end Greater;
   --  A Math::BigFloat value in the wider float, and back by truncation.
   function To_Wide (N : Big) return Wide
     with Pre => N >= 0;
   function To_Wide (N : Big) return Wide is
      L : constant Natural := Bit_Length (N);
      Shift : constant Natural := (if L > 62 then L - 62 else 0);
   begin
      return Wide'Scaling (Wide (To_U64 (N / Two ** Shift)), Shift);
   end To_Wide;
   function Trunc_Wide (X : Wide) return Big
     with Pre => X >= 0.0;
   function Trunc_Wide (X : Wide) return Big is
      E : Integer;
   begin
      if X < 1.0 then
         return 0;
      end if;
      E := Wide'Exponent (X);
      if E <= 62 then
         return To_Big (U64 (Wide'Truncation (X)));
      end if;
      return To_Big (U64 (Wide'Truncation
                            (Wide'Scaling (Wide'Fraction (X), 62))))
             * Two ** (E - 62);
   end Trunc_Wide;
   --  The multiplier tables of almost_prime_count_lower and _upper in
   --  PP.pm, indexed by K.
   type Table is array (Natural range <>) of Double;
   Lower_20 : constant Table (0 .. 12) :=
     [0.0, 0.0, 0.8197, 0.8418, 0.5242, 0.5154, 0.3053, 0.1901, 0.1253,
      0.0892, 0.06551, 0.05082, 0.04101];
   Lower_32 : constant Table (0 .. 20) :=
     [0.0, 0.0, 1.004, 0.7383, 0.6828, 0.5939, 0.3594, 0.2222, 0.1438,
      0.09754, 0.06981, 0.05245, 0.04151, 0.03461, 0.03006, 0.02709,
      0.02553, 0.02502, 0.02552, 0.02697, 0.02945];
   Lower_64 : constant Table (0 .. 40) :=
     [0.0, 0.0, 1.011, 0.8093, 0.7484, 0.6465, 0.3982, 0.2463, 0.1571,
      0.1048, 0.07363, 0.0545, 0.0422, 0.0331, 0.0270, 0.0232, 0.0208,
      0.0194, 0.0190, 0.0193, 0.0203, 0.0222, 0.0252, 0.0295, 0.0356,
      0.0444, 0.0570, 0.0753, 0.102, 0.14, 0.20, 0.297, 0.44, 0.68, 1.07,
      1.71, 2.8, 4.7, 8.0, 13.89, 23.98];
   Lower_Big : constant Table (0 .. 32) :=
     [0.0, 0.0, 1.011, 0.8093, 0.7484, 0.6465, 0.3982, 0.2463, 0.1571,
      0.1048, 0.07363, 0.0545, 0.0422, 0.0331, 0.0270, 0.0230, 0.0200,
      0.0187, 0.018, 0.018, 0.019, 0.020, 0.020, 0.027, 0.032, 0.040,
      0.051, 0.068, 0.090, 0.12, 0.18, 0.26, 0.355];
   Upper_20 : constant Table (0 .. 12) :=
     [0.0, 0.0, 1.006, 0.7385, 0.6830, 0.5940, 0.3596, 0.2227, 0.1439,
      0.09785, 0.07016, 0.05303, 0.04202];
   Upper_32 : constant Table (0 .. 20) :=
     [0.0, 0.0, 1.013, 0.8094, 0.7485, 0.6467, 0.3984, 0.2464, 0.1572,
      0.1049, 0.07364, 0.05452, 0.04266, 0.03542, 0.03082, 0.02798,
      0.02642, 0.02585, 0.02615, 0.02808, 0.03054];
   Upper_64 : constant Table (0 .. 40) :=
     [0.0, 0.0, 1.028, 1.028, 1.3043, 0.72208, 0.46609, 0.29340, 0.18571,
      0.12063, 0.0815, 0.0575, 0.0427, 0.03490, 0.03007, 0.02710, 0.02554,
      0.02504, 0.02554, 0.02699, 0.02954, 0.03294, 0.03779, 0.04453,
      0.05393, 0.06703, 0.08543, 0.1117, 0.1494, 0.205, 0.287, 0.410,
      0.60, 0.90, 1.36, 2.12, 3.35, 5.38, 8.83, 14.75, 25.07];
   --  An entry of a table; Perl reads undef (zero) past its end, and PP.pm
   --  grows the last table by Growth per step.
   function Pick (T : Table; K : Natural; Growth : Double := 0.0)
      return Double;
   function Pick (T : Table; K : Natural; Growth : Double := 0.0)
      return Double is
      V : Double;
   begin
      if K <= T'Last then
         return T (K);
      elsif Growth = 0.0 then
         return 0.0;
      end if;
      V := T (T'Last);
      for I in T'Last + 1 .. K loop
         V := Growth * V;
      end loop;
      return V;
   end Pick;
   type Bound_Kind is (Lower, Upper);
   --  PP.pm: almost_prime_count_lower and almost_prime_count_upper (the
   --  subs themselves, as nth_almost_prime_lower and _upper call them, for
   --  every N). K is below the bit length of N.
   function Count_Bound (Kind : Bound_Kind; K0 : Natural; N0 : Big)
      return Big;
   function Count_Bound (Kind : Bound_Kind; K0 : Natural; N0 : Big)
      return Big is
      K : Natural := K0;
      N : Big := N0;
      Pow3 : Big := BI.To_Big_Integer (3) ** K0;
      X, Logx, Loglogx, Logplus, Mult, Bound, Dist : Double;
      Is64 : Boolean;
   begin
      if Bit_Length (N) <= K then
         return 0;
      end if;
      --  _kap_reduce_count.
      while N < Pow3 loop
         N := N / 2;
         K := K - 1;
         Pow3 := Pow3 / 3;
      end loop;
      if K = 0 then
         return (if N >= 1 then 1 else 0);
      elsif K = 1 then
         return (case Kind is
                    when Lower => Bc.Prime_Count_Lower (N),
                    when Upper => Bc.Prime_Count_Upper (N));
      end if;
      X := To_Double (N);
      Logx := Ef.Log (X);
      Loglogx := Ef.Log (Logx);
      Logplus := Loglogx + 0.26153;
      Is64 := Is_Native (N);
      if N <= 1_048_575 then
         Mult := Pick ((if Kind = Lower then Lower_20 else Upper_20), K);
      elsif N <= 4_294_967_295 then
         Mult := Pick ((if Kind = Lower then Lower_32 else Upper_32), K);
      elsif Kind = Upper then
         Mult := Pick (Upper_64, K, 2.1);
      elsif Is64 then
         Mult := Pick (Lower_64, K);
      else
         Mult := Pick (Lower_Big, K, 1.5);
      end if;
      if Kind = Lower and then K = 2 then
         if X <= 1.0e12 then
            Bound := X * (Loglogx + 0.261536) / Logx;
         else
            --  Bayless Theorem 5.2.
            Bound := (X * (Loglogx + 0.1769) / Logx) * (1.0 + 0.4232 / Logx);
            Mult := 1.0;
         end if;
      elsif Kind = Upper and then K = 2 then
         --  Bayless Corollary 5.1.
         Bound := 1.028 * X * (Loglogx + 0.261536) / Logx;
      elsif Kind = Lower and then K = 3 then
         --  Kinlaw Theorem 1, with the multipliers of PP.pm.
         Bound := X * Loglogx * Loglogx / (2.0 * Logx);
         if N < 638 then
            Mult := 0.8418;
         elsif N < 1927 then
            Dist := (X - 638.0) / Double (1926 - 638);
            Mult := (1.0 - Dist) * 0.8939 + Dist * 0.9233;
         elsif N < 500_194 then
            Dist := (X - 1927.0) / Double (500_194 - 1927);
            Mult := (1.0 - Dist) * 0.9233 + Dist * 1.000;
         elsif N <= 3_184_393_786 then
            Dist := (X - 500_194.0) / Double (3_184_393_786 - 500_194);
            Mult := (1.0 - Dist) * 1.0000 + Dist * 1.039;
         else
            Mult := (if Is64 then 1.0004 else 1.0);
         end if;
      elsif Kind = Upper and then K = 3 then
         --  Bayless Theorem 5.3.
         Bound := X * (Logplus * Logplus + 1.055852) / (2.0 * Logx);
         if N > 4_294_967_295 and then Is64 then
            Mult := 0.8711;
         end if;
      elsif K = 4 then
         Bound := X * Logplus * Logplus * Logplus / (6.0 * Logx);
         if Kind = Lower then
            if not Is64 then
               Mult := 0.4999;
            end if;
         else
            --  Bayless Theorem 5.4, parts 1 and 2.
            if X >= 1.0e12 then
               Bound := Bound + 0.511977 * X
                 * (Ef.Log (Ef.Log (X / 4.0)) + 0.261536) / Logx;
               Mult := 1.028;
            end if;
            if Is64 then
               if N > 4_294_967_295 then
                  Mult := 0.780;
               end if;
               if X > 1.0e12 then
                  Mult := 0.6921;
               end if;
            end if;
         end if;
      else
         Bound := X / Logx;
         Logplus := Loglogx
           + (Ef.Log (Double (K)) * Ef.Log (Ef.Log (Double (K))) - 0.504377);
         for I in 1 .. K - 1 loop
            Bound := Bound * (Logplus / Double (I));
         end loop;
      end if;
      Bound := Bound * Mult;
      if Bound < 1.0 then
         Bound := 1.0;
      end if;
      return (case Kind is
                 when Lower => Toint (Bound),
                 when Upper => Toint (Bound + 1.0));
   end Count_Bound;
   --  PP.pm: semiprime_count_approx and nth_semiprime_approx, as MPU
   --  dispatches them: the C forms in the native range.
   --  constants.h: MPU_MAX_SEMI_PRIME_IDX, the last index XS.xs sends to
   --  nth_semiprime_approx of semi_primes.c.
   Max_Semiprime_Index : constant Big := 1_701_748_900_850_019_777;
   function Semiprime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer is
      X, L1, L2, Est : Double;
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Semiprime_Count_Approx (To_U64 (N)));
      end if;
      X := To_Double (N) + 0.00000001;
      L1 := Ef.Log (X);
      L2 := Ef.Log (L1);
      Est := (X / L1) * (0.11147910114 + 0.00223801350 * L1
                         + 0.44233207922 * L2 + 1.65236647896 * Ef.Log (L2));
      return Toint (Est + 0.5);
   end Semiprime_Count_Approx;
   function Nth_Semiprime_Approx (N : BI.Big_Integer) return Optional_Big is
      Native : Int.Optional_U64;
      X, L1, L2, Est : Double;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Semiprime_Index then
         Native := Nf.Nth_Semiprime_Approx (To_U64 (N));
         if Native.Defined then
            return Defined_Value (To_Big (Native.Value));
         end if;
      end if;
      X := To_Double (N) + 0.000000001;
      L1 := Ef.Log (X);
      L2 := Ef.Log (L1);
      Est := 0.966 * X * L1 / L2;
      return Defined_Value (Toint (Est + 0.5));
   end Nth_Semiprime_Approx;
   --  PP.pm: almost_prime_count_approx (the sub, for K of three or more
   --  and N of at least 2**K). The bounds come through the dispatch.
   function Count_Estimate (K : Natural; N : Big) return Big;
   function Count_Estimate (K : Natural; N : Big) return Big is
      Lo, Hi, Imult : Big;
      X, L1, L2, A, S, Est, Mult : Double;
   begin
      if Bit_Length (N) <= K then
         return 0;
      end if;
      Lo := Almost_Prime_Count_Lower (Small (K), N);
      Hi := Almost_Prime_Count_Upper (Small (K), N);
      if K = 3 then
         X := To_Double (N);
         L1 := Ef.Log (X);
         L2 := Ef.Log (L1);
         if X <= 638.0 then
            S := 1.554688;
            A := 0.865814;
         elsif X <= 1544.0 then
            S := 1.050000;
            A := 0.822256;
         elsif X <= 1927.0 then
            S := 0.625000;
            A := 0.791747;
         elsif X <= 486_586.0 then
            S := 2.865611;
            A := 1.004090;
         elsif X <= 1_913_680.0 then
            S := 2.790963;
            A := 0.999618;
         elsif X <= 22_347_532.0 then
            S := 2.719238;
            A := 0.995635;
         elsif X <= 2.95e8 then
            S := 2.584473;
            A := 0.988802;
         elsif X <= 4.20e9 then
            S := 2.457108;
            A := 0.983098;
         elsif X <= 7.07e10 then
            S := 2.352818;
            A := 0.978931;
         elsif X <= 1.36e12 then
            S := 2.269745;
            A := 0.975953;
         elsif X <= 4.1e13 then
            S := 2.203002;
            A := 0.973796;
         elsif X <= 9.2e14 then
            S := 2.148463;
            A := 0.972213;
         else
            S := 2.119279;
            A := 0.971438;
         end if;
         Est := 0.5 * A * X * ((L2 + 0.26153) * (L2 + 0.26153)) / (L1 + S)
           + 0.5;
         if Less (Est, Lo) then
            return Lo;
         elsif Greater (Est, Hi) then
            return Hi;
         end if;
         return Toint (Est);
      end if;
      if N < 4_294_967_296 and then K < 13 then
         Mult := 0.9;
      elsif K > 11 then
         Mult := 0.20;
      else
         Mult := 0.76;
      end if;
      if Is_Native (Lo) and then Is_Native (Hi) then
         return Toint (To_Double (Lo) + Signed_Double (Hi - Lo) * Mult + 0.5);
      end if;
      Imult := Perl_Int (Mult * 65_536.0);
      return ((Hi - Lo) * Imult + Lo * 65_536) / 65_536;
   end Count_Estimate;
   function Almost_Prime_Count_Approx (K, N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if K < 64 and then Fits_U64 (N) then
         return To_Big (Nf.Almost_Prime_Count_Approx (Nat (K), To_U64 (N)));
      elsif K = 0 then
         return (if N >= 1 then 1 else 0);
      elsif K = 1 then
         return Bc.Prime_Count_Approx (N);
      elsif K = 2 then
         return Semiprime_Count_Approx (N);
      elsif Small (Bit_Length (N)) <= K then
         return 0;
      end if;
      return Count_Estimate (Nat (K), N);
   end Almost_Prime_Count_Approx;
   function Almost_Prime_Count_Lower (K, N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if K < 64 and then Fits_U64 (N) then
         return To_Big (Nf.Almost_Prime_Count_Lower (Nat (K), To_U64 (N)));
      elsif Small (Bit_Length (N)) <= K then
         return 0;
      end if;
      return Count_Bound (Lower, Nat (K), N);
   end Almost_Prime_Count_Lower;
   function Almost_Prime_Count_Upper (K, N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if K < 64 and then Fits_U64 (N) then
         return To_Big (Nf.Almost_Prime_Count_Upper (Nat (K), To_U64 (N)));
      elsif Small (Bit_Length (N)) <= K then
         return 0;
      end if;
      return Count_Bound (Upper, Nat (K), N);
   end Almost_Prime_Count_Upper;
   --  A078843, as in _kap_reduce_nth of PP.pm: below index A (K) the first
   --  K-almost primes are twice the (K-1)-almost primes.
   A078843 : constant array (0 .. 60) of U64 :=
     [1, 2, 3, 5, 8, 14, 23, 39, 64, 103, 169, 269, 427, 676, 1065, 1669,
      2628, 4104, 6414, 10023, 15608, 24281, 37733, 58503, 90616, 140187,
      216625, 334527, 516126, 795632, 1225641, 1886570, 2901796, 4460359,
      6851532, 10518476, 16138642, 24748319, 37932129, 58110457, 88981343,
      136192537, 208364721, 318653143, 487128905, 744398307, 1137129971,
      1736461477, 2650785552, 4045250962, 6171386419, 9412197641,
      14350773978, 21874583987, 33334053149, 50783701654, 77348521640,
      117780873397, 179306456282, 272909472119, 415284741506];
   --  PP.pm: _kap_reduce_nth, the power of two to take out of the value.
   function Reduction (K : Natural; N : Big) return Natural;
   function Reduction (K : Natural; N : Big) return Natural is
      R : Natural := 0;
   begin
      if K <= 1 then
         return 0;
      elsif K > A078843'Last then
         if N >= To_Big (A078843 (A078843'Last)) then
            return 0;
         end if;
         R := K - A078843'Last;
      end if;
      while N < To_Big (A078843 (K - R)) loop
         R := R + 1;
      end loop;
      return R;
   end Reduction;
   --  PP.pm: _fast_small_nth_almost_prime, for an index below eight.
   Semi : constant array (1 .. 7) of Natural := [4, 6, 9, 10, 14, 15, 21];
   Triple : constant array (1 .. 7) of Natural :=
     [8, 12, 18, 20, 27, 28, 30];
   function Fast_Small (K : Natural; N : Big) return Big
     with Pre => K >= 2 and then N >= 1 and then N < 8;
   function Fast_Small (K : Natural; N : Big) return Big is
     (if K = 2 then Small (Semi (Nat (N)))
      else Small (Triple (Nat (N))) * Two ** (K - 3));
   --  PP.pm: _almost_prime_nth_asymptotic plus one, truncated: the first
   --  upper end of the search. A native N computes in doubles; a larger N
   --  in Math::BigFloat, here in the wider float.
   function First_High (K : Natural; N : Big) return Big;
   function First_High (K : Natural; N : Big) return Big is
      Numk : constant Natural :=
        K - (if K < 7 then 1 elsif K < 12 then 2 else (K - 6) / 4);
      X, Logx, Loglogx, Est : Double;
      Wx, Wlogx, Wloglogx, West : Wide;
   begin
      if Is_Native (N) then
         X := To_Double (N);
         Logx := Ef.Log (X);
         Loglogx := Ef.Log (Logx);
         Est := X * Logx;
         for I in 1 .. Numk loop
            Est := Est * (Double (I) / Loglogx);
         end loop;
         return Toint (1.0 + Est);
      end if;
      Wx := To_Wide (N);
      Wlogx := Wf.Log (Wx);
      Wloglogx := Wf.Log (Wlogx);
      West := Wx * Wlogx;
      for I in 1 .. Numk loop
         West := West * (Wide (I) / Wloglogx);
      end loop;
      return Trunc_Wide (1.0 + West);
   end First_High;
   --  One step of the bracket growth of PP.pm:
   --  int(1.02 * ("$hi"/"$rhi") * ("$n"-"$rhi")), whose double text must
   --  be an integer for vecsum (below 2**64), plus 100.
   function Step (Hi, Rhi, N : Big) return Big;
   function Step (Hi, Rhi, N : Big) return Big is
      Ratio, Diff, Prod : Double;
   begin
      if Rhi = 0 then
         Croak ("nth almost prime bound: division by a zero count");
      elsif Is_Native (Hi) and then Hi mod Rhi = 0 then
         --  Perl divides two native integers exactly when it can.
         Ratio := To_Double (Hi / Rhi);
      else
         Ratio := To_Double (Hi) / To_Double (Rhi);
      end if;
      if Is_Native (N) then
         Diff := Signed_Double (N - Rhi);
      else
         Diff := To_Double (N) - To_Double (Rhi);
      end if;
      Prod := 1.02 * Ratio * Diff;
      if not Finite (Prod) or else Prod >= Two_64_Double then
         Croak ("nth almost prime bound: search step above 2**64");
      elsif Prod < 0.0 then
         Croak ("nth almost prime bound: negative search step");
      end if;
      return Perl_Int (Prod) + 100;
   end Step;
   type Nth_Kind is (Approx, Low_Bound, High_Bound);
   function Nth_Value (Kind : Nth_Kind; K, N : Big) return Optional_Big;
   --  PP.pm: nth_almost_prime_lower and nth_almost_prime_upper after the
   --  small cases: grow the bracket from the asymptotic guess while the
   --  opposite count bound is below N, then bisect.
   function Search_Bound (Kind : Bound_Kind; K : Natural; N : Big)
      return Big;
   function Search_Bound (Kind : Bound_Kind; K : Natural; N : Big)
      return Big is
      Lo : Big := 5 * Two ** K;
      Hi : Big := First_High (K, N);
      Mid, Rhi : Big;
      function Count (X : Big) return Big is (Count_Bound (Kind, K, X));
   begin
      Rhi := Count (Hi);
      while Rhi < N loop
         Lo := Hi + 1;
         Hi := Hi + Step (Hi, Rhi, N);
         Rhi := Count (Hi);
      end loop;
      while Lo < Hi loop
         Mid := Lo + (Hi - Lo) / 2;
         if Count (Mid) < N then
            Lo := Mid + 1;
         else
            Hi := Mid;
         end if;
      end loop;
      return Lo;
   end Search_Bound;
   --  PP.pm: nth_almost_prime_approx after the small cases: bisect between
   --  the nth bounds on the count estimate.
   function Search_Estimate (K : Natural; N : Big) return Big;
   function Search_Estimate (K : Natural; N : Big) return Big is
      Lo : Big := Nth_Value (Low_Bound, Small (K), N).Value;
      Hi : Big := Nth_Value (High_Bound, Small (K), N).Value;
      Mid : Big;
   begin
      while Lo < Hi loop
         Mid := Lo + (Hi - Lo) / 2;
         if Count_Estimate (K, Mid) < N then
            Lo := Mid + 1;
         else
            Hi := Mid;
         end if;
      end loop;
      return Lo;
   end Search_Estimate;
   --  The three nth functions: the native (C) form where MPU uses it, else
   --  the PP.pm sub with its reductions.
   function Nth_Value (Kind : Nth_Kind; K, N : Big) return Optional_Big is
      Native : Int.Optional_U64;
      Kn, R : Natural;
      Inner : Optional_Big;
   begin
      if N = 0 then
         return Undefined;
      end if;
      if K < 64 and then Fits_U64 (N) then
         if K = 0 and then N > 1 then
            return Undefined;
         end if;
         Kn := Nat (K);
         Native := (case Kind is
                       when Approx =>
                          Nf.Nth_Almost_Prime_Approx (Kn, To_U64 (N)),
                       when Low_Bound =>
                          Nf.Nth_Almost_Prime_Lower (Kn, To_U64 (N)),
                       when High_Bound =>
                          Nf.Nth_Almost_Prime_Upper (Kn, To_U64 (N)));
         if Native.Defined and then Native.Value /= 0 then
            return Defined_Value (To_Big (Native.Value));
         end if;
      end if;
      Kn := Nat (K);
      if Kind = Approx then
         if N = 1 then
            return Defined_Value (Two ** Kn);
         elsif Kn = 0 then
            return Undefined;
         elsif Kn = 1 then
            return Bc.Nth_Prime_Approx (N);
         elsif Kn = 2 then
            return Nth_Semiprime_Approx (N);
         end if;
      elsif Kn = 0 then
         return Defined_Value (Small (if N = 1 then 1 else 0));
      elsif Kn = 1 then
         return (if Kind = Low_Bound then Bc.Nth_Prime_Lower (N)
                 else Bc.Nth_Prime_Upper (N));
      end if;
      if N < 8 then
         return Defined_Value (Fast_Small (Kn, N));
      end if;
      R := Reduction (Kn, N);
      if R > 0 then
         Inner := Nth_Value (Kind, Small (Kn - R), N);
         return Defined_Value (Inner.Value * Two ** R);
      end if;
      return Defined_Value
        (case Kind is
            when Approx => Search_Estimate (Kn, N),
            when Low_Bound => Search_Bound (Upper, Kn, N),
            when High_Bound => Search_Bound (Lower, Kn, N));
   end Nth_Value;
   function Nth_Almost_Prime_Approx (K, N : BI.Big_Integer)
      return Optional_Big is (Nth_Value (Approx, K, N));
   function Nth_Almost_Prime_Lower (K, N : BI.Big_Integer)
      return Optional_Big is (Nth_Value (Low_Bound, K, N));
   function Nth_Almost_Prime_Upper (K, N : BI.Big_Integer)
      return Optional_Big is (Nth_Value (High_Bound, K, N));
   --  The perfect powers and the prime powers.
   --  PP.pm: _perfect_power_count, the exact count above U64:
   --  1 + sum over K from 2 to log2 N of -moebius (K) * (rootint (N, K) - 1).
   function Perfect_Power_Total (N : Big) return Big;
   function Perfect_Power_Total (N : Big) return Big is
      Total : Big := 1;
      M : Integer;
   begin
      for K in 2 .. Ba.Logint (N, Two) loop
         M := Na.Moebius (Int.I128 (K));
         if M /= 0 then
            Total := Total
              - BI.To_Big_Integer (M) * (Ba.Rootint (N, Small (K)) - 1);
         end if;
      end loop;
      return Total;
   end Perfect_Power_Total;
   type Count_Kind is (Count_Approx, Count_Lower, Count_Upper);
   function Perfect_Power_Count (Kind : Count_Kind; N : Big) return Big;
   function Perfect_Power_Count (Kind : Count_Kind; N : Big) return Big is
   begin
      if Fits_U64 (N) then
         return To_Big
           (case Kind is
               when Count_Approx => Np.Perfect_Power_Count_Approx (To_U64 (N)),
               when Count_Lower => Np.Perfect_Power_Count_Lower (To_U64 (N)),
               when Count_Upper => Np.Perfect_Power_Count_Upper (To_U64 (N)));
      end if;
      return Perfect_Power_Total (N);
   end Perfect_Power_Count;
   --  PP.pm: prime_power_count_approx, _lower and _upper above U64: the sum
   --  of the prime count function of the integer roots, through the MPU
   --  dispatch (Big.Counts).
   function Prime_Power_Count (Kind : Count_Kind; N : Big) return Big;
   function Prime_Power_Count (Kind : Count_Kind; N : Big) return Big is
      Total : Big := 0;
      R : Big;
   begin
      if Fits_U64 (N) then
         return To_Big
           (case Kind is
               when Count_Approx => Np.Prime_Power_Count_Approx (To_U64 (N)),
               when Count_Lower => Np.Prime_Power_Count_Lower (To_U64 (N)),
               when Count_Upper => Np.Prime_Power_Count_Upper (To_U64 (N)));
      end if;
      for K in 1 .. Ba.Logint (N, Two) loop
         R := Ba.Rootint (N, Small (K));
         Total := Total
           + (case Kind is
                 when Count_Approx => Bc.Prime_Count_Approx (R),
                 when Count_Lower => Bc.Prime_Count_Lower (R),
                 when Count_Upper => Bc.Prime_Count_Upper (R));
      end loop;
      return Total;
   end Prime_Power_Count;
   function Perfect_Power_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer is (Perfect_Power_Count (Count_Approx, N));
   function Perfect_Power_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer is (Perfect_Power_Count (Count_Lower, N));
   function Perfect_Power_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer is (Perfect_Power_Count (Count_Upper, N));
   function Prime_Power_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer is (Prime_Power_Count (Count_Approx, N));
   function Prime_Power_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer is (Prime_Power_Count (Count_Lower, N));
   function Prime_Power_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer is (Prime_Power_Count (Count_Upper, N));
   --  A Math::BigFloat value without accuracy: the decimal
   --  Mant / 10**Scale. Sums are exact, as in PP.pm. The exact products of
   --  the nth_perfect_power_approx branch grow to thousands of decimals,
   --  past the size limit of Ada.Numerics.Big_Numbers: a product keeps
   --  Max_Scale decimals (truncated), and the error stays below 10**-200
   --  of the result before it is truncated to an integer.
   type Decimal is record
      Mant : Big;
      Scale : Natural := 0;
   end record;
   Max_Scale : constant := 300;
   function Whole (N : Big) return Decimal is ((Mant => N, Scale => 0));
   function Capped (X : Decimal) return Decimal is
     (if X.Scale <= Max_Scale then X
      else (Mant => X.Mant / Ten ** (X.Scale - Max_Scale),
            Scale => Max_Scale));
   function "*" (X, Y : Decimal) return Decimal is
     (Capped ((Mant => X.Mant * Y.Mant, Scale => X.Scale + Y.Scale)));
   function "+" (X, Y : Decimal) return Decimal is
     (if X.Scale <= Y.Scale
      then (Mant => X.Mant * Ten ** (Y.Scale - X.Scale) + Y.Mant,
            Scale => Y.Scale)
      else (Mant => X.Mant + Y.Mant * Ten ** (X.Scale - Y.Scale),
            Scale => X.Scale));
   function "-" (X : Decimal) return Decimal is
     ((Mant => -X.Mant, Scale => X.Scale));
   function "-" (X, Y : Decimal) return Decimal is (X + (-Y));
   function "**" (X : Decimal; K : Positive) return Decimal;
   function "**" (X : Decimal; K : Positive) return Decimal is
      Result : Decimal := X;
   begin
      for I in 2 .. K loop
         Result := Result * X;
      end loop;
      return Result;
   end "**";
   --  Math::BigFloat as_int and PP.pm toint of a Math::BigFloat: the
   --  integer part, truncated toward zero.
   function Truncate (X : Decimal) return Big is (X.Mant / Ten ** X.Scale);
   --  Math::BigFloat->new of a Perl double: the value of its 15-digit text.
   function Text_Of (D : Double) return Decimal
     with Pre => D > 0.0;
   function Text_Of (D : Double) return Decimal is
      Num, Den : Big;
      Result : Decimal;
   begin
      Text_Value (D, Num, Den);
      Result.Mant := Num;
      while Den > 1 loop
         Den := Den / 10;
         Result.Scale := Result.Scale + 1;
      end loop;
      return Result;
   end Text_Of;
   --  The fractional powers of Math::BigFloat bpow and broot without an
   --  accuracy: the value rounded to Big_Digits significant digits (ties to
   --  even). They are computed in fixed point with Work_Digits decimals,
   --  far below the rounding unit of the result.
   Big_Digits : constant := 40;
   Work_Digits : constant := 90;
   Work_Unit : constant Big := Ten ** Work_Digits;
   --  The logarithms are those of the shared fixed-point package
   --  (Big.Fixed, 100 decimals), cut to the Work_Digits decimals.
   Cut : constant Big := Ten ** (Fx.Scale_Digits - Work_Digits);
   function Ln_Two return Big is (Fx.Ln (2 * Fx.Unit) / Cut);
   --  ln (A / B) in fixed point, for positive A and B with A >= B.
   function Ln_Ratio (A, B : Big) return Big
     with Pre => A > 0 and then B > 0 and then A >= B;
   function Ln_Ratio (A, B : Big) return Big is
     (Fx.Ln (A * Fx.Unit / B) / Cut);
   --  exp (T) for a fixed-point T >= 0, as the fixed-point Mantissa times
   --  2**Shift. Big.Fixed has no exp: this is the only one of the Big units.
   procedure Exp_Fixed (T : Big; Mantissa : out Big; Shift : out Natural)
     with Pre => T >= 0;
   procedure Exp_Fixed (T : Big; Mantissa : out Big; Shift : out Natural) is
      L2 : constant Big := Ln_Two;
      R, Term : Big;
      I : Natural := 0;
   begin
      Shift := Nat (T / L2);
      R := T - Small (Shift) * L2;
      Term := Work_Unit;
      Mantissa := Work_Unit;
      loop
         I := I + 1;
         Term := Term * R / (Work_Unit * Small (I));
         exit when Term = 0;
         Mantissa := Mantissa + Term;
      end loop;
   end Exp_Fixed;
   --  X ** (Num / Den) rounded to Big_Digits significant digits, for X of
   --  at least one and a positive exponent.
   function Power (X : Decimal; Num, Den : Big) return Decimal
     with Pre => X.Mant >= Ten ** X.Scale and then Num > 0 and then Den > 0;
   function Power (X : Decimal; Num, Den : Big) return Decimal is
      Mantissa, Q, R, Half : Big;
      Shift, Length : Natural;
      E : Integer;
   begin
      Exp_Fixed (Ln_Ratio (X.Mant, Ten ** X.Scale) * Num / Den,
                 Mantissa, Shift);
      Mantissa := Mantissa * Two ** Shift;
      Length := Image (Mantissa)'Length;
      if Length <= Big_Digits then
         return (Mant => Mantissa, Scale => Work_Digits);
      end if;
      Q := Mantissa / Ten ** (Length - Big_Digits);
      R := Mantissa - Q * Ten ** (Length - Big_Digits);
      Half := 5 * Ten ** (Length - Big_Digits - 1);
      if R > Half or else (R = Half and then Q mod 2 = 1) then
         Q := Q + 1;
      end if;
      E := Length - Big_Digits - Work_Digits;
      if E >= 0 then
         return Whole (Q * Ten ** E);
      end if;
      return (Mant => Q, Scale => -E);
   end Power;
   --  N ** (P / Q) with the exponent the Perl double P / Q, as PP.pm
   --  writes $n**(P/Q).
   function Power_Of (N : Decimal; P, Q : Positive) return Decimal;
   function Power_Of (N : Decimal; P, Q : Positive) return Decimal is
      E : constant Decimal := Text_Of (Double (P) / Double (Q));
   begin
      return Power (N, E.Mant, Ten ** E.Scale);
   end Power_Of;
   function Const (D : Double) return Decimal renames Text_Of;
   type Nth_Power_Kind is (Pp_Approx, Pp_Lower, Pp_Upper);
   --  PP.pm: nth_perfect_power_approx, _lower and _upper for an index
   --  above 2**32 (the Math::BigFloat branches).
   function Perfect_Power_Formula (Kind : Nth_Power_Kind; Index : Big)
      return Big;
   function Perfect_Power_Formula (Kind : Nth_Power_Kind; Index : Big)
      return Big is
      N : constant Decimal := Whole (Index);
      M2 : constant Decimal := Whole (-Two);
      P2 : constant Decimal := Whole (Two);
      Pp : Decimal;
      R143, R105, N15, N13, N11, N7, N5, N3 : Decimal;
   begin
      if Kind /= Pp_Approx then
         Pp := N * N + Const (13.0 / 3.0) * Power_Of (N, 4, 3)
           + Const (32.0 / 15.0) * Power_Of (N, 16, 15);
         Pp := Pp + (M2 * Power_Of (N, 5, 3) + M2 * Power_Of (N, 7, 5));
         Pp := Pp + (M2 * Power_Of (N, 9, 7) + P2 * Power_Of (N, 12, 10));
         if Kind = Pp_Lower then
            Pp := Pp
              + (M2 * Power_Of (N, 13, 11) + M2 * Power_Of (N, 15, 13));
            Pp := Pp + Const (1.5);
         else
            Pp := Pp + P2 * Power_Of (N, 16, 14);
            Pp := Pp - Const (3.5);
         end if;
         return Truncate (Pp);
      end if;
      --  broot (143) and broot (105), then exact integer powers.
      R143 := Power (N, 1, Small (143));
      R105 := Power (N, 1, Small (105));
      N15 := R105 ** 7;
      N13 := R143 ** 11;
      N11 := R143 ** 13;
      N7 := R105 ** 15;
      N5 := R105 ** 21;
      N3 := R105 ** 35;
      Pp := N * N + Const (13.0 / 3.0) * N * N3
        + Const (32.0 / 15.0) * N * N15;
      Pp := Pp + (M2 * N * N3 ** 2 + M2 * N * N5 ** 2);
      Pp := Pp + (M2 * N * N7 ** 2 + P2 * N * N5);
      Pp := Pp + (M2 * N * N11 ** 2 + M2 * N * N13 ** 2);
      Pp := Pp + (P2 * N * N7 + P2 * N * N15 ** 2);
      declare
         E : constant Decimal := Const (16.82352941176470588);
      begin
         Pp := Pp - Const (0.48) * N * Power (R143, E.Mant, Ten ** E.Scale);
      end;
      Pp := Pp - Const (1.5);
      return Truncate (Pp);
   end Perfect_Power_Formula;
   function Nth_Perfect (Kind : Nth_Power_Kind; N : Big) return Optional_Big;
   function Nth_Perfect (Kind : Nth_Power_Kind; N : Big) return Optional_Big
   is
      Native : Int.Optional_U64;
   begin
      --  XS.xs calls the C code for every index up to the native maximum,
      --  so the small table of PP.pm is never reached.
      if N = 0 then
         return Undefined;
      elsif N <= To_Big (Np.Max_Perfect_Power_Index) then
         Native := (case Kind is
                       when Pp_Approx =>
                          Np.Nth_Perfect_Power_Approx (To_U64 (N)),
                       when Pp_Lower =>
                          Np.Nth_Perfect_Power_Lower (To_U64 (N)),
                       when Pp_Upper =>
                          Np.Nth_Perfect_Power_Upper (To_U64 (N)));
         return Defined_Value (To_Big (Native.Value));
      end if;
      return Defined_Value (Perfect_Power_Formula (Kind, N));
   end Nth_Perfect;
   function Nth_Perfect_Power_Approx (N : BI.Big_Integer)
      return Optional_Big is (Nth_Perfect (Pp_Approx, N));
   function Nth_Perfect_Power_Lower (N : BI.Big_Integer)
      return Optional_Big is (Nth_Perfect (Pp_Lower, N));
   function Nth_Perfect_Power_Upper (N : BI.Big_Integer)
      return Optional_Big is (Nth_Perfect (Pp_Upper, N));
   --  PP.pm: nth_prime_power_approx, _lower and _upper above the native
   --  index range. The search starts at
   --  int (0.98 * nth_prime_lower (N) - 400), which is NaN when
   --  nth_prime_lower (N) is a Math::BigInt, and ends at nth_prime_upper (N).
   --  _binary_search returns one less than the least value whose count
   --  reaches N.
   function Nth_Prime_Pow (Kind : Count_Kind; N : Big) return Optional_Big;
   function Nth_Prime_Pow (Kind : Count_Kind; N : Big) return Optional_Big
   is
      Native : Int.Optional_U64;
      Low_Prime : Big;
      Lo, Hi, Mid : Big;
      Count_Of : Count_Kind;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= To_Big (Np.Max_Prime_Index) then
         Native := (case Kind is
                       when Count_Approx =>
                          Np.Nth_Prime_Power_Approx (To_U64 (N)),
                       when Count_Lower =>
                          Np.Nth_Prime_Power_Lower (To_U64 (N)),
                       when Count_Upper =>
                          Np.Nth_Prime_Power_Upper (To_U64 (N)));
         return Defined_Value (To_Big (Native.Value));
      end if;
      Low_Prime := Bc.Nth_Prime_Lower (N).Value;
      if not Is_Native (Low_Prime) then
         raise Not_A_Number with "nth prime power: 0.98 * a Math::BigInt";
      end if;
      Lo := Perl_Int (0.98 * To_Double (Low_Prime) - 400.0);
      Hi := Bc.Nth_Prime_Upper (N).Value;
      --  The lower search uses the count upper bound and the reverse.
      Count_Of := (case Kind is
                      when Count_Approx => Count_Approx,
                      when Count_Lower => Count_Upper,
                      when Count_Upper => Count_Lower);
      while Lo < Hi loop
         Mid := Lo + (Hi - Lo) / 2;
         if Prime_Power_Count (Count_Of, Mid) < N then
            Lo := Mid + 1;
         else
            Hi := Mid;
         end if;
      end loop;
      return Defined_Value
        (if Kind = Count_Upper then Lo else Lo - 1);
   end Nth_Prime_Pow;
   function Nth_Prime_Power_Approx (N : BI.Big_Integer)
      return Optional_Big is (Nth_Prime_Pow (Count_Approx, N));
   function Nth_Prime_Power_Lower (N : BI.Big_Integer)
      return Optional_Big is (Nth_Prime_Pow (Count_Lower, N));
   function Nth_Prime_Power_Upper (N : BI.Big_Integer)
      return Optional_Big is (Nth_Prime_Pow (Count_Upper, N));
   --  The inverse of li, the lucky numbers, the Ramanujan primes and the
   --  twin primes. constants.h: the last index XS.xs sends to the C code
   --  of each nth function (64-bit build).
   Max_Lucky_Index : constant Big := 395_236_168_661_920_929;
   Max_Ramanujan_Index : constant Big := 12_975_810_317_986_308;
   Max_Twin_Index : constant Big := 12_975_810_317_986_308;
   --  XS.xs: inverse_li calls the C code up to 10**12.
   Native_Inverse_Li_Limit : constant Big := 1_000_000_000_000;
   --  Perl's int () of a non-negative double: an integer below 2**64,
   --  else a double, which MPU prints by its 15-digit text.
   function Perl_Int_Value (D : Double) return Big
     with Pre => D >= 0.0;
   function Perl_Int_Value (D : Double) return Big is
     (if D < Two_64_Double then Perl_Int (D) else Toint (D));
   --  Perl's int () of a double below 2**64 that may be negative.
   function Signed_Int (D : Double) return Big
     with Pre => D < Two_64_Double;
   function Signed_Int (D : Double) return Big is
     (if D >= 0.0 then Perl_Int (D) else -Perl_Int (-D));
   type Value_Of is access function (X : Big) return Big;
   type Early_Stop is (No_Stop, Native_Ratio, Float_Ratio);
   --  PP.pm: _binary_search. Bisect [Lo, Hi] for the least X whose value
   --  reaches N and return it less one. The early stop ($exitsub) returns
   --  the midpoint where (Hi - Lo) / Lo is below 1e-15: Native_Ratio
   --  divides two native integers in doubles (a Math::BigInt quotient is
   --  an integer, and Math::BigInt compares it with 1e-15 as NaN, never
   --  below); Float_Ratio divides two Math::BigFloat values (40 digits).
   function Binary_Search
     (N, Low, High : Big; Value : not null Value_Of;
      Stop : Early_Stop := No_Stop) return Big;
   function Binary_Search
     (N, Low, High : Big; Value : not null Value_Of;
      Stop : Early_Stop := No_Stop) return Big is
      Tiny : constant Fx.Fixed := Fx.From_Text ("0.000000000000001");
      Lo : Big := Low;
      Hi : Big := High;
      Mid : Big;
      function Stopped return Boolean;
      function Stopped return Boolean is
         Ratio : Fx.Number;
      begin
         if Stop = Native_Ratio then
            return Is_Native (Hi)
              and then To_Double (Hi - Lo) / To_Double (Lo) < 1.0e-15;
         elsif Stop = Float_Ratio then
            Ratio := Fx."/" (Fx.Make (Fx.From_Int (Hi - Lo)),
                             Fx.Make (Fx.From_Int (Lo)));
            return Ratio.Val < Tiny;
         end if;
         return False;
      end Stopped;
   begin
      while Lo < Hi loop
         Mid := Lo + (Hi - Lo) / 2;
         if Stopped then
            return Mid;
         elsif Value (Mid) < N then
            Lo := Mid + 1;
         else
            Hi := Mid;
         end if;
      end loop;
      return Lo - 1;
   end Binary_Search;
   --  The convergent li series of the shared fixed-point package reaches
   --  N at T.
   function Li_Reaches (T, N : Big) return Boolean is
     (Fx.Li (T) >= Fx.From_Int (N));
   function Inverse_Li (N : BI.Big_Integer) return BI.Big_Integer is
      T, Move, Lo, Hi, Mid, Step : Big;
   begin
      if N <= Native_Inverse_Li_Limit then
         return To_Big (U64 (Nr.Inverse_Li (To_Double (N))));
      end if;
      --  PP.pm: the double inverse (inverse_li_nv of real.c, as MPU calls
      --  it), toint of it plus one half, at most ten Newton steps
      --  T - trunc ((li (T) - N) * ln T), then a bracket that doubles its
      --  step and a bisection to the least T with li (T) >= N.
      T := Toint (Nr.Inverse_Li_Nv (To_Double (N)) + 0.5);
      for I in 1 .. 10 loop
         Move := Fx.To_Int (Fx.Mul (Fx.Li (T) - Fx.From_Int (N),
                                    Fx.Ln (Fx.From_Int (T))));
         exit when Move = 0;
         T := T - Move;
      end loop;
      Step := 1;
      if Li_Reaches (T, N) then
         Hi := T;
         Lo := T - Step;
         while Li_Reaches (Lo, N) loop
            Hi := Lo;
            Step := 2 * Step;
            Lo := T - Step;
         end loop;
      else
         Lo := T;
         Hi := T + Step;
         while not Li_Reaches (Hi, N) loop
            Lo := Hi;
            Step := 2 * Step;
            Hi := T + Step;
         end loop;
      end if;
      while Hi - Lo > 1 loop
         Mid := (Lo + Hi) / 2;
         if Li_Reaches (Mid, N) then
            Hi := Mid;
         else
            Lo := Mid;
         end if;
      end loop;
      return Hi;
   end Inverse_Li;
   --  PP.pm: nth_lucky_approx above the native index (N above 10**7):
   --  the double floor (N * (ln N + (0.5 + c) * (ln ln N)**2) + 0.5) with
   --  c = -0.0440 (0.5 + c is the double 0.456, as Perl adds them).
   Lucky_Mult : constant Double := 0.5 - 0.0440;
   function Lucky_Estimate (N : Big) return Double;
   function Lucky_Estimate (N : Big) return Double is
      X : constant Double := To_Double (N);
      Logn : constant Double := Ef.Log (X);
      Loglogn : constant Double := Ef.Log (Logn);
   begin
      return Double'Floor
        (X * (Logn + Lucky_Mult * Loglogn * Loglogn) + 0.5);
   end Lucky_Estimate;
   function Nth_Lucky_Approx (N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Lucky_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Lucky_Approx (To_U64 (N)).Value));
      end if;
      return Defined_Value (Perl_Int_Value (Lucky_Estimate (N)));
   end Nth_Lucky_Approx;
   function Nth_Lucky_Lower (N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Lucky_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Lucky_Lower (To_U64 (N)).Value));
      end if;
      return Defined_Value
        (Perl_Int_Value (Double'Floor (0.996 * Lucky_Estimate (N))));
   end Nth_Lucky_Lower;
   function Nth_Lucky_Upper (N : BI.Big_Integer) return Optional_Big is
      B : Double;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Lucky_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Lucky_Upper (To_U64 (N)).Value));
      end if;
      --  1 + int (...): an integer sum below 2**64, else a double one.
      B := Double'Floor (1.0033 * Lucky_Estimate (N) + 0.5);
      return Defined_Value
        (if B < Two_64_Double then Perl_Int (B) + 1 else Toint (B + 1.0));
   end Nth_Lucky_Upper;
   function Lucky_Approx_Value (X : Big) return Big is
     (Nth_Lucky_Approx (X).Value);
   function Lucky_Lower_Value (X : Big) return Big is
     (Nth_Lucky_Lower (X).Value);
   function Lucky_Upper_Value (X : Big) return Big is
     (Nth_Lucky_Upper (X).Value);
   --  PP.pm: lucky_count_approx, _lower and _upper above U64. The search
   --  runs between int () of the simple count bounds of PP.pm (N above
   --  10017000), which are doubles at 2**64 and more: Perl subtracts and
   --  shifts such a bound as a double, and a search value of 2**64 or more
   --  (or below zero) dies in validate_integer_nonneg of nth_lucky_*.
   function Lucky_Count (Value : not null Value_Of; N : Big) return Big;
   function Lucky_Count (Value : not null Value_Of; N : Big) return Big is
      X : constant Double := To_Double (N);
      L : constant Double := Ef.Log (X);
      Lo_D : constant Double :=
        Double'Floor ((1.03670 - L / 299.0) * X / L * 0.99);
      Hi_D : constant Double :=
        Double'Floor (X / (1.065 * L - 0.55 - 3.1 / L - 2.85 / (L * L)));
      Hi_Double : Boolean := Hi_D >= Two_64_Double;
      Lo, Hi, Mid : Big;
      Span : Double;
   begin
      if Lo_D >= Two_64_Double then
         if Hi_D > Lo_D then
            Croak ("lucky count: a search value of 2**64 or more");
         end if;
         --  The loop does not run: $lo - 1 of a double.
         return Toint (Lo_D - 1.0);
      end if;
      Lo := Signed_Int (Lo_D);
      Hi := Lo;
      if not Hi_Double then
         Hi := Signed_Int (Hi_D);
      end if;
      while (if Hi_Double then Greater (Hi_D, Lo) else Lo < Hi) loop
         if not Hi_Double then
            Mid := Lo + (Hi - Lo) / 2;
         else
            --  ($hi - $lo) >> 1 of a double: its UV, at most U64'Last.
            Span := Hi_D - Signed_Double (Lo);
            Mid := To_Big (U64'Last);
            if Span < Two_64_Double then
               Mid := Perl_Int (Span);
            end if;
            Mid := Lo + Mid / 2;
         end if;
         if Mid < 0 or else Mid >= Two_64 then
            Croak ("lucky count: a search value outside 0 .. 2**64-1");
         elsif Value (Mid) < N then
            Lo := Mid + 1;
         else
            Hi := Mid;
            Hi_Double := False;
         end if;
      end loop;
      return Lo - 1;
   end Lucky_Count;
   function Lucky_Count_Approx (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Lucky_Count_Approx (To_U64 (N)));
      end if;
      return Lucky_Count (Lucky_Approx_Value'Access, N);
   end Lucky_Count_Approx;
   function Lucky_Count_Lower (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Lucky_Count_Lower (To_U64 (N)));
      end if;
      return Lucky_Count (Lucky_Upper_Value'Access, N);
   end Lucky_Count_Lower;
   function Lucky_Count_Upper (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Lucky_Count_Upper (To_U64 (N)));
      end if;
      return 1 + Lucky_Count (Lucky_Lower_Value'Access, N);
   end Lucky_Count_Upper;
   --  PP.pm: nth_ramanujan_prime_lower and _upper above the native index
   --  (N above 3.1e9 and 10**10): nth_prime_lower (2 * N) and
   --  (346 * nth_prime_upper (3 * N)) >> 9, through the MPU dispatch of
   --  Big.Counts.
   function Ramanujan_Lower (N : Big) return Big is
     (Bc.Nth_Prime_Lower (2 * N).Value);
   function Ramanujan_Upper (N : Big) return Big is
     (346 * Bc.Nth_Prime_Upper (3 * N).Value / 512);
   function Nth_Ramanujan_Prime_Approx (N : BI.Big_Integer)
      return Optional_Big is
      Lo, Hi : Big;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Ramanujan_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Ramanujan_Prime_Approx (To_U64 (N)).Value));
      end if;
      Lo := Ramanujan_Lower (N);
      Hi := Ramanujan_Upper (N);
      return Defined_Value (Lo + (Hi - Lo) / 2);
   end Nth_Ramanujan_Prime_Approx;
   function Nth_Ramanujan_Prime_Lower (N : BI.Big_Integer)
      return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Ramanujan_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Ramanujan_Prime_Lower (To_U64 (N)).Value));
      end if;
      return Defined_Value (Ramanujan_Lower (N));
   end Nth_Ramanujan_Prime_Lower;
   function Nth_Ramanujan_Prime_Upper (N : BI.Big_Integer)
      return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Ramanujan_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Ramanujan_Prime_Upper (To_U64 (N)).Value));
      end if;
      return Defined_Value (Ramanujan_Upper (N));
   end Nth_Ramanujan_Prime_Upper;
   function Ramanujan_Approx_Value (X : Big) return Big is
     (Nth_Ramanujan_Prime_Approx (X).Value);
   function Ramanujan_Lower_Value (X : Big) return Big is
     (Nth_Ramanujan_Prime_Lower (X).Value);
   function Ramanujan_Upper_Value (X : Big) return Big is
     (Nth_Ramanujan_Prime_Upper (X).Value);
   --  PP.pm: ramanujan_prime_count_* above U64 search between
   --  prime_count_lower (N) / 3 and prime_count_upper (N) >> 1.
   function Ramanujan_Prime_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Ramanujan_Prime_Count_Lower (To_U64 (N)));
      end if;
      return Binary_Search
        (N, Bc.Prime_Count_Lower (N) / 3, Bc.Prime_Count_Upper (N) / 2,
         Ramanujan_Upper_Value'Access);
   end Ramanujan_Prime_Count_Lower;
   function Ramanujan_Prime_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Ramanujan_Prime_Count_Upper (To_U64 (N)));
      end if;
      return 1 + Binary_Search
        (N, Bc.Prime_Count_Lower (N) / 3, Bc.Prime_Count_Upper (N) / 2,
         Ramanujan_Lower_Value'Access);
   end Ramanujan_Prime_Count_Upper;
   function Ramanujan_Prime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer is
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Ramanujan_Prime_Count_Approx (To_U64 (N)));
      end if;
      return Binary_Search
        (N, Ramanujan_Prime_Count_Lower (N), Ramanujan_Prime_Count_Upper (N),
         Ramanujan_Approx_Value'Access, Native_Ratio);
   end Ramanujan_Prime_Count_Approx;
   function Twin_Prime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer is
      X, Logn, Li2 : Double;
   begin
      if Fits_U64 (N) then
         return To_Big (Nf.Twin_Prime_Count_Approx (To_U64 (N)));
      end if;
      --  PP.pm above 32e6, without the empirical correction factor.
      X := To_Double (N);
      Logn := Ef.Log (X);
      Li2 := Nr.Exponentialintegral (Logn) + 2.8853900817779268147198494
        - X / Logn;
      return Perl_Int_Value (1.32032363169373914785562422 * Li2 + 0.5);
   end Twin_Prime_Count_Approx;
   function Twin_Count_Value (X : Big) return Big is
     (Twin_Prime_Count_Approx (X));
   function Nth_Twin_Prime_Approx (N : BI.Big_Integer) return Optional_Big
   is
      Logn, Scaled : Fx.Number;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Max_Twin_Index then
         return Defined_Value
           (To_Big (Nf.Nth_Twin_Prime_Approx (To_U64 (N)).Value));
      end if;
      --  PP.pm above 1e16: N is a Math::BigFloat, ln N is rounded to 40
      --  digits, and the products N * ln N * ln N, 0.7 * and 1.1 * it are
      --  exact; int () truncates.
      Logn := Fx.Ln (Fx.Make (Fx.From_Int (N)));
      Scaled := Fx."*" (Fx."*" (Fx.Make (Fx.From_Int (N)), Logn), Logn);
      return Defined_Value
        (Binary_Search
           (N, Fx.To_Int (Fx."*" (Fx.Num ("0.7"), Scaled).Val),
            Fx.To_Int (Fx."*" (Fx.Num ("1.1"), Scaled).Val),
            Twin_Count_Value'Access, Float_Ratio));
   end Nth_Twin_Prime_Approx;
end Math_Prime_Util.Big.Family_Bounds;
