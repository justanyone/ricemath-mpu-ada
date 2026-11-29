--  Unbounded counts and nth values of the K-almost primes as estimates and
--  bounds, after PP.pm (almost_prime_count_approx, almost_prime_count_lower,
--  almost_prime_count_upper, nth_almost_prime_approx, nth_almost_prime_lower,
--  nth_almost_prime_upper) with almost_primes.c in the native package.
--  The dispatch follows MPU with its C code: K below 64 with an argument
--  that fits U64 goes to Math_Prime_Util.Families (the C forms), and an nth
--  index above the native count of K-almost primes, or a larger argument,
--  takes the PP.pm formulas. Those formulas compute in Perl doubles: this
--  package uses Long_Float (IEEE binary64) with the same operations in the
--  same order, converts an integer to a double with correct rounding, and
--  turns a double into an integer as Perl's toint does, through its
--  15-digit decimal text ("%.15g"), truncated. PP.pm asks prime_count_* and
--  nth_prime_* for K of one (Big.Counts), and semiprime_count_approx or
--  nth_semiprime_approx for K of two.
--  Result conventions of the foundation: counts are BI.Big_Integer; the
--  nth values are Optional_Big, undefined where MPU returns undef (index
--  zero; K of zero with an index above one in the native range; the
--  estimate for K of zero above it). Where PP.pm dies (the search step of
--  nth_almost_prime_lower or _upper passes 2**64 as a double to vecsum, or
--  a double leaves the finite range), Constraint_Error is raised; a failed
--  contract raises Assertion_Error (Constraint_Error with checks off).
--  The argument order is K, N, as in PP.pm and the fixture rows.
package Math_Prime_Util.Big.Family_Bounds with SPARK_Mode => Off is
   --  Largest K that the nth functions accept: the value is about K bits
   --  wide and PP.pm shifts it by the reduction of K.
   K_Limit : constant := 100_000;
   --  PP.pm: almost_prime_count_approx. Estimate of the count of integers
   --  up to N with exactly K prime factors, counted with multiplicity.
   --  K of zero gives one for N of one or more; K of one is
   --  prime_count_approx, K of two semiprime_count_approx; zero below
   --  2**K. For K of three a clamped formula, else a weighted mean of the
   --  bounds below.
   function Almost_Prime_Count_Approx (K, N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0,
          Post => Almost_Prime_Count_Approx'Result >= 0;
   --  PP.pm: almost_prime_count_lower. Lower bound of the same count after
   --  the reduction of K and N by the powers of two; zero below 2**K.
   function Almost_Prime_Count_Lower (K, N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0,
          Post => Almost_Prime_Count_Lower'Result >= 0;
   --  PP.pm: almost_prime_count_upper. Upper bound of the same count after
   --  the reduction of K and N by the powers of two; zero below 2**K.
   function Almost_Prime_Count_Upper (K, N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0,
          Post => Almost_Prime_Count_Upper'Result >= 0;
   --  PP.pm: nth_almost_prime_approx. Estimate of the N-th K-almost prime
   --  (one based): 2**K at index one, undefined for N of zero and for K of
   --  zero above index one; else the least integer between the nth bounds
   --  whose count estimate reaches N. Constraint_Error where a bound dies.
   function Nth_Almost_Prime_Approx (K, N : BI.Big_Integer)
      return Optional_Big
     with Pre => K >= 0 and then K <= K_Limit and then N >= 0,
          Post => (if N = 0 then not Nth_Almost_Prime_Approx'Result.Defined);
   --  PP.pm: nth_almost_prime_lower. The least integer whose count upper
   --  bound reaches N; undefined for N of zero. Constraint_Error where the
   --  search step of PP.pm passes 2**64.
   function Nth_Almost_Prime_Lower (K, N : BI.Big_Integer)
      return Optional_Big
     with Pre => K >= 0 and then K <= K_Limit and then N >= 0,
          Post => (if N = 0 then not Nth_Almost_Prime_Lower'Result.Defined);
   --  PP.pm: nth_almost_prime_upper. The least integer whose count lower
   --  bound reaches N; undefined for N of zero. Constraint_Error where the
   --  search step of PP.pm passes 2**64.
   function Nth_Almost_Prime_Upper (K, N : BI.Big_Integer)
      return Optional_Big
     with Pre => K >= 0 and then K <= K_Limit and then N >= 0,
          Post => (if N = 0 then not Nth_Almost_Prime_Upper'Result.Defined);
   --  The perfect powers and the prime powers, after PP.pm with
   --  perfect_powers.c and prime_powers.c in Math_Prime_Util.Powers.
   --  Counts of an argument that fits U64 and nth values of an index up to
   --  the native maximum index (Max_Perfect_Power_Index, Max_Prime_Index)
   --  go to the native package, as MPU dispatches them to its C code.
   --  Above it nth_perfect_power_* takes the PP.pm Math::BigFloat formulas:
   --  each fractional power is rounded to the 40 significant digits of
   --  Math::BigFloat, the Perl doubles of the constants and exponents are
   --  taken through their 15-digit text, the terms are added, and the sum
   --  is truncated.
   --  PP.pm returns the Math::BigInt NaN for nth_prime_power_* where
   --  nth_prime_lower of the index is a Math::BigInt (0.98 times it is
   --  NaN): Not_A_Number is raised there.
   Not_A_Number : exception;
   --  PP.pm: perfect_power_count_approx. Equal to the exact count of the
   --  perfect powers up to N, one included (_perfect_power_count).
   function Perfect_Power_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Perfect_Power_Count_Approx'Result >= 0;
   --  PP.pm: perfect_power_count_lower. Equal to the exact count.
   function Perfect_Power_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Perfect_Power_Count_Lower'Result >= 0;
   --  PP.pm: perfect_power_count_upper. Equal to the exact count.
   function Perfect_Power_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Perfect_Power_Count_Upper'Result >= 0;
   --  PP.pm: nth_perfect_power_approx. Estimate of the N-th perfect power
   --  (one based, 1 at index one); undefined for N of zero.
   function Nth_Perfect_Power_Approx (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Perfect_Power_Approx'Result.Defined = (N /= 0);
   --  PP.pm: nth_perfect_power_lower. Lower bound of the N-th perfect
   --  power; undefined for N of zero.
   function Nth_Perfect_Power_Lower (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Perfect_Power_Lower'Result.Defined = (N /= 0);
   --  PP.pm: nth_perfect_power_upper. Upper bound of the N-th perfect
   --  power; undefined for N of zero.
   function Nth_Perfect_Power_Upper (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Perfect_Power_Upper'Result.Defined = (N /= 0);
   --  PP.pm: prime_power_count_approx. Sum over K from one to log2 N of
   --  prime_count_approx of the K-th integer root of N.
   function Prime_Power_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Prime_Power_Count_Approx'Result >= 0;
   --  PP.pm: prime_power_count_lower. The same sum of prime_count_lower.
   function Prime_Power_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Prime_Power_Count_Lower'Result >= 0;
   --  PP.pm: prime_power_count_upper. The same sum of prime_count_upper.
   function Prime_Power_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Prime_Power_Count_Upper'Result >= 0;
   --  PP.pm: nth_prime_power_approx. Estimate of the N-th prime power (one
   --  based, 2 at index one): a binary search of prime_power_count_approx
   --  between the simple bounds. Undefined for N of zero; Not_A_Number
   --  where PP.pm returns NaN.
   function Nth_Prime_Power_Approx (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Power_Approx'Result.Defined = (N /= 0);
   --  PP.pm: nth_prime_power_lower. The binary search of
   --  prime_power_count_upper; undefined for N of zero; Not_A_Number where
   --  PP.pm returns NaN.
   function Nth_Prime_Power_Lower (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Power_Lower'Result.Defined = (N /= 0);
   --  PP.pm: nth_prime_power_upper. One more than the binary search of
   --  prime_power_count_lower; undefined for N of zero; Not_A_Number where
   --  PP.pm returns NaN.
   function Nth_Prime_Power_Upper (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Power_Upper'Result.Defined = (N /= 0);
   --  The inverse of li, the lucky numbers, the Ramanujan primes, the
   --  semiprimes and the twin primes, after PP.pm with lucky_numbers.c,
   --  ramanujan_primes.c, semi_primes.c, twin_primes.c and real.c in the
   --  native packages. An argument that fits U64 (an nth index up to the
   --  native maximum index of constants.h: MPU_MAX_LUCKY_IDX,
   --  MPU_MAX_RMJN_PRIME_IDX, MPU_MAX_SEMI_PRIME_IDX,
   --  MPU_MAX_TWIN_PRIME_IDX; for inverse_li up to 10**12) goes to the
   --  native package, as XS.xs dispatches it to the C code; the PP.pm
   --  formulas take the rest. Where PP.pm returns a Perl double of 2**64 or
   --  more, the result is the integer of its 15-digit text; where it hands
   --  such a double to an integer function (the lucky count searches), it
   --  dies and Constraint_Error is raised.
   --  PP.pm: inverse_li. The least integer T with li (T) >= N (0, 2, 3, 5,
   --  6, 8 for N up to five); above 10**12 by Newton steps and a bracket
   --  search on the convergent li series in fixed point (Math::BigFloat
   --  with the digits of N plus 20 in PP.pm).
   function Inverse_Li (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Inverse_Li'Result >= 0;
   --  PP.pm: lucky_count_approx. Above U64 a binary search between the
   --  simple count bounds on nth_lucky_approx. Constraint_Error where a
   --  search value is a double of 2**64 or more.
   function Lucky_Count_Approx (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Lucky_Count_Approx'Result >= 0;
   --  PP.pm: lucky_count_lower. The same search on nth_lucky_upper.
   function Lucky_Count_Lower (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Lucky_Count_Lower'Result >= 0;
   --  PP.pm: lucky_count_upper. One more than the same search on
   --  nth_lucky_lower.
   function Lucky_Count_Upper (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Lucky_Count_Upper'Result >= 0;
   --  PP.pm: nth_lucky_approx. Estimate of the N-th lucky number (one
   --  based): int (N * (ln N + 0.456 * (ln ln N)**2) + 0.5) in doubles;
   --  undefined for N of zero.
   function Nth_Lucky_Approx (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Lucky_Approx'Result.Defined = (N /= 0);
   --  PP.pm: nth_lucky_lower. int (0.996 * the estimate); undefined for N
   --  of zero.
   function Nth_Lucky_Lower (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Lucky_Lower'Result.Defined = (N /= 0);
   --  PP.pm: nth_lucky_upper. 1 + int (1.0033 * the estimate + 0.5);
   --  undefined for N of zero.
   function Nth_Lucky_Upper (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Lucky_Upper'Result.Defined = (N /= 0);
   --  PP.pm: ramanujan_prime_count_approx. Above U64 a binary search
   --  between the count bounds on nth_ramanujan_prime_approx, which stops
   --  early where the bounds are native and within 10**-15 of each other.
   function Ramanujan_Prime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Ramanujan_Prime_Count_Approx'Result >= 0;
   --  PP.pm: ramanujan_prime_count_lower. A binary search between
   --  prime_count_lower (N) / 3 and prime_count_upper (N) / 2 on
   --  nth_ramanujan_prime_upper.
   function Ramanujan_Prime_Count_Lower (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Ramanujan_Prime_Count_Lower'Result >= 0;
   --  PP.pm: ramanujan_prime_count_upper. One more than the same search on
   --  nth_ramanujan_prime_lower.
   function Ramanujan_Prime_Count_Upper (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Ramanujan_Prime_Count_Upper'Result >= 0;
   --  PP.pm: nth_ramanujan_prime_approx. The middle of the nth bounds;
   --  undefined for N of zero.
   function Nth_Ramanujan_Prime_Approx (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Ramanujan_Prime_Approx'Result.Defined = (N /= 0);
   --  PP.pm: nth_ramanujan_prime_lower. Above the native index
   --  nth_prime_lower (2 * N); undefined for N of zero.
   function Nth_Ramanujan_Prime_Lower (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Ramanujan_Prime_Lower'Result.Defined = (N /= 0);
   --  PP.pm: nth_ramanujan_prime_upper. Above the native index
   --  (346 * nth_prime_upper (3 * N)) / 512; undefined for N of zero.
   function Nth_Ramanujan_Prime_Upper (N : BI.Big_Integer)
      return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Ramanujan_Prime_Upper'Result.Defined = (N /= 0);
   --  PP.pm: semiprime_count_approx. Estimate of the count of the
   --  semiprimes up to N: the double formula of PP.pm above U64.
   function Semiprime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Semiprime_Count_Approx'Result >= 0;
   --  PP.pm: nth_semiprime_approx. Estimate of the N-th semiprime:
   --  0.966 * N * ln N / ln ln N in doubles above the native index;
   --  undefined for N of zero.
   function Nth_Semiprime_Approx (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Semiprime_Approx'Result.Defined = (N /= 0);
   --  PP.pm: twin_prime_count_approx. Estimate of the count of the twin
   --  primes up to N: 1.3203... * (Ei (ln N) + 2.885... - N / ln N) in
   --  doubles above U64 (Ei of real.c, as MPU calls it).
   function Twin_Prime_Count_Approx (N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => N >= 0,
          Post => Twin_Prime_Count_Approx'Result >= 0;
   --  PP.pm: nth_twin_prime_approx. Estimate of the N-th twin prime: a
   --  binary search on twin_prime_count_approx between 0.7 and 1.1 times
   --  N * (ln N)**2 (ln N of Math::BigFloat, 40 digits), which stops where
   --  the bounds are within 10**-15 of each other; undefined for N of zero.
   function Nth_Twin_Prime_Approx (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Twin_Prime_Approx'Result.Defined = (N /= 0);
end Math_Prime_Util.Big.Family_Bounds;
