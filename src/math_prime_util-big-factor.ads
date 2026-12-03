with Ada.Containers;
with Ada.Containers.Vectors;
with Math_Prime_Util.Vec;
--  Unbounded factoring, divisor and arithmetic-function operations, after
--  PP.pm, reference/mpu/factor.c and ECM.pm. Native counterparts live in
--  Math_Prime_Util.Factor and Math_Prime_Util.Arith. Prime factors come
--  back as Vec.Int_Vector, ascending, with multiplicity. The split
--  functions are single attempts: they return the input unchanged (one
--  element) when no split is found, and the small primes 2, 3 and 5 are
--  always stripped first, as in the XS wrappers. Negative inputs are
--  contract errors, except for Euler_Phi and Moebius which accept any
--  sign as the native tier does. Big_Integers only, no external library;
--  inputs below
--  2**127 run on a private native Montgomery engine for speed.
package Math_Prime_Util.Big.Factor with SPARK_Mode => Off is
   --  A prime and its exponent in a factorization.
   type Prime_Power is record
      Prime : BI.Big_Integer;
      Exponent : Positive;
   end record;
   package Prime_Power_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Prime_Power);
   subtype Prime_Power_Vector is Prime_Power_Vectors.Vector;
   subtype Sign_Value is Integer range -1 .. 1;
   --  Product of the elements; the empty product is one.
   function Product (Values : Math_Prime_Util.Vec.Int_Vector)
      return BI.Big_Integer;
   --  Contract used by every factor-list result: the list multiplies back
   --  to N, with Factor (0) = (0) and Factor (1) the empty list.
   function Multiplies_Back
     (Values : Math_Prime_Util.Vec.Int_Vector; N : BI.Big_Integer)
      return Boolean is (Product (Values) = N);
   --  PP.pm: factor. Prime factors, ascending, with multiplicity: trial
   --  division to 4999, perfect powers, then Brent rho, Pollard p-1 and
   --  ECM (a growing ECM ladder is the QS-free fallback). Inputs below
   --  2**64 use the native Math_Prime_Util.Factor.Factor. N must not be
   --  negative; Factor (0) is (0) and Factor (1) is empty.
   function Factor (N : BI.Big_Integer) return Int_Vector
     with Pre => N >= 0,
          Post => Multiplies_Back (Factor'Result, N)
            and then (if N = 1 then Factor'Result.Is_Empty
                      else not Factor'Result.Is_Empty);
   --  PP.pm: factor_exp. Ascending prime and exponent pairs; (0, 1) for
   --  zero and empty for one. N must not be negative.
   function Factor_Exp (N : BI.Big_Integer) return Prime_Power_Vector
     with Pre => N >= 0,
          Post => (if N = 1 then Factor_Exp'Result.Is_Empty
                   else not Factor_Exp'Result.Is_Empty);
   --  PP.pm: trial_factor. Trial division by every prime up to Limit (zero
   --  means through the square root of what is left); 2, 3 and 5 are
   --  always removed. The cofactor, prime or not, is the last element.
   function Trial_Factor
     (N : BI.Big_Integer; Limit : BI.Big_Integer := 0) return Int_Vector
     with Pre => N >= 0 and then Limit >= 0,
          Post => Multiplies_Back (Trial_Factor'Result, N);
   --  ECM.pm: ecm_factor_pp. Two-stage ECM on Suyama curves. B1 zero runs
   --  the reference ramp (B1 = 500, 2000, ... with 40 curves each); B2
   --  zero means 20 * B1. One split, or N when no factor is found.
   function Ecm_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 0;
      B2 : BI.Big_Integer := 0; Curves : BI.Big_Integer := 10)
      return Int_Vector
     with Pre => N >= 0 and then B1 >= 0 and then B2 >= 0
       and then Curves >= 0 and then B1 <= 2 ** 62 and then B2 <= 2 ** 62
       and then Curves <= 2 ** 31 - 1,
          Post => Multiplies_Back (Ecm_Factor'Result, N);
   --  PP.pm: holf_factor. Hart's one-line factoring over Rounds values of
   --  the multiplier starting at Startpos (one or more).
   function Holf_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 8_000_000;
      Startpos : BI.Big_Integer := 1) return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then Startpos >= 0
       and then Rounds <= 2 ** 62 and then Startpos <= 2 ** 62,
          Post => Multiplies_Back (Holf_Factor'Result, N);
   --  PP.pm: pbrent_factor (_factor_pbrent). Brent rho with batched gcds
   --  on x*x + A; A defaults to one.
   function Pbrent_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000;
      A : BI.Big_Integer := 1) return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then A >= 0
       and then Rounds <= 2 ** 62,
          Post => Multiplies_Back (Pbrent_Factor'Result, N);
   --  PP.pm: pminus1_factor (_factor_pminus1). Stage one through B1; stage
   --  two through B2 (zero means 10 * B1). B1 below seven gives N.
   function Pminus1_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 1_000_000;
      B2 : BI.Big_Integer := 0) return Int_Vector
     with Pre => N >= 0 and then B1 >= 0 and then B2 >= 0
       and then B1 <= 2 ** 62 and then B2 <= 2 ** 62,
          Post => Multiplies_Back (Pminus1_Factor'Result, N);
   --  factor.c: pplus1_factor. Williams p+1 with one stage through the
   --  bound B1 (default 200, as the XS wrapper) from the two start values
   --  7 and 11. After the 2, 3, 5 strip and a primality test, a rest that
   --  fits U64 goes to the native Math_Prime_Util.Factor.Pplus1_Factor.
   --  One split, or the rest when no factor is found. The pure-Perl
   --  reference has only a Brent rho stub here (upstream finding 17).
   function Pplus1_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 200) return Int_Vector
     with Pre => N >= 0 and then B1 >= 0 and then B1 <= 2 ** 62,
          Post => Multiplies_Back (Pplus1_Factor'Result, N);
   --  PP.pm: prho_factor (_factor_prho). Pollard rho (Floyd cycle) on
   --  x*x + A; A defaults to three.
   function Prho_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000;
      A : BI.Big_Integer := 3) return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then A >= 0
       and then Rounds <= 2 ** 62,
          Post => Multiplies_Back (Prho_Factor'Result, N);
   --  factor.c: squfof_factor and squfof_unit. Shanks' square forms
   --  factorization, racing the 38 multipliers of the C reference for a
   --  total of Rounds steps. A rest that fits U64 goes to the native
   --  Math_Prime_Util.Factor.Squfof_Factor; above it the C limit of 62
   --  bits does not apply, since Big_Integers do not overflow. One split,
   --  or the rest when no factor is found.
   function Squfof_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000)
      return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then Rounds <= 2 ** 62,
          Post => Multiplies_Back (Squfof_Factor'Result, N);
   --  PP.pm: cheb_factor (_factor_cheb). Chebyshev (Lucas V) smoothness
   --  split with bound B (zero selects 8 * floor(log2 N)**2) and start
   --  Initx (zero selects 72).
   function Cheb_Factor
     (N : BI.Big_Integer; B : BI.Big_Integer := 0;
      Initx : BI.Big_Integer := 0) return Int_Vector
     with Pre => N >= 0 and then B >= 0 and then Initx >= 0
       and then B <= 2 ** 62,
          Post => Multiplies_Back (Cheb_Factor'Result, N);
   --  PP.pm: fermat_factor (_factor_fermat). Fermat's method for Rounds
   --  steps above the square root.
   function Fermat_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 64_000_000)
      return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then Rounds <= 2 ** 62,
          Post => Multiplies_Back (Fermat_Factor'Result, N);
   --  factor.c: lehman_factor with trial division (the XS default). A
   --  rest that fits U64 goes to the native
   --  Math_Prime_Util.Factor.Lehman_Factor. Above it: trial division by
   --  every prime below 65535 (the C cut and the end of its last trial
   --  range at these sizes), then the Lehman core in exact integers (the
   --  C core stops at 43 bits because it uses doubles) for at most Rounds
   --  square tests. One split, or the rest when no factor is found.
   function Lehman_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000)
      return Int_Vector
     with Pre => N >= 0 and then Rounds >= 0 and then Rounds <= 2 ** 62,
          Post => Multiplies_Back (Lehman_Factor'Result, N);
   --  PP.pm: divisors. Ascending divisors of N that do not exceed Limit.
   --  Empty when N or Limit is zero; Limit above N means N.
   function Divisors
     (N : BI.Big_Integer; Limit : BI.Big_Integer) return Int_Vector
     with Pre => N >= 0 and then Limit >= 0,
          Post => (if N = 0 or else Limit = 0 then Divisors'Result.Is_Empty
                   else not Divisors'Result.Is_Empty);
   --  PP.pm: divisors with the limit equal to N.
   function Divisors (N : BI.Big_Integer) return Int_Vector
     with Pre => N >= 0,
          Post => (if N = 0 then Divisors'Result.Is_Empty
                   else not Divisors'Result.Is_Empty);
   --  PP.pm: divisor_sum. Sum of the K-th powers of the divisors of N;
   --  K = 0 counts them. Zero for N = 0. K must fit a Natural.
   function Divisor_Sum
     (N : BI.Big_Integer; K : BI.Big_Integer := 1) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0 and then K <= 2 ** 31 - 1,
          Post => Divisor_Sum'Result >= 0;
   --  PP.pm: euler_phi. Count of integers up to N coprime to N; zero for
   --  N of zero or less, as the native tier.
   function Euler_Phi (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Euler_Phi'Result >= 0
       and then (if N <= 0 then Euler_Phi'Result = 0
                 else Euler_Phi'Result <= N);
   --  PP.pm: carmichael_lambda. Exponent of the unit group; zero for N = 0.
   function Carmichael_Lambda (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Carmichael_Lambda'Result >= 0
            and then Carmichael_Lambda'Result <= N;
   --  PP.pm: moebius. Mu of the absolute value; zero for N = 0.
   function Moebius (N : BI.Big_Integer) return Sign_Value
     with Post => (if N = 0 then Moebius'Result = 0);
   --  PP.pm: is_square_free. False for zero, True for one.
   function Is_Square_Free (N : BI.Big_Integer) return Boolean
     with Pre => N >= 0,
          Post => (if N = 0 then not Is_Square_Free'Result
                   elsif N = 1 then Is_Square_Free'Result);
   --  PP.pm: prime_omega. Count of distinct prime factors; one for zero.
   function Prime_Omega (N : BI.Big_Integer) return Natural
     with Pre => N >= 0,
          Post => (if N = 1 then Prime_Omega'Result = 0
                   elsif N = 0 then Prime_Omega'Result = 1);
   --  PP.pm: prime_bigomega. Prime factors with multiplicity; one for zero.
   function Prime_Bigomega (N : BI.Big_Integer) return Natural
     with Pre => N >= 0,
          Post => (if N = 1 then Prime_Bigomega'Result = 0
                   elsif N = 0 then Prime_Bigomega'Result = 1);
end Math_Prime_Util.Big.Factor;
