with Ada.Numerics.Long_Elementary_Functions;
with Interfaces;
with Math_Prime_Util.Count;
with Math_Prime_Util.Sieve;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;

package body Math_Prime_Util.Arith is
   use type U128;

   --  Segmented factor sieve, following totients.c: range_totient and
   --  moebius.c: range_moebius. Bound the prime workspace for high offsets;
   --  factor only residual cofactors after shared small-prime removal.
   procedure Range_Values
     (Low, High : U64; Phi : Boolean;
      Totients : out U64_Vectors.Vector; Mu : out Sign_Vectors.Vector)
     with SPARK_Mode => Off;

   procedure Range_Values
     (Low, High : U64; Phi : Boolean;
      Totients : out U64_Vectors.Vector; Mu : out Sign_Vectors.Vector)
   is
      Remaining : U64_Vectors.Vector;
      Primes : constant Sieve.Prime_Vectors.Vector :=
        Sieve.Primes (U64'Min (Int.Sqrtint (High), 100_000));
      Offset, J, R : U64;
      Index : Natural;
   begin
      for I in 0 .. Natural (High - Low) loop
         Remaining.Append (Low + U64 (I));
         if Phi then
            Totients.Append (Remaining (I));
         else
            Mu.Append ((if Remaining (I) = 0 then 0 else 1));
         end if;
      end loop;
      for P of Primes loop
         Offset := (P - Low mod P) mod P;
         if Offset <= High - Low then
            J := Low + Offset;
            loop
               Index := Natural (J - Low);
               R := Remaining (Index);
               if R > 1 then
                  if Phi then
                     Totients (Index) := Totients (Index) / P * (P - 1);
                  else
                     Mu (Index) := -Mu (Index);
                  end if;
                  R := R / P;
                  if R mod P = 0 and then not Phi then
                     Mu (Index) := 0;
                  end if;
                  while R mod P = 0 loop
                     R := R / P;
                  end loop;
                  Remaining (Index) := R;
               end if;
               exit when High - J < P;
               J := J + P;
            end loop;
         end if;
      end loop;
      for I in 0 .. Natural (High - Low) loop
         if Remaining (I) > 1 then
            if Phi then
               Totients (I) := Totients (I) / Remaining (I)
                 * Euler_Phi (I128 (Remaining (I)));
            else
               Mu (I) := Mu (I) * Moebius (I128 (Remaining (I)));
            end if;
         end if;
      end loop;
   end Range_Values;

   function Euler_Phi_Range (Low, High : U64) return U64_Vectors.Vector is
      Result : U64_Vectors.Vector;
      Mu : Sign_Vectors.Vector;
   begin
      Range_Values (Low, High, True, Result, Mu);
      return Result;
   end Euler_Phi_Range;

   function Moebius_Range (Low, High : U64) return Sign_Vectors.Vector is
      Totients : U64_Vectors.Vector;
      Result : Sign_Vectors.Vector;
   begin
      Range_Values (Low, High, False, Totients, Result);
      return Result;
   end Moebius_Range;

   function Euler_Phi (N : Signed_Input) return U64 is
      Result : U64;
      Last : U64 := 0;
      Factors : Factor.Factor_List;
   begin
      if N <= 0 then
         return 0;
      end if;
      Result := U64 (N);
      Factors := Factor.Factor (Result);
      for I in 1 .. Factors.Count loop
         declare
            P : constant U64 := Factors.Value (I);
         begin
            if P /= Last then
               Result := Result / P * (P - 1);
               Last := P;
            end if;
         end;
      end loop;
      return Result;
   end Euler_Phi;

   function Jordan_Totient (K, N : U64) return Optional_U64 is
      Result : U128 := 1;
      Last : U64 := 0;
      Power : Optional_U64;
      Term : U64;
      Factors : constant Factor.Factor_List := Factor.Factor (N);
   begin
      if N <= 1 or else K = 0 then
         return (Defined => True, Value => (if N = 1 then 1 else 0));
      end if;
      for I in 1 .. Factors.Count loop
         declare
            P : constant U64 := Factors.Value (I);
         begin
            Power := Int.Powint (P, K);
            if not Power.Defined then
               --  2**64 - 1 still fits when a prime power is exactly 2**64.
               if P = 2 and then K = 64 and then Last = 0 then
                  Term := U64'Last;
               else
                  return (Defined => False);
               end if;
            else
               Term := Power.Value - (if P = Last then 0 else 1);
            end if;
            Result := Result * U128 (Term);
            if Result > U128 (U64'Last) then
               return (Defined => False);
            end if;
            Last := P;
         end;
      end loop;
      return (Defined => True, Value => U64 (Result));
   end Jordan_Totient;

   function Moebius (N : Signed_Input) return Sign_Value is
      Result : Sign_Value := 1;
      Last : U64 := 0;
      Factors : Factor.Factor_List;
   begin
      if N = 0 then
         return 0;
      end if;
      Factors := Factor.Factor (U64 (abs N));
      for I in 1 .. Factors.Count loop
         declare
            P : constant U64 := Factors.Value (I);
         begin
            if P = Last then
               return 0;
            end if;
            Result := -Result;
            Last := P;
         end;
      end loop;
      return Result;
   end Moebius;

   function Liouville (N : U64) return Liouville_Value is
   begin
      if N = 0 then
         return -1;
      end if;
      return (if Factor.Factor (N).Count mod 2 = 0 then 1 else -1);
   end Liouville;

   function Exp_Mangoldt (N : U64) return U64 is
      F : constant Factor.Factor_List := Factor.Factor (N);
   begin
      if N <= 1 then
         return 1;
      end if;
      for I in 2 .. F.Count loop
         if F.Value (I) /= F.Value (1) then
            return 1;
         end if;
      end loop;
      return F.Value (1);
   end Exp_Mangoldt;

   --  moebius.c: the 16-bit prefix table M of mertens_array and the result
   --  hash of _insert_mert_hash / _get_mert_hash. Both are vectors, thus
   --  heap storage that finalization releases when Mertens returns or
   --  propagates an exception. No table is a stack object.
   package Prefix_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Interfaces.Integer_16,
      "=" => Interfaces."=");

   type Mertens_Value is record
      Key : U64 := 0;
      Sum : Int.I128 := 0;
   end record;

   package Mertens_Hash_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Mertens_Value);

   --  moebius.c: MERTENS_HASH_PROBES.
   Mertens_Hash_Probes : constant := 8;

   --  moebius.c: a 16-bit signed short overflows at maxmu > 7613644883.
   Mertens_Short_Limit : constant U64 := 7_613_644_883;

   --  A vector holds at most Count_Type'Last elements; the table index
   --  stops one below. Above it, _rmertens recurses for M (k) as well.
   Mertens_Table_Limit : constant U64 :=
     U64 (Ada.Containers.Count_Type'Last) - 1;

   --  moebius.c: _mertens_context_create, mertens_array, _rmertens and
   --  mertens. The table size follows the cube root of N (maxmu), the
   --  large values go to a fixed-size hash, as in the C reference.
   function Mertens (N : U64) return Int.I128
     with SPARK_Mode => Off
   is
      use type Interfaces.Integer_8;
      Cube : constant U64 := Int.Rootint (N, 3);
      Sqrt_N : constant U64 := Int.Sqrtint (N);
      Max_Mu : U64 := Cube * Cube;
      Hash_Size : U64 := 100 + 8 * Cube;
      Table : Prefix_Vectors.Vector;
      Hash : Mertens_Hash_Vectors.Vector;

      function R_Mertens (X : U64) return Int.I128;

      function Lookup (X : U64) return Int.I128 is
        (if X <= Max_Mu then Int.I128 (Table.Element (Natural (X)))
         else R_Mertens (X));

      --  moebius.c: _get_mert_hash. Linear probes from X mod size.
      function Get (X : U64; Sum : out Int.I128) return Boolean;
      function Get (X : U64; Sum : out Int.I128) return Boolean is
         Index : U64 := X mod Hash_Size;
         Item : Mertens_Value;
      begin
         Sum := 0;
         for Probe in 1 .. Mertens_Hash_Probes loop
            Item := Hash.Element (Natural (Index));
            exit when Item.Key = 0;
            if Item.Key = X then
               Sum := Item.Sum;
               return True;
            end if;
            Index := (if Index = Hash_Size - 1 then 0 else Index + 1);
         end loop;
         return False;
      end Get;

      --  moebius.c: _insert_mert_hash. A full probe run overwrites the
      --  home slot; the hash is a cache, not a complete map.
      procedure Insert (X : U64; Sum : Int.I128);
      procedure Insert (X : U64; Sum : Int.I128) is
         Home : constant U64 := X mod Hash_Size;
         Index : U64 := Home;
         Free : Boolean := False;
      begin
         for Probe in 1 .. Mertens_Hash_Probes loop
            declare
               Key : constant U64 := Hash.Element (Natural (Index)).Key;
            begin
               if Key = 0 or else Key = X then
                  Free := True;
                  exit;
               end if;
            end;
            Index := (if Index = Hash_Size - 1 then 0 else Index + 1);
         end loop;
         if not Free then
            Index := Home;
         end if;
         Hash.Replace_Element (Natural (Index), (Key => X, Sum => Sum));
      end Insert;

      --  moebius.c: _rmertens. One quotient division per k merges the
      --  sums over M (n / k) and over M (k) * (n / k - n / (k + 1)).
      function R_Mertens (X : U64) return Int.I128 is
         S, Ns, Nk, Nk1 : U64;
         Sum : Int.I128;
      begin
         if X <= Max_Mu then
            return Int.I128 (Table.Element (Natural (X)));
         end if;
         if Get (X, Sum) then
            return Sum;
         end if;
         S := Int.Sqrtint (X);
         Ns := X / (S + 1);
         Nk1 := X / 2;
         Sum := 1 - Int.I128 (Nk1) - Int.I128 (X mod 2);
         for K in U64 range 2 .. Ns loop
            Nk := Nk1;
            Nk1 := X / (K + 1);
            Sum := Sum - Lookup (Nk) - Lookup (K) * Int.I128 (Nk - Nk1);
         end loop;
         if S > Ns then
            Sum := Sum - Lookup (S) * Int.I128 (X / S - X / (S + 1));
         end if;
         Insert (X, Sum);
         return Sum;
      end R_Mertens;

      --  moebius.c: mertens_array over a segmented Moebius sieve. Each
      --  segment keeps the sign and the product of the sieved primes;
      --  a product below the value leaves one prime above the root.
      procedure Fill_Table;
      procedure Fill_Table is
         Segment : constant := 32_768;
         type Sign_Segment is array (0 .. Segment - 1)
           of Interfaces.Integer_8;
         type Product_Segment is array (0 .. Segment - 1) of U64;
         Mu : Sign_Segment;
         Product : Product_Segment;
         Primes : constant Sieve.Prime_Vectors.Vector :=
           Sieve.Primes (Int.Sqrtint (Max_Mu));
         Low : U64 := 0;
         High, P, Square, J : U64;
         Running : Integer := 0;
      begin
         --  Reserve the exact length first: Append never reallocates and
         --  no second copy of the table exists at any time.
         Table.Reserve_Capacity (Ada.Containers.Count_Type (Max_Mu) + 1);
         loop
            High := U64'Min (Max_Mu, Low + (Segment - 1));
            for I in 0 .. Natural (High - Low) loop
               Mu (I) := 1;
               Product (I) := 1;
            end loop;
            for I in Primes.First_Index .. Primes.Last_Index loop
               P := Primes.Element (I);
               exit when P > High / P;
               J := (Low + P - 1) / P * P;
               while J <= High loop
                  Mu (Natural (J - Low)) := -Mu (Natural (J - Low));
                  Product (Natural (J - Low)) :=
                    Product (Natural (J - Low)) * P;
                  J := J + P;
               end loop;
               Square := P * P;
               J := (Low + Square - 1) / Square * Square;
               while J <= High loop
                  Mu (Natural (J - Low)) := 0;
                  J := J + Square;
               end loop;
            end loop;
            for I in 0 .. Natural (High - Low) loop
               if Low + U64 (I) = 0 then
                  Mu (I) := 0;
               elsif Mu (I) /= 0 and then Product (I) /= Low + U64 (I) then
                  Mu (I) := -Mu (I);
               end if;
               Running := Running + Integer (Mu (I));
               Table.Append (Interfaces.Integer_16 (Running));
            end loop;
            exit when High = Max_Mu;
            Low := High + 1;
         end loop;
      end Fill_Table;
   begin
      --  At large sizes, start clamping memory use (moebius.c).
      if Max_Mu > 100_000_000 then
         declare
            use Ada.Numerics.Long_Elementary_Functions;
            Reduction : constant Long_Float :=
              1.0 + 7.0 * (1.0 - Exp (-Long_Float (Max_Mu) / 8.0E9));
         begin
            Max_Mu := U64 (Long_Float'Truncation
                             (Long_Float (Max_Mu) / Reduction));
         end;
         Hash_Size := Hash_Size * 16;
      end if;
      Max_Mu := U64'Min (Max_Mu, Mertens_Short_Limit);
      --  _rmertens uses direct M (k) and M (s) lookups through sqrt (n).
      Max_Mu := U64'Max (Max_Mu, Sqrt_N);
      Max_Mu := U64'Min (Max_Mu, Mertens_Table_Limit);
      declare
         Next : constant Int.Optional_U64 := Sieve.Next_Prime (Hash_Size);
      begin
         if Next.Defined then
            Hash_Size := Next.Value;
         end if;
      end;
      Fill_Table;
      Hash.Reserve_Capacity (Ada.Containers.Count_Type (Hash_Size));
      Hash.Append
        ((Key => 0, Sum => 0), Ada.Containers.Count_Type (Hash_Size));
      return R_Mertens (N);
   end Mertens;

   function Mertens (Lo, Hi : U64) return Int.I128
     with SPARK_Mode => Off
   is
      Sum : Int.I128 := 0;
      I : U64 := U64'Max (1, Lo);
   begin
      if Lo > Hi then
         return 0;
      elsif Lo = 0 or else Lo = 1 then
         return Mertens (Hi);
      elsif Hi - Lo <= 100 then
         while I <= Hi loop
            Sum := Sum + Int.I128 (Moebius (Int.I128 (I)));
            exit when I = Hi;
            I := I + 1;
         end loop;
         return Sum;
      end if;
      return Mertens (Hi) - Mertens (Lo - 1);
   end Mertens;

   --  Sigma_1 (N) / N <= H_N < 65 for native N (dyadic groups).
   --  This bound also keeps conversion to the signed I128 type exact.
   Wide_Limit : constant U128 := U128 (U64'Last) * 128;

   --  A native integer has at most N divisors, each at most N, so sigma_1
   --  fits U128. Cap higher-power sums before any modular wrap.
   function Sigma (N, K : U64; Limit : U128) return U128
     with Pre => Limit in 1 .. U128'Last - 1,
          Post => Sigma'Result <= Limit + 1;
   function Sigma (N, K : U64; Limit : U128) return U128 is
      Factors : constant Factor.Factor_List := Factor.Factor (N);
      Product : U128 := 1;
      I : Positive := 1;
   begin
      if N <= 1 then
         return U128 (N);
      end if;
      while I <= Factors.Count loop
         declare
            P : constant U128 := U128 (Factors.Value (I));
            Power : U128 := 1;
            Term : U128 := 1;
            Sum : U128 := 1;
            Exponent : Natural := 0;
         begin
            while I <= Factors.Count
              and then U128 (Factors.Value (I)) = P
            loop
               Exponent := Exponent + 1;
               I := I + 1;
            end loop;
            --  P >= 2, hence P**K exceeds a native result for K >= 64.
            --  For K = 1 the wider limit retains sigma before subtraction.
            if K >= 64 then
               return Limit + 1;
            end if;
            for J in 1 .. Natural (K) loop
               if Power > Limit / P then
                  return Limit + 1;
               end if;
               Power := Power * P;
            end loop;
            for J in 1 .. Exponent loop
               if Term > Limit / Power then
                  return Limit + 1;
               end if;
               Term := Term * Power;
               if Sum > Limit - Term then
                  return Limit + 1;
               end if;
               Sum := Sum + Term;
            end loop;
            if Product > Limit / Sum then
               return Limit + 1;
            end if;
            Product := Product * Sum;
         end;
      end loop;
      return Product;
   end Sigma;

   function Native (Value : U128) return Optional_U64;
   function Native (Value : U128) return Optional_U64 is
   begin
      if Value > U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (Value));
   end Native;

   function Divisor_Sum (N : U64; K : U64 := 1) return Optional_U64 is
   begin
      return Native (Sigma (N, K, U128 (U64'Last)));
   end Divisor_Sum;

   function Generic_Divisor_Sum (N : U64) return Optional_U64 is
      Divisors : constant Factor.U64_Vectors.Vector := Factor.Divisors (N);
      Total : U128 := 0;
   begin
      for I in 1 .. Natural (Divisors.Length) loop
         Total := Total + U128 (F (Divisors.Element (I)));
      end loop;
      return Native (Total);
   end Generic_Divisor_Sum;

   function Aliquot_Sum (N : U64) return Optional_U64 is
   begin
      if N <= 1 then
         return (True, 0);
      end if;
      return Native (Sigma (N, 1, Wide_Limit) - U128 (N));
   end Aliquot_Sum;

   function Abundance (N : U64) return I128 is
   begin
      if N = 0 then
         return 0;
      end if;
      return I128 (Sigma (N, 1, Wide_Limit)) - 2 * I128 (N);
   end Abundance;

   function Sopf (N : U64) return U64 is
      Factors : constant Factor.Factor_List := Factor.Factor (N);
      Sum : U64 := 0;
      Previous : U64 := 0;
   begin
      for I in 1 .. Factors.Count loop
         if Factors.Value (I) /= Previous then
            Sum := Sum + Factors.Value (I);
            Previous := Factors.Value (I);
         end if;
      end loop;
      return Sum;
   end Sopf;

   function Sopfr (N : U64) return U64 is
      Factors : constant Factor.Factor_List := Factor.Factor (N);
      Sum : U64 := 0;
   begin
      for I in 1 .. Factors.Count loop
         Sum := Sum + Factors.Value (I);
      end loop;
      return Sum;
   end Sopfr;
   --  inverse_sigma0.c: INVERSE_SIGMA0_TAU_MAX_WIDTH,
   --  INVERSE_SIGMA0_TAU_MAX_CHUNKED_WIDTH, INVERSE_SIGMA0_TAU_CHUNK_MIN_LO
   --  and MAX_SIG_LEN (MPU_MAX_FACTORS).
   Tau_Max_Width : constant U64 := 10_000_000;
   Tau_Max_Chunked_Width : constant U64 := 100_000_000;
   Tau_Chunk_Min_Lo : constant U64 := 100_000_000_000;
   Max_Sig_Len : constant := 64;

   --  Sieve primes in blocks of this width, so the prime list of a full
   --  factor sieve near 2**64 stays small.
   Tau_Prime_Block : constant U64 := 1_048_576;

   package Tau_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Interfaces.Unsigned_16,
      "=" => Interfaces."=");

   package U64_Sorting is new U64_Vectors.Generic_Sorting;

   --  Exponent lists and prime lists of one prime signature.
   type Sig_Array is array (0 .. Max_Sig_Len - 1) of U64;

   --  inverse_sigma0.c: full_factor_sieve.
   function Full_Factor_Sieve (Sqrt_N, Width : U64) return Boolean is
     (if Sqrt_N < 1_000_000 then Width > 200_000
      elsif Sqrt_N < 10_000_000 then Width > 300_000
      elsif Sqrt_N < 32_000_000 then Width > 350_000
      elsif Sqrt_N < 100_000_000 then Width > 500_000
      elsif Sqrt_N < 320_000_000 then Width > 750_000
      elsif Sqrt_N < 1_000_000_000 then Width > 1_000_000
      elsif Sqrt_N < 3_200_000_000 then Width > 1_500_000
      else Width > 2_000_000);

   --  inverse_sigma0.c: mul_pow_limit. M * P**E, or zero above Limit.
   function Mul_Pow_Limit (M, P, E, Limit : U64) return U64;
   function Mul_Pow_Limit (M, P, E, Limit : U64) return U64 is
      Result : U64 := M;
   begin
      for I in 1 .. E loop
         if P = 0 or else Result > Limit / P then
            return 0;
         end if;
         Result := Result * P;
      end loop;
      return Result;
   end Mul_Pow_Limit;

   --  util.c: next_prime, with zero past the native range.
   function Next_Prime (P : U64) return U64 with SPARK_Mode => Off;
   function Next_Prime (P : U64) return U64 with SPARK_Mode => Off is
      Next : constant Int.Optional_U64 := Sieve.Next_Prime (P);
   begin
      return (if Next.Defined then Next.Value else 0);
   end Next_Prime;

   --  inverse_sigma0.c: tau_update.
   function Tau_Update (Tau, K, Mult : U64) return U64;
   function Tau_Update (Tau, K, Mult : U64) return U64 is
   begin
      if Tau = 0 or else Mult = 0 or else Tau > K / Mult then
         return 0;
      end if;
      return (if K mod (Tau * Mult) /= 0 then 0 else Tau * Mult);
   end Tau_Update;

   --  inverse_sigma0.c: tau_update_residual. After the sieve each
   --  residual is 1, a prime, a prime square or a semiprime.
   function Tau_Update_Residual
     (Tau, K, Residual : U64; Full_Sieve : Boolean) return U64;
   function Tau_Update_Residual
     (Tau, K, Residual : U64; Full_Sieve : Boolean) return U64
   is
      use type Primality.Prime_Result;
      Need : U64;
   begin
      if Tau = 0 or else Residual <= 1 then
         return Tau;
      elsif K mod Tau /= 0 then
         return 0;
      end if;
      Need := K / Tau;
      if Full_Sieve then
         return (if Need = 2 then K else 0);
      elsif Need = 2 then
         return (if Primality.Is_Prime (Residual) = 2 then K else 0);
      elsif Need = 3 then
         return (if Int.Is_Square (Residual) then K else 0);
      elsif Need = 4 then
         return (if not Int.Is_Square (Residual)
                   and then Primality.Is_Prime (Residual) /= 2
                 then K else 0);
      end if;
      return 0;
   end Tau_Update_Residual;

   --  inverse_sigma0.c: tau_sieve. Divisor counts over Lo .. Hi from a
   --  sieve through the square root (full) or the cube root of Hi.
   procedure Tau_Sieve
     (Lo, Hi, K : U64; Count_Only : Boolean; Count : in out U64;
      List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off,
          Pre => Lo >= 1 and then Lo <= Hi
                 and then Hi - Lo < Tau_Max_Width;

   procedure Tau_Sieve
     (Lo, Hi, K : U64; Count_Only : Boolean; Count : in out U64;
      List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off
   is
      Width : constant U64 := Hi - Lo + 1;
      Sqrt_Hi : constant U64 := Int.Sqrtint (Hi);
      Full_Sieve : constant Boolean := Full_Factor_Sieve (Sqrt_Hi, Hi - Lo);
      Limit : constant U64 :=
        (if Full_Sieve then Sqrt_Hi else Int.Rootint (Hi, 3));
      Residual : U64_Vectors.Vector;
      Tau : Tau_Vectors.Vector;
      Block_Low : U64 := 2;
      Value : U64;
   begin
      --  Exact reservations: the tables of one chunk exist once.
      Residual.Reserve_Capacity (Ada.Containers.Count_Type (Width));
      Tau.Reserve_Capacity (Ada.Containers.Count_Type (Width));
      Tau.Append (1, Ada.Containers.Count_Type (Width));
      for I in 0 .. Natural (Width - 1) loop
         Residual.Append (Lo + U64 (I));
      end loop;
      while Block_Low <= Limit loop
         declare
            Primes : constant Sieve.Prime_Vectors.Vector :=
              Sieve.Primes
                (Block_Low,
                 U64'Min (Limit, Block_Low + (Tau_Prime_Block - 1)));
            P, First, Index, E, T : U64;
         begin
            for I in Primes.First_Index .. Primes.Last_Index loop
               P := Primes.Element (I);
               --  inverse_sigma0.c: first_multiple_in_range.
               First := Lo / P * P;
               if First < Lo and then First <= U64'Last - P then
                  First := First + P;
               end if;
               if First >= Lo and then First <= Hi then
                  Index := First - Lo;
                  loop
                     T := U64 (Tau.Element (Natural (Index)));
                     if T /= 0 then
                        Value := Residual.Element (Natural (Index));
                        E := 0;
                        while Value mod P = 0 loop
                           E := E + 1;
                           Value := Value / P;
                        end loop;
                        if E > 0 then
                           Residual.Replace_Element (Natural (Index), Value);
                           Tau.Replace_Element
                             (Natural (Index),
                              Interfaces.Unsigned_16
                                (Tau_Update (T, K, E + 1)));
                        end if;
                     end if;
                     exit when Width - 1 - Index < P;
                     Index := Index + P;
                  end loop;
               end if;
            end loop;
         end;
         exit when Limit - Block_Low < Tau_Prime_Block;
         Block_Low := Block_Low + Tau_Prime_Block;
      end loop;
      for I in 0 .. Natural (Width - 1) loop
         Value := Tau_Update_Residual
           (U64 (Tau.Element (I)), K, Residual.Element (I), Full_Sieve);
         if Value = K then
            if Count_Only then
               Count := Count + 1;
            else
               List.Append (Lo + U64 (I));
            end if;
         end if;
      end loop;
   end Tau_Sieve;

   --  inverse_sigma0.c: tau_sieve_chunked. The per-chunk tables are freed
   --  by finalization when each chunk returns.
   procedure Tau_Sieve_Chunked
     (Lo, Hi, K : U64; Count_Only : Boolean; Count : in out U64;
      List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off, Pre => Lo >= 1 and then Lo <= Hi;

   procedure Tau_Sieve_Chunked
     (Lo, Hi, K : U64; Count_Only : Boolean; Count : in out U64;
      List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off
   is
      Seg_Low : U64 := Lo;
      Seg_High : U64;
   begin
      loop
         Seg_High := (if Hi - Seg_Low + 1 > Tau_Max_Width
                      then Seg_Low + Tau_Max_Width - 1 else Hi);
         Tau_Sieve (Seg_Low, Seg_High, K, Count_Only, Count, List);
         exit when Seg_High = Hi;
         Seg_Low := Seg_High + 1;
      end loop;
   end Tau_Sieve_Chunked;

   --  inverse_sigma0.c: use_tau_sieve.
   function Use_Tau_Sieve (Lo, Hi, K : U64) return Boolean is
     (K <= 65_535
      and then (Hi - Lo < Tau_Max_Width
                or else (Lo >= Tau_Chunk_Min_Lo
                         and then Hi - Lo < Tau_Max_Chunked_Width)));

   --  The divisors of K that are at least two, ascending.
   function Factors_Of (K : U64) return U64_Vectors.Vector
     with SPARK_Mode => Off;
   function Factors_Of (K : U64) return U64_Vectors.Vector
     with SPARK_Mode => Off
   is
      All_Divisors : constant Factor.U64_Vectors.Vector := Factor.Divisors (K);
      Result : U64_Vectors.Vector;
   begin
      for I in 1 .. Natural (All_Divisors.Length) loop
         if All_Divisors.Element (I) >= 2 then
            Result.Append (All_Divisors.Element (I));
         end if;
      end loop;
      U64_Sorting.Sort (Result);
      return Result;
   end Factors_Of;

   --  inverse_sigma0.c: count_sig. Count X <= N of the form
   --  M * P0**S0 * P1**S1 * ... with distinct primes Pi >= Lo, where
   --  J = prime_count (Lo - 1).
   function Count_Sig
     (N, M, Lo : U64; Sig : Sig_Array; Nsig : Natural; J : U64) return U64
     with SPARK_Mode => Off, Pre => Nsig <= Max_Sig_Len;

   function Count_Sig
     (N, M, Lo : U64; Sig : Sig_Array; Nsig : Natural; J : U64) return U64
     with SPARK_Mode => Off
   is
      Rem_Sum : U64 := 0;
      Hi, E, P, R, T, U, Primes_Up_To, Local_J : U64;
      Result : U64 := 0;
      New_Sig : Sig_Array := [others => 0];
      Next_Len : Natural;
   begin
      if Nsig = 0 or else M = 0 then
         return 0;
      end if;
      for I in 0 .. Nsig - 1 loop
         Rem_Sum := Rem_Sum + Sig (I);
      end loop;
      if Rem_Sum = 0 or else N < M then
         return 0;
      end if;
      Hi := Int.Rootint (N / M, Rem_Sum);
      if Lo > Hi then
         return 0;
      end if;
      for I in 0 .. Nsig - 1 loop
         if I = 0 or else Sig (I) /= Sig (I - 1) then
            E := Sig (I);
            Next_Len := 0;
            for Ni in 0 .. Nsig - 1 loop
               if Ni /= I then
                  New_Sig (Next_Len) := Sig (Ni);
                  Next_Len := Next_Len + 1;
               end if;
            end loop;
            if Nsig = 1 then
               Primes_Up_To := Count.Prime_Count (Hi);
               if Primes_Up_To > J then
                  Result := Result + (Primes_Up_To - J);
               end if;
            elsif Nsig = 2 then
               Local_J := J;
               P := Lo;
               while P /= 0 and then P <= Hi loop
                  T := Mul_Pow_Limit (M, P, E, N);
                  exit when T = 0;
                  U := (if New_Sig (0) = 1 then N / T
                        else Int.Rootint (N / T, New_Sig (0)));
                  exit when U <= P;
                  Primes_Up_To := Count.Prime_Count (U);
                  Local_J := Local_J + 1;
                  if Primes_Up_To > Local_J then
                     Result := Result + (Primes_Up_To - Local_J);
                  end if;
                  P := Next_Prime (P);
               end loop;
            else
               Local_J := J;
               P := Lo;
               while P /= 0 and then P <= Hi loop
                  T := Mul_Pow_Limit (M, P, E, N);
                  exit when T = 0;
                  R := Next_Prime (P);
                  Local_J := Local_J + 1;
                  if R /= 0 then
                     Result := Result +
                       Count_Sig (N, T, R, New_Sig, Next_Len, Local_J);
                  end if;
                  P := R;
               end loop;
            end if;
         end if;
      end loop;
      return Result;
   end Count_Sig;

   --  inverse_sigma0.c: enumerate_signatures, partition_recurse and
   --  count_callback. Count 1 <= X <= N with K divisors; K >= 2.
   function Count_Up_To (N, K : U64) return U64
     with SPARK_Mode => Off, Pre => N >= 1;

   function Count_Up_To (N, K : U64) return U64
     with SPARK_Mode => Off
   is
      Divisors : constant U64_Vectors.Vector := Factors_Of (K);
      Max_Sum_E : constant U64 := Int.Logint (N, 2);
      Path : Sig_Array := [others => 0];
      Path_Len : Natural := 0;
      Result : U64 := 0;

      procedure Recurse (Target : U64; Min_Index : Natural; Sum_E : U64);
      procedure Recurse (Target : U64; Min_Index : Natural; Sum_E : U64) is
         D : U64;
         Sig : Sig_Array := [others => 0];
      begin
         if Target = 1 then
            --  Reverse the path to get descending exponents.
            for I in 0 .. Path_Len - 1 loop
               Sig (I) := Path (Path_Len - 1 - I);
            end loop;
            if Sum_E /= 0 and then Sum_E <= Max_Sum_E then
               Result := Result + Count_Sig (N, 1, 2, Sig, Path_Len, 0);
            end if;
            return;
         end if;
         if Path_Len >= Max_Sig_Len then
            return;
         end if;
         for I in Min_Index .. Divisors.Last_Index loop
            D := Divisors.Element (I);
            exit when D > Target or else Sum_E + (D - 1) > Max_Sum_E;
            if Target mod D = 0 then
               Path (Path_Len) := D - 1;
               Path_Len := Path_Len + 1;
               Recurse (Target / D, I, Sum_E + (D - 1));
               Path_Len := Path_Len - 1;
            end if;
         end loop;
      end Recurse;
   begin
      Recurse (K, 0, 0);
      return Result;
   end Count_Up_To;

   --  inverse_sigma0.c: by_signature, partitions, process_signature,
   --  min_signature_le_hi, prime_upper_bound, recurse and record. Values
   --  with K divisors in Lo .. Hi, unsorted and possibly repeated.
   procedure By_Signature
     (K, Lo, Hi : U64; List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off, Pre => Lo >= 1 and then Lo <= Hi;

   procedure By_Signature
     (K, Lo, Hi : U64; List : in out U64_Vectors.Vector)
     with SPARK_Mode => Off
   is
      Divisors : constant U64_Vectors.Vector := Factors_Of (K);
      Max_Exp : constant U64 := Int.Logint (Hi, 2);
      Exps, Used, Parts : Sig_Array := [others => 0];
      Nexps : Natural := 0;

      function In_Used (P : U64; Len : Natural) return Boolean is
        (for some I in 0 .. Len - 1 => Used (I) = P);

      function Prime_Upper_Bound (Idx : Natural; Max_Pow : U64) return U64;
      function Prime_Upper_Bound (Idx : Natural; Max_Pow : U64) return U64
      is
         Same : Natural := 1;
         Lower_Sum : U64 := 0;
         Base : U64;
      begin
         while Idx + Same < Nexps and then Exps (Idx + Same) = Exps (Idx) loop
            Same := Same + 1;
         end loop;
         for I in Idx + Same .. Nexps - 1 loop
            Lower_Sum := Lower_Sum + Exps (I);
         end loop;
         if Lower_Sum >= 64 then
            return 0;
         end if;
         Base := Max_Pow / 2 ** Natural (Lower_Sum);
         if Base = 0 then
            return 0;
         end if;
         return Int.Rootint (Base, Exps (Idx) * U64 (Same));
      end Prime_Upper_Bound;

      procedure Recurse (Idx : Natural; N : U64);
      procedure Recurse (Idx : Natural; N : U64) is
         E : constant U64 := Exps (Idx);
         Max_Pow : constant U64 := Hi / N;
         Min_Pow, Low_P, High_P, V : U64;
      begin
         if Idx = Nexps - 1 then
            if N >= Lo then
               Min_Pow := 1;
            else
               Min_Pow := Lo / N + (if Lo mod N /= 0 then 1 else 0);
            end if;
            Low_P := (if E = 1 then Min_Pow else Int.Crootint (Min_Pow, E));
            High_P := (if E = 1 then Max_Pow else Int.Rootint (Max_Pow, E));
         else
            Low_P := 2;
            High_P := U64'Min (Int.Rootint (Max_Pow, E),
                               Prime_Upper_Bound (Idx, Max_Pow));
         end if;
         Low_P := U64'Max (Low_P, 2);
         if Idx > 0 and then E = Exps (Idx - 1)
           and then Low_P <= Used (Idx - 1)
         then
            Low_P := Used (Idx - 1) + 1;
         end if;
         if Low_P > High_P then
            return;
         end if;
         declare
            Primes : constant Sieve.Prime_Vectors.Vector :=
              Sieve.Primes (Low_P, High_P);
            P : U64;
         begin
            for I in Primes.First_Index .. Primes.Last_Index loop
               P := Primes.Element (I);
               if not In_Used (P, Idx) then
                  V := Mul_Pow_Limit (N, P, E, Hi);
                  if V /= 0 then
                     if Idx = Nexps - 1 then
                        if V >= Lo then
                           List.Append (V);
                        end if;
                     else
                        Used (Idx) := P;
                        Recurse (Idx + 1, V);
                     end if;
                  end if;
               end if;
            end loop;
         end;
      end Recurse;

      procedure Process_Signature (Len : Natural);
      procedure Process_Signature (Len : Natural) is
         N : U64 := 1;
         P : U64 := 1;
      begin
         for I in 0 .. Len - 1 loop
            Exps (I) := Parts (Len - 1 - I) - 1;
            if Exps (I) = 0 or else Exps (I) > Max_Exp then
               return;
            end if;
         end loop;
         --  min_signature_le_hi: the smallest value of the signature.
         for I in 0 .. Len - 1 loop
            P := Next_Prime (P);
            N := (if P = 0 then 0 else Mul_Pow_Limit (N, P, Exps (I), Hi));
            if N = 0 then
               return;
            end if;
         end loop;
         Nexps := Len;
         Recurse (0, 1);
      end Process_Signature;

      procedure Partitions (Rest, Min_D : U64; Len : Natural);
      procedure Partitions (Rest, Min_D : U64; Len : Natural) is
         D : U64;
      begin
         if Len >= Max_Sig_Len then
            return;
         end if;
         for I in Divisors.First_Index .. Divisors.Last_Index loop
            D := Divisors.Element (I);
            if D >= Min_D then
               exit when D > Rest / D;
               if Rest mod D = 0 then
                  Parts (Len) := D;
                  Partitions (Rest / D, D, Len + 1);
               end if;
            end if;
         end loop;
         if Rest >= 2 and then Rest >= Min_D then
            Parts (Len) := Rest;
            Process_Signature (Len + 1);
         end if;
      end Partitions;
   begin
      Partitions (K, 2, 0);
   end By_Signature;

   function Inverse_Sigma0 (K, Low, High : U64) return U64_Vectors.Vector
     with SPARK_Mode => Off is
      Result, Sorted : U64_Vectors.Vector;
      Lo : constant U64 := U64'Max (Low, 1);
      Unused : U64 := 0;
   begin
      if K = 0 or else High = 0 or else K > High or else Low > High then
         return Result;
      elsif K = 1 then
         if Lo <= 1 then
            Result.Append (1);
         end if;
         return Result;
      elsif K = 2 then
         declare
            Primes : constant Sieve.Prime_Vectors.Vector :=
              Sieve.Primes (U64'Max (Lo, 2), High);
         begin
            for I in Primes.First_Index .. Primes.Last_Index loop
               Result.Append (Primes.Element (I));
            end loop;
         end;
         return Result;
      elsif Use_Tau_Sieve (Lo, High, K) then
         Tau_Sieve_Chunked (Lo, High, K, False, Unused, Result);
         return Result;
      end if;
      By_Signature (K, Lo, High, Result);
      --  sort_dedup_uv_array: ascending, each value once.
      U64_Sorting.Sort (Result);
      for I in Result.First_Index .. Result.Last_Index loop
         if Sorted.Is_Empty or else Sorted.Last_Element /= Result.Element (I)
         then
            Sorted.Append (Result.Element (I));
         end if;
      end loop;
      return Sorted;
   end Inverse_Sigma0;

   function Inverse_Sigma0 (K, High : U64) return U64_Vectors.Vector is
     (Inverse_Sigma0 (K, 1, High)) with SPARK_Mode => Off;

   function Inverse_Sigma0_Count (K, Low, High : U64) return U64
     with SPARK_Mode => Off is
      Lo : constant U64 := U64'Max (Low, 1);
      Result : U64 := 0;
      Unused : U64_Vectors.Vector;
   begin
      if K = 0 or else High = 0 or else K > High or else Low > High then
         return 0;
      elsif K = 1 then
         return (if Lo <= 1 then 1 else 0);
      elsif K = 2 then
         return Count.Prime_Count (Lo, High);
      elsif Use_Tau_Sieve (Lo, High, K) then
         Tau_Sieve_Chunked (Lo, High, K, True, Result, Unused);
         return Result;
      end if;
      --  count (lo, hi) = count_upto (hi) - count_upto (lo - 1).
      Result := Count_Up_To (High, K);
      if Lo > 1 then
         Result := Result - U64'Min (Result, Count_Up_To (Lo - 1, K));
      end if;
      return Result;
   end Inverse_Sigma0_Count;

   function Inverse_Sigma0_Count (K, High : U64) return U64 is
     (Inverse_Sigma0_Count (K, 1, High)) with SPARK_Mode => Off;
end Math_Prime_Util.Arith;
