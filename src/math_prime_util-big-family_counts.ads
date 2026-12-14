--  Unbounded family counts, sums and nth values, after PP.pm
--  (almost_prime_count, legendre_phi, mertens, nth_perfect_power,
--  nth_powerfree, omega_prime_count,
--  perfect_power_count, powerfree_count, powerfree_part_sum, powerfree_sum,
--  powerful_count, prime_count, prime_power_count, rough_count,
--  semiprime_count, smooth_count, sumliouville, sumpowerful, sum_primes,
--  sumtotient, twin_prime_count) with the C sources in the native packages.
--  Arguments that fit U64 go to the native packages (Count, Families, Powers,
--  Arith, Arith.Totients, Factor.Classes). A range above U64 is walked one
--  integer at a time through Big.Factor, Big.Predicates and Big.Primality, so
--  it must be narrower than Walk_Limit (a Pre contract). Counts through the
--  power functions (perfect powers, powerfree counts and sums, smooth, rough
--  and Legendre phi with few primes) are exact for any size, within the
--  stated limits. A contract failure raises Assertion_Error, or
--  Constraint_Error with checks off. Optional_Big is undefined where MPU
--  returns undef. Big_Integers only; no external big-number library.
--  Ranges are inclusive and follow PP.pm: a range with Low above High is
--  empty, and a single argument N means the range from the first candidate
--  (one or two) through N. The index K comes first in the range forms of
--  almost_prime_count, omega_prime_count, powerful_count and sumpowerful,
--  as in the fixture rows.
package Math_Prime_Util.Big.Family_Counts with SPARK_Mode => Off is
   --  A range above U64 is walked when it holds fewer integers than this.
   Walk_Limit : constant := 10_000;
   --  Largest root N**(1/K) accepted by the powerfree functions (a table
   --  of that size is sieved).
   Powerfree_Root_Limit : constant := 4_000_000;
   --  Most primes in a Legendre phi of an argument above U64.
   Phi_Prime_Limit : constant := 16;
   --  Largest prime index that the native Legendre phi accepts.
   Phi_Native_Limit : constant := 40;
   --  Largest bound K of smooth_count above U64.
   Smooth_Bound_Limit : constant := 47;
   --  Largest bound K of rough_count above U64 (sixteen primes below it).
   Rough_Bound_Limit : constant := 59;

   --  True when a count over Low .. High is supported: the range is empty,
   --  or ends within U64, or holds fewer than Walk_Limit integers.
   function Range_Supported (Low, High : BI.Big_Integer) return Boolean;
   --  True when the powerfree functions can sieve up to N**(1/K): K below
   --  two, N below four, K above the base-2 logarithm of N, or a small root.
   function Root_Supported (N, K : BI.Big_Integer) return Boolean
     with Pre => N >= 0 and then K >= 0;

   --  PP.pm: almost_prime_count. Integers in Low .. High with exactly K
   --  prime factors counted with multiplicity.
   function Almost_Prime_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then Low >= 0
                 and then Range_Supported (Low, High),
          Post => Almost_Prime_Count'Result >= 0;
   --  Same, through N.
   function Almost_Prime_Count (K, N : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0 and then Range_Supported (1, N),
          Post => Almost_Prime_Count'Result >= 0;

   --  PP.pm: legendre_phi. Integers in 1 .. X with no prime factor among
   --  the first A primes. A is at most Phi_Native_Limit when X fits U64,
   --  and at most Phi_Prime_Limit above it.
   function Legendre_Phi (X, A : BI.Big_Integer) return BI.Big_Integer
     with Pre => X >= 0 and then A >= 0
                 and then ((X <= To_Big (U64'Last)
                            and then A <= Phi_Native_Limit)
                           or else A <= Phi_Prime_Limit),
          Post => Legendre_Phi'Result >= 0 and then Legendre_Phi'Result <= X;

   --  PP.pm: mertens. Sum of the Moebius function over Low .. High.
   function Mertens (Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High);
   --  Same, through N.
   function Mertens (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (1, N);

   --  PP.pm: nth_perfect_power. One based, the value 1 at index 1;
   --  undefined for N of zero.
   function Nth_Perfect_Power (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Perfect_Power'Result.Defined = (N /= 0);

   --  PP.pm: nth_powerfree. The N-th integer with no K-th power divisor
   --  above one; undefined for N of zero and for K below two. K must fit
   --  32 bits, and the root of the count must be supported.
   function Nth_Powerfree
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Optional_Big
     with Pre => N >= 0 and then K >= 0 and then K <= 2 ** 32 - 1
                 and then Root_Supported (N, K),
          Post => Nth_Powerfree'Result.Defined = (N /= 0 and then K >= 2);

   --  PP.pm: omega_prime_count. Integers in Low .. High with exactly K
   --  distinct prime factors.
   function Omega_Prime_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then Low >= 0
                 and then Range_Supported (Low, High),
          Post => Omega_Prime_Count'Result >= 0;
   --  Same, through N.
   function Omega_Prime_Count (K, N : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0 and then Range_Supported (1, N),
          Post => Omega_Prime_Count'Result >= 0;

   --  PP.pm: perfect_power_count. Perfect powers (with one) in Low .. High;
   --  exact for any size.
   function Perfect_Power_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => Low >= 0, Post => Perfect_Power_Count'Result >= 0;
   --  Same, through N.
   function Perfect_Power_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0, Post => Perfect_Power_Count'Result >= 0;

   --  PP.pm: powerfree_count. Integers in 1 .. N with no prime exponent
   --  reaching K (default two); K below two counts only one.
   function Powerfree_Count
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0 and then K <= 2 ** 32 - 1
                 and then Root_Supported (N, K),
          Post => Powerfree_Count'Result >= 0;
   --  PP.pm: powerfree_part_sum. Sum of the K-free parts of 1 .. N.
   function Powerfree_Part_Sum
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0 and then K <= 2 ** 32 - 1
                 and then Root_Supported (N, K),
          Post => Powerfree_Part_Sum'Result >= 0;
   --  PP.pm: powerfree_sum. Sum of the K-free integers in 1 .. N.
   function Powerfree_Sum
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0 and then K <= 2 ** 32 - 1
                 and then Root_Supported (N, K),
          Post => Powerfree_Sum'Result >= 0;

   --  PP.pm: powerful_count. Integers in Low .. High that are K-powerful
   --  (every prime exponent reaches K); K of one or less counts them all.
   function Powerful_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then Low >= 0
                 and then Range_Supported (Low, High),
          Post => Powerful_Count'Result >= 0;
   --  Same, through N, with the index after N as in PP.pm (default two).
   function Powerful_Count
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0 and then Range_Supported (1, N),
          Post => Powerful_Count'Result >= 0;

   --  PP.pm: prime_count. Primes in Low .. High.
   function Prime_Count (Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Prime_Count'Result >= 0;
   --  Same, through N.
   function Prime_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (2, N),
          Post => Prime_Count'Result >= 0;

   --  PP.pm: prime_power_count. Prime powers (P**E, E at least one) in
   --  Low .. High.
   function Prime_Power_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Prime_Power_Count'Result >= 0;
   --  Same, through N.
   function Prime_Power_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (2, N),
          Post => Prime_Power_Count'Result >= 0;

   --  PP.pm: rough_count. Integers in 1 .. N with no prime factor below K.
   --  Above U64, K is at most Rough_Bound_Limit.
   function Rough_Count (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0
                 and then (N <= To_Big (U64'Last)
                           or else K <= Rough_Bound_Limit),
          Post => Rough_Count'Result >= 0 and then Rough_Count'Result <= N;

   --  PP.pm: semiprime_count. Products of exactly two primes in Low .. High.
   function Semiprime_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Semiprime_Count'Result >= 0;
   --  Same, through N.
   function Semiprime_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (2, N),
          Post => Semiprime_Count'Result >= 0;

   --  PP.pm: smooth_count. Integers in 1 .. N with no prime factor above K.
   --  Above U64, K is at most Smooth_Bound_Limit.
   function Smooth_Count (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0
                 and then (N <= To_Big (U64'Last)
                           or else K <= Smooth_Bound_Limit),
          Post => Smooth_Count'Result >= 0 and then Smooth_Count'Result <= N;

   --  PP.pm: sumliouville. Sum of the Liouville function over Low .. High.
   function Sumliouville (Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High);
   --  Same, through N.
   function Sumliouville (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (1, N);

   --  PP.pm: sumpowerful. Sum of the K-powerful integers in Low .. High.
   function Sumpowerful (K, Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then Low >= 0
                 and then Range_Supported (Low, High),
          Post => Sumpowerful'Result >= 0;
   --  Same, through N (default K of two).
   function Sumpowerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0 and then Range_Supported (1, N),
          Post => Sumpowerful'Result >= 0;

   --  PP.pm: sum_primes. Sum of the primes in Low .. High.
   function Sum_Primes (Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Sum_Primes'Result >= 0;
   --  Same, through N.
   function Sum_Primes (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (2, N),
          Post => Sum_Primes'Result >= 0;

   --  PP.pm: sumtotient. Sum of Euler's phi over Low .. High.
   function Sumtotient (Low, High : BI.Big_Integer) return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Sumtotient'Result >= 0;
   --  Same, through N.
   function Sumtotient (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (1, N),
          Post => Sumtotient'Result >= 0;

   --  PP.pm: twin_prime_count. Primes P in Low .. High with P + 2 prime;
   --  the pair partner may lie above High, as in MPU.
   function Twin_Prime_Count (Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => Low >= 0 and then Range_Supported (Low, High),
          Post => Twin_Prime_Count'Result >= 0;
   --  Same, through N.
   function Twin_Prime_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then Range_Supported (2, N),
          Post => Twin_Prime_Count'Result >= 0;
end Math_Prime_Util.Big.Family_Counts;
