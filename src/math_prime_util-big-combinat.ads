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
end Math_Prime_Util.Big.Combinat;
