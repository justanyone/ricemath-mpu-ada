with Math_Prime_Util.Int;

--  Prime counting and summation from Math::Prime::Util 0.75.
package Math_Prime_Util.Count with SPARK_Mode => On is
   use type U64;

   --  lmo.c: LMO_prime_count accepts every native argument. The
   --  constant is U64'Last, the same range as MPU's UV prime_count.
   Prime_Count_Limit : constant U64 := U64'Last;

   --  prime_counts.c: MPU_MAX_PRIME_IDX. Largest N with an Nth_Prime.
   Nth_Prime_Limit : constant U64 := 425_656_284_035_217_743;

   --  Former bound on the index A of Legendre_Phi (the plain recursion).
   --  Legendre_Phi now accepts every Natural A; no library unit reads
   --  this constant.
   Legendre_Index_Limit : constant Natural := 40;

   --  prime_sums.c: _sum_primes128 and sum_primes128. Sum primes <= High.
   --  Undefined on U64 overflow. Storage_Error may propagate.
   function Sum_Primes (High : U64) return Int.Optional_U64
     with Pre => True,
          Post => (if High < 2 then Sum_Primes'Result.Defined
                   and then Sum_Primes'Result.Value = 0
                   elsif Sum_Primes'Result.Defined then
                     Sum_Primes'Result.Value >= 2);

   --  prime_sums.c: sum_primes128, _sum_primes_range128. Inclusive range.
   --  Empty ranges return zero. Storage_Error may propagate.
   function Sum_Primes (Low, High : U64) return Int.Optional_U64
     with Pre => True,
          Post => (if Low > High or else High < 2
                   then Sum_Primes'Result.Defined
                   and then Sum_Primes'Result.Value = 0);

   --  lmo.c: LMO_prime_count, extended LMO with prime_count_tables.h
   --  lookups. Returns pi (High). Storage_Error may propagate from the
   --  factor and phi tables.
   function Prime_Count (High : U64) return U64
     with Pre => True,
          Post => (if High < 2 then Prime_Count'Result = 0)
                  and then Prime_Count'Result <= High;

   --  prime_counts.c: prime_count_range. Inclusive Low .. High.
   --  Reversed bounds and High < 2 return zero. Narrow intervals use
   --  the segmented sieve directly. Prime_Count_Limit is the full native
   --  range, so every Low .. High is accepted. Storage_Error may
   --  propagate for prefix counts.
   function Prime_Count (Low, High : U64) return U64
     with Pre => Low > High or else High <= Prime_Count_Limit
                   or else High - Low <= 100_000,
          Post => (if Low > High or else High < 2 then
                     Prime_Count'Result = 0
                   else Prime_Count'Result <= High - U64'Max (Low, 2) + 1);

   --  legendre_phi.c: legendre_phi. Counts n in 1 .. X with no prime
   --  factor among the first A primes, for every A. A small table for
   --  A <= 6, the prime count when p_(A + 1) is above the square root of
   --  X, else a recursion on A with a store of repeated values (local to
   --  the call). Storage_Error may propagate from the sieve and store.
   function Legendre_Phi (X : U64; A : Natural) return U64
     with Pre => X <= Prime_Count_Limit,
          Post => (if X = 0 or else A = 0 then Legendre_Phi'Result = X)
                  and then Legendre_Phi'Result <= X;

   --  prime_counts.c: nth_prime. Returns the N-th prime (N >= 1), found
   --  from Prime_Count at Nth_Prime_Approx and a segmented sieve walk.
   --  Dies on N = 0 or N above Nth_Prime_Limit (Pre).
   function Nth_Prime (N : U64) return U64
     with Pre => N >= 1 and then N <= Nth_Prime_Limit,
          Post => Nth_Prime'Result >= 2;
   --  prime_counts.c: prime_count_lower. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range. The steps and
   --  types are those of the C code: long double as Long_Long_Float and
   --  the NV (double) Li of real.c as Long_Float. The result equals MPU
   --  (XS build) exactly where Long_Long_Float is the 80-bit x87 type
   --  (GNAT on x86-64), the type of the C long double.
   function Prime_Count_Lower (High : U64) return U64
     with Pre => True,
          Post => Prime_Count_Lower'Result <= U64'Last;

   --  prime_counts.c: prime_count_upper. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range. Same steps and
   --  types as the C code; exact match with MPU for the 80-bit
   --  Long_Long_Float (see Prime_Count_Lower).
   function Prime_Count_Upper (High : U64) return U64
     with Pre => True,
          Post => Prime_Count_Upper'Result <= U64'Last;

   --  prime_counts.c: prime_count_approx. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range. real.c
   --  RiemannR step by step in Long_Long_Float; exact match with MPU for
   --  the 80-bit Long_Long_Float (see Prime_Count_Lower).
   function Prime_Count_Approx (High : U64) return U64
     with Pre => True,
          Post => Prime_Count_Approx'Result <= U64'Last;

   --  prime_counts.c: nth_prime_lower. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range.
   function Nth_Prime_Lower (N : U64) return U64
     with Pre => N >= 1 and then N <= 425_656_284_035_217_743,
          Post => Nth_Prime_Lower'Result <= U64'Last;

   --  prime_counts.c: nth_prime_upper. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range. MPU_MAX_PRIME
   --  once the estimate reaches UV_MAX, as in the C code.
   function Nth_Prime_Upper (N : U64) return U64
     with Pre => N >= 1 and then N <= 425_656_284_035_217_743,
          Post => Nth_Prime_Upper'Result <= U64'Last;

   --  prime_counts.c: nth_prime_approx. Native integer estimate or bound.
   --  Nth-prime indices must fit the native prime range. real.c
   --  inverse_R and ld_inverse_R step by step in Long_Long_Float; the
   --  result is U64'Last (UV_MAX) once ceil (t) reaches it. Exact match
   --  with MPU for the 80-bit Long_Long_Float (see Prime_Count_Lower).
   function Nth_Prime_Approx (N : U64) return U64
     with Pre => N >= 1 and then N <= 425_656_284_035_217_743,
          Post => Nth_Prime_Approx'Result <= U64'Last;
   --  prime_counts.c: nth_prime. MPU returns undef for N = 0 and for N
   --  above Nth_Prime_Limit (MPU_MAX_PRIME_IDX); this form returns
   --  undefined there instead of failing the Pre of Nth_Prime.
   function Nth_Prime_Checked (N : U64) return Int.Optional_U64
     with Pre => True,
          Post => Nth_Prime_Checked'Result.Defined =
                    (N >= 1 and then N <= Nth_Prime_Limit);
   --  prime_counts.c: nth_prime_lower. MPU undef case: N = 0 or N above
   --  Nth_Prime_Limit gives undefined.
   function Nth_Prime_Lower_Checked (N : U64) return Int.Optional_U64
     with Pre => True,
          Post => Nth_Prime_Lower_Checked'Result.Defined =
                    (N >= 1 and then N <= Nth_Prime_Limit);
   --  prime_counts.c: nth_prime_upper. MPU undef case: N = 0 or N above
   --  Nth_Prime_Limit gives undefined.
   function Nth_Prime_Upper_Checked (N : U64) return Int.Optional_U64
     with Pre => True,
          Post => Nth_Prime_Upper_Checked'Result.Defined =
                    (N >= 1 and then N <= Nth_Prime_Limit);
   --  prime_counts.c: nth_prime_approx. MPU undef case: N = 0 or N above
   --  Nth_Prime_Limit gives undefined.
   function Nth_Prime_Approx_Checked (N : U64) return Int.Optional_U64
     with Pre => True,
          Post => Nth_Prime_Approx_Checked'Result.Defined =
                    (N >= 1 and then N <= Nth_Prime_Limit);

   --  real.c: chebyshev_theta. Sum of natural logs, in real units.
   --  Starts from the largest point of the real.c _cheby_theta table
   --  (122 points up to 10**14) at or below N and sieves only from that
   --  point to N, eight primes per log, in a Neumaier sum.
   --  Storage_Error may propagate from the segmented sieve.
   function Chebyshev_Theta (N : U64) return Long_Float
     with Pre => N <= Prime_Count_Limit,
          Post => Chebyshev_Theta'Result >= 0.0;

   --  real.c: chebyshev_psi. Sum of natural logs, in real units: the
   --  Neumaier sum of Chebyshev_Theta (Rootint (N, K)) for each K.
   --  Storage_Error may propagate from the segmented sieve.
   function Chebyshev_Psi (N : U64) return Long_Float
     with Pre => N <= Prime_Count_Limit,
          Post => Chebyshev_Psi'Result >= 0.0;

end Math_Prime_Util.Count;
