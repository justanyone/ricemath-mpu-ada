with Math_Prime_Util.Vec;
--  Unbounded combinatorics, after PP.pm (bell_number, bernfrac,
--  catalan_number, falling_factorial, fubini, harmfrac, multifactorial,
--  numtoperm, partitions, partitionsq, permtonum, ramanujan_tau,
--  rising_factorial, stirling, subfactorial) and the native counterparts
--  in Math_Prime_Util.Combinat. Factorials and binomials come from
--  Math_Prime_Util.Big.Arith, prime factors from Math_Prime_Util.Big.Factor.
--  Big_Integers only, no external library. PP.pm croaks on an index above
--  the native signed range; here every index that drives a loop or an
--  array is limited to Max_Index. A list result that is undefined in MPU
--  (numtoperm with a zero length) is an empty list, as in Big.Functions.
--  A fraction is the reduced pair numerator and denominator, with a
--  positive denominator.
package Math_Prime_Util.Big.Combinat with SPARK_Mode => Off is
   --  Largest index N for the operations that loop or allocate over N.
   Max_Index : constant := 2 ** 31 - 1;
   --  Kind of Stirling number: signed first kind, second kind, Lah.
   subtype Stirling_Kind is Positive range 1 .. 3;
   --  Reduced fraction; the denominator is positive.
   type Fraction is record
      Num, Den : BI.Big_Integer;
   end record;
   --  PP.pm: bell_number. Number of partitions of an N-set (Bell triangle);
   --  B (0) = 1.
   function Bell_Number (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Bell_Number'Result >= 1;
   --  PP.pm: bernfrac. Bernoulli number B (N) as a reduced fraction, with
   --  B (1) = +1/2; zero (0/1) for odd N above one. Seidel's method.
   function Bernfrac (N : BI.Big_Integer) return Fraction
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Bernfrac'Result.Den >= 1;
   --  PP.pm: catalan_number. Binomial (2 N, N) / (N + 1); one for N below
   --  two.
   function Catalan_Number (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Catalan_Number'Result >= 1;
   --  PP.pm: falling_factorial. N (N - 1) ... (N - M + 1) for signed N;
   --  one for M of zero, zero when M exceeds a nonnegative N.
   function Falling_Factorial (N, M : BI.Big_Integer) return BI.Big_Integer
     with Pre => M >= 0 and then Fits_U64 (M),
          Post => (if M = 0 then Falling_Factorial'Result = 1);
   --  PP.pm: fubini. Ordered Bell number (number of weak orderings of an
   --  N-set); F (0) = 1.
   function Fubini (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Fubini'Result >= 1;
   --  PP.pm: harmfrac. Harmonic number 1 + 1/2 + ... + 1/N as a reduced
   --  fraction; 0/1 for N of zero.
   function Harmfrac (N : BI.Big_Integer) return Fraction
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Harmfrac'Result.Den >= 1;
   --  PP.pm: multifactorial. N (N - K) (N - 2 K) ... down to the last term
   --  of at most K; one for N of zero. K is the step and must be positive.
   function Multifactorial (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K > 0,
          Post => Multifactorial'Result >= 1;
   --  PP.pm: numtoperm. The K-th (zero-based, lexicographic) permutation
   --  of 0 .. N - 1; K is taken modulo N factorial, and may be negative.
   --  Empty for N of zero (MPU undef), (0) for N of one.
   function Numtoperm (N, K : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Numtoperm'Result.Is_Empty = (N = 0);
   --  PP.pm: partitions. Number of partitions of N (Euler's pentagonal
   --  recurrence).
   function Partitions (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Partitions'Result >= 1;
   --  PP.pm: partitionsq. Number of partitions of N into distinct parts.
   function Partitionsq (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Partitionsq'Result >= 1;
   --  PP.pm: permtonum. Lexicographic rank of a permutation of
   --  0 .. P'Length - 1; zero for the empty list. An entry that is
   --  negative, too large or repeated raises Constraint_Error (the MPU
   --  croak "invalid permutation array").
   function Permtonum (P : Math_Prime_Util.Vec.Int_Vector)
      return BI.Big_Integer
     with Post => Permtonum'Result >= 0;
   --  PP.pm: ramanujan_tau. The tau function of Ramanujan; zero for N of
   --  zero or less. Cohen's method with Hurwitz class numbers for each
   --  prime factor, so a prime factor above 2 ** 60 raises
   --  Constraint_Error (that run time is out of reach anyway).
   function Ramanujan_Tau (N : BI.Big_Integer) return BI.Big_Integer
     with Post => (if N <= 0 then Ramanujan_Tau'Result = 0);
   --  PP.pm: rising_factorial. N (N + 1) ... (N + M - 1) for signed N;
   --  one for M of zero.
   function Rising_Factorial (N, M : BI.Big_Integer) return BI.Big_Integer
     with Pre => M >= 0 and then Fits_U64 (M),
          Post => (if M = 0 then Rising_Factorial'Result = 1);
   --  PP.pm: stirling. Stirling number of the first kind (signed), of the
   --  second kind, or the Lah number (Kind 3) for N and K; zero when K
   --  is zero or above N (unless both are zero, which gives one).
   function Stirling
     (N, K : BI.Big_Integer; Kind : Stirling_Kind := 1)
      return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index
                 and then K >= 0 and then K <= Max_Index,
          Post => (if N = K then Stirling'Result = 1);
   --  PP.pm: subfactorial. Number of derangements of an N-set; D (0) = 1.
   function Subfactorial (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Index,
          Post => Subfactorial'Result >= 0;
   --  PP.pm: hclassno. Twelve times the Hurwitz class number H (N): minus
   --  one for zero, zero for a negative N and for N of 1 or 2 mod 4. The
   --  work is about sqrt (N) steps, as in PP.pm. An N above 2 ** 63 - 1
   --  raises Constraint_Error (the MPU croak "n must fit in native signed
   --  integer"). The native counterpart is Math_Prime_Util.Combinat.
   function Hclassno (N : BI.Big_Integer) return BI.Big_Integer
     with Post => (if N < 0 then Hclassno'Result = 0
                   elsif N = 0 then Hclassno'Result = -1);
   --  PP.pm: integer_complexity (A005245), the fewest ones that write N
   --  with additions and multiplications. Undefined (MPU undef) for N of
   --  zero. An N above 2 ** 63 - 1 raises Constraint_Error (the MPU
   --  croak); so does an N above Integer_Complexity_Limit, the table size
   --  of the native counterpart that this function calls.
   function Integer_Complexity (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Integer_Complexity'Result.Defined = (N /= 0);
   --  Largest exponent that Is_Happy accepts; PP.pm croaks above ten.
   Max_Happy_Exponent : constant := 10;
   --  PP.pm: is_happy. The number of steps (counting N itself, so one for
   --  N of one) that N needs to reach one when it is repeatedly replaced
   --  by the sum of the Exponent-th powers of its base-Base digits, zero
   --  when the sequence cycles without reaching one. Zero for N of zero.
   --  The argument order is the order of PP.pm and of the fixture rows
   --  (N, Base, Exponent), the same as Math_Prime_Util.Combinat.Is_Happy.
   function Is_Happy
     (N : BI.Big_Integer; Base : BI.Big_Integer := 10;
      Exponent : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => N >= 0 and then Base >= 2 and then Exponent >= 0
                 and then Exponent <= Max_Happy_Exponent,
          Post => Is_Happy'Result >= 0
                  and then (if N = 1 then Is_Happy'Result = 1);
   --  PP.pm: inverse_sigma0, after inverse_sigma0.c. Ascending list of the
   --  integers in Low .. High (Low is raised to one) that have exactly K
   --  divisors. Empty (MPU: an empty list) for K of zero, for K of one
   --  unless Low is at most one, and when the range or K leaves no value.
   --  A K that fits U64 with Low at most High / 2 uses the prime signature
   --  generator of PP.pm; otherwise each integer of the range is factored.
   function Inverse_Sigma0 (K, Low, High : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => K >= 0 and then Low >= 0 and then High >= 0,
          Post => (if K = 0 or else High = 0
                   then Inverse_Sigma0'Result.Is_Empty);
   --  PP.pm: inverse_sigma0_count. The length of the Inverse_Sigma0 list,
   --  computed without building it for the generator case.
   function Inverse_Sigma0_Count (K, Low, High : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => K >= 0 and then Low >= 0 and then High >= 0,
          Post => Inverse_Sigma0_Count'Result >= 0
                  and then (if K = 0 then Inverse_Sigma0_Count'Result = 0);
   --  PP.pm: is_catalan_pseudoprime. Aebi and Cairns: odd N with the
   --  central binomial test. N below four gives True from two on; even N
   --  gives False. An odd N within U64 is the native test. An odd N above
   --  2 ** 64 - 1 needs binomialmod, which no function of this tier
   --  offers, so it raises Constraint_Error.
   function Is_Catalan_Pseudoprime (N : BI.Big_Integer) return Boolean
     with Post => (if N < 2 or else (N > 2 and then N mod 2 = 0)
                   then not Is_Catalan_Pseudoprime'Result);
   --  congruent_numbers.c, PP.pm: is_congruent_number. True when N is the
   --  area of a rational right triangle. N below 13 is true for 5 .. 7;
   --  N of 5, 6 or 7 mod 8 is true; then the square-free part is tested by
   --  the filters of PP.pm (primes, 2p, pq, 2pq) and at last Tunnell's
   --  count (weak BSD, as the native tier). Tunnell's count of an N above
   --  2 ** 32 is as slow as in PP.pm.
   function Is_Congruent_Number (N : BI.Big_Integer) return Boolean
     with Pre => N >= 0,
          Post => (if N >= 5 and then N <= 7
                   then Is_Congruent_Number'Result
                   elsif N < 5 then not Is_Congruent_Number'Result);
   --  PP.pm: is_pillai. The least V with V! = -1 mod N and N mod V /= 1,
   --  else zero; zero for N below 23 and for N with a factor 2, 3, 5 or 7.
   --  The search is linear in N, as in PP.pm.
   function Is_Pillai (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Is_Pillai'Result >= 0
                  and then (if N < 23 then Is_Pillai'Result = 0);
end Math_Prime_Util.Big.Combinat;
