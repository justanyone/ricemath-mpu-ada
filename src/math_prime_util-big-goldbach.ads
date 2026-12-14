--  Unbounded Goldbach partitions, after goldbach.c (goldbach_pair_count,
--  goldbach_pairs) and PP.pm. The native counterpart is
--  Math_Prime_Util.Goldbach. Big_Integers only, no external library.
--  A pair is two primes that sum to N. N below four has none. Four and
--  every odd N have the single pair (2, N - 2) when N - 2 is prime, so an
--  odd N of any size is answered with one primality test. An even N needs
--  a walk over the primes up to N / 2, so it is limited to the unsigned
--  64-bit range, which the native tier answers. The MPU undef of
--  goldbach_pairs, the empty list, is the empty vector. A negative N, or
--  an even N above 64 bits, violates the precondition (MPU croaks on a
--  negative N).
package Math_Prime_Util.Big.Goldbach with SPARK_Mode => Off is
   --  True when Goldbach_Pair_Count and Goldbach_Pairs can answer N.
   function Supported (N : BI.Big_Integer) return Boolean
     with Post => Supported'Result =
       (N >= 0 and then (N mod 2 = 1 or else Fits_U64 (N)));
   --  goldbach.c: goldbach_pair_count. Number of unordered prime pairs that
   --  sum to N; zero below four.
   function Goldbach_Pair_Count (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => Supported (N),
          Post => Goldbach_Pair_Count'Result >= 0
            and then (if N < 4 then Goldbach_Pair_Count'Result = 0);
   --  goldbach.c: goldbach_pairs. The smaller prime of each unordered pair,
   --  ascending; empty when no pair exists, including every N below four.
   function Goldbach_Pairs (N : BI.Big_Integer) return Int_Vector
     with Pre => Supported (N),
          Post => (if N < 4 then Goldbach_Pairs'Result.Is_Empty);
end Math_Prime_Util.Big.Goldbach;
