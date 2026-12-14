with Math_Prime_Util.Int;

--  Native rational arithmetic translated from MPU 0.75 rational.c.
package Math_Prime_Util.Rational with SPARK_Mode => On is
   use type U64;
   subtype I128 is Math_Prime_Util.Int.I128;
   use type I128;
   type Coefficients is array (Positive range <>) of I128;
   type Fraction is record
      Num : I128 := 0;
      Den : U64 := 1;
      Defined : Boolean := True;
   end record;
   type Fraction_Array is array (Positive range <>) of Fraction;

   --  rational.c: contfrac. Euclidean quotients; Den must be positive.
   function Contfrac (Num : I128; Den : U64) return Coefficients
     with Pre => Den > 0 and then Num in -I128 (U64'Last) .. I128 (U64'Last),
          Post => Contfrac'Result'Length in 1 .. 128;

   --  rational.c: convergents. Empty input denotes zero; overflow undefined.
   function Convergents (Terms : Coefficients) return Fraction_Array
     with Pre => Terms'Length <= 128,
          Post => Convergents'Result'Length = Terms'Length;

   --  rational.c: convergents (last pair). Zero tail terms are undefined.
   function From_Contfrac (Terms : Coefficients) return Fraction
     with Pre => Terms'Length <= 128,
          Post => (if From_Contfrac'Result.Defined then
                     From_Contfrac'Result.Den > 0);

   --  rational.c: bestrational. Magnitude approximation, bound in units.
   --  A negative input gives a negative numerator; failure is undefined.
   function Bestrational (X : Long_Long_Float; Bound : U64) return Fraction
     with Pre => True,
          Post => (if Bestrational'Result.Defined then
                     Bestrational'Result.Den in 1 .. Bound);

   --  rational.c: next_calkin_wilf. Reduced positive input.
   --  Native overflow returns undefined.
   function Next_Calkin_Wilf (Num, Den : U64) return Fraction
     with Pre => True,
          Post => (if Next_Calkin_Wilf'Result.Defined then
                     Next_Calkin_Wilf'Result.Den > 0);

   --  rational.c: next_stern_brocot. Reduced positive input.
   --  Native overflow returns undefined.
   function Next_Stern_Brocot (Num, Den : U64) return Fraction
     with Pre => True,
          Post => (if Next_Stern_Brocot'Result.Defined then
                     Next_Stern_Brocot'Result.Den > 0);

   --  rational.c: calkin_wilf_n. Zero denotes native index overflow.
   function Calkin_Wilf_N (Num, Den : U64) return U64
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Int.Gcd (Num, Den) = 1,
          Post => (if Num = Den then Calkin_Wilf_N'Result = 1);

   --  rational.c: stern_brocot_n. Zero denotes native index overflow.
   function Stern_Brocot_N (Num, Den : U64) return U64
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Int.Gcd (Num, Den) = 1,
          Post => (if Num = Den then Stern_Brocot_N'Result = 1);

   --  rational.c: calkin_wilf_n. MPU undef case: the index does not fit
   --  U64. Zero or non-reduced input (MPU croaks) also gives undefined.
   function Calkin_Wilf_N_Checked (Num, Den : U64)
      return Math_Prime_Util.Int.Optional_U64
     with Pre => True,
          Post => (if Num = Den and then Num > 0 then
                     Calkin_Wilf_N_Checked'Result.Defined
                     and then Calkin_Wilf_N_Checked'Result.Value = 1);
   --  rational.c: stern_brocot_n. MPU undef case: the index does not fit
   --  U64. Zero or non-reduced input (MPU croaks) also gives undefined.
   function Stern_Brocot_N_Checked (Num, Den : U64)
      return Math_Prime_Util.Int.Optional_U64
     with Pre => True,
          Post => (if Num = Den and then Num > 0 then
                     Stern_Brocot_N_Checked'Result.Defined
                     and then Stern_Brocot_N_Checked'Result.Value = 1);
   --  rational.c: nth_calkin_wilf. One-based breadth-first tree index.
   function Nth_Calkin_Wilf (N : U64) return Fraction
     with Pre => N > 0,
          Post => Nth_Calkin_Wilf'Result.Defined
       and then Nth_Calkin_Wilf'Result.Den > 0;

   --  rational.c: nth_stern_brocot. One-based breadth-first tree index.
   function Nth_Stern_Brocot (N : U64) return Fraction
     with Pre => N > 0,
          Post => Nth_Stern_Brocot'Result.Defined
       and then Nth_Stern_Brocot'Result.Den > 0;

   --  rational.c: nth_stern_diatomic. Stern sequence at zero-based index.
   function Nth_Stern_Diatomic (N : U64) return U64
     with Pre => True, Post => Nth_Stern_Diatomic'Result <= N;

   --  Largest order of Farey_Rank, and the largest order of Farey that
   --  the tests build inside 2 GB; see the bounds below.
   Farey_Tested_Order : constant := 9_000;
   Rank_Limit : constant := 20_000_000;

   --  rational.c: farey_array. Ordered fractions in [0,1], order N.
   --  Bounds. C: n is uint32_t and the call returns 0 (undefined) unless
   --  the length 1 + sumtotient (n) is below 4_294_967_295, which holds for
   --  n <= 118_868 (length 4_294_911_711). Ada: the contract bound is
   --  retained at 1_000_000. Reason: a Fraction takes 32 bytes (I128, U64,
   --  Boolean), so the 118_868 C array would need about 137 GB. Inside a
   --  2 GB address space the largest order that fits is about 9_000
   --  (24_621_519 members, 788 MB, copied one time); a larger order needs
   --  more memory and raises Storage_Error when the memory is not there.
   function Farey (N : Positive) return Fraction_Array
     with Pre => N <= 1_000_000,
          Post => Farey'Result'Length >= 2;

   --  rational.c: farey_length. Count fractions including zero and one.
   --  N = 0 violates the precondition; native overflow is undefined.
   function Farey_Len (N : U64) return Int.Optional_U64
     with SPARK_Mode => Off, Pre => N >= 1,
          Post => (if Farey_Len'Result.Defined then
                     Farey_Len'Result.Value >= 2);

   --  Zero-based member of F_N; K = 0 returns 0/1. Invalid order or
   --  index violates the precondition. Bounds. C: n is uint32_t, so every
   --  order up to 2**32-1; Ada: the same 2**32-1 (the bound 1_000_000 of
   --  earlier heads is gone). Time: about log2 (N) calls of Farey_Rank
   --  (rational.c kth_farey), then a short walk; see Farey_Rank for the
   --  cost of one call. Storage: the workspace of one Farey_Rank call at a
   --  time, taken from the heap and released on return, also when an
   --  exception is raised (4 * (N + 1) bytes, rounded up to blocks of
   --  4 MiB: 16 GiB at N = 2**32-1).
   function Farey_Nth (N, K : U64) return Fraction
     with SPARK_Mode => Off,
          Pre => N in 1 .. 2 ** 32 - 1
            and then K < Farey_Len (N).Value,
          Post => Farey_Nth'Result.Defined
            and then Farey_Nth'Result.Den in 1 .. N;

   --  rational.c: next_farey. Undefined at or beyond one, or outside F_N.
   --  Bounds. C: n, p and q are uint32_t, so 0 .. 2**32-1 for each (the
   --  reduced denominator must also be at most n). Ada: the same 2**32-1
   --  for N, Num and Den; no smaller Ada bound. The work is one extended
   --  gcd, so the full range is constant time and constant storage.
   function Next_Farey (N, Num, Den : U64) return Fraction
     with Pre => N <= 2 ** 32 - 1 and then Num <= 2 ** 32 - 1
       and then Den <= 2 ** 32 - 1,
          Post => (if Next_Farey'Result.Defined then
                     Next_Farey'Result.Den in 1 .. N);

   --  rational.c: farey_rank. Number of members strictly below Num/Den.
   --  Bounds. C: n is uint32_t (n = 2**32-1 returns UV_MAX as overflow),
   --  p and q are uint32_t; the sieve keeps n + 1 words of 32 bits, so
   --  16 GiB at the top of the range. Ada: the U64 profile takes every
   --  N <= 2**32-1, Num and Den up to 2**32-1. Time: about
   --  0.2 microseconds per unit of N on the checked worker (1e7: 1.4 s,
   --  5e7: 9.8 s, 1e8: 19.7 s), so Rank_Limit = 20_000_000 was the
   --  largest order inside the 5 second budget of the earlier design;
   --  that budget is not a rule now and the Natural profile keeps its
   --  bound. Storage: 4 * (N + 1) bytes from the heap (a controlled
   --  vector of blocks of 4 MiB, no task stack), released on return also
   --  when an exception is raised: 400 MB at N = 10**8, 16 GiB at
   --  N = 2**32-1. A storage failure raises Storage_Error. The sieve is
   --  not in the SPARK subset.
   function Farey_Rank (N : Natural; Num, Den : U64) return U64
     with SPARK_Mode => Off,
          Pre => N <= Rank_Limit and then Num <= 2 ** 32 - 1
       and then Den <= 2 ** 32 - 1,
          Post => (if Num = 0 or else Den = 0 then Farey_Rank'Result = 0);

   --  Same function for every order N <= 2**32-1 (C: uint32_t n).
   function Farey_Rank (N : U64; Num, Den : U64) return U64
     with SPARK_Mode => Off,
          Pre => N <= 2 ** 32 - 1 and then Num <= 2 ** 32 - 1
       and then Den <= 2 ** 32 - 1,
          Post => (if Num = 0 or else Den = 0 then Farey_Rank'Result = 0);
end Math_Prime_Util.Rational;
