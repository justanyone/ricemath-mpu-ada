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
end Math_Prime_Util.Big.Family_Bounds;
