with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Vec;
--  Unbounded Lucas and modular pseudoprime tests, after PP.pm and
--  reference/mpu/primality.c, lucas_seq.c. Native counterparts live in
--  Math_Prime_Util.Primality and Math_Prime_Util.Lucas. Negative N is not
--  prime; bases are validated by the preconditions, as the native tier does.
package Math_Prime_Util.Big.Primality with SPARK_Mode => Off is
   --  0 composite, 1 probable prime, 2 prime (as the native tier: proven for
   --  inputs below 2**64, where BPSW has no known counterexample).
   subtype Prime_Result is Math_Prime_Util.Primality.Prime_Result;
   use type Prime_Result;
   --  Residues U_K, V_K and Q**K, each modulo N.
   type Sequence_Result is record
      U, V, Qk : BI.Big_Integer;
   end record;
   --  Every base is at least two; used by the base-list preconditions.
   function Valid_Bases (Bases : Int_Vector) return Boolean is
     (for all Base of Bases => Base >= 2);
   --  Default base list, which means base two.
   Default_Bases : constant Int_Vector :=
     Math_Prime_Util.Vec.Int_Vectors.Empty_Vector;
   --  lucas_seq.c: lucas_seq. Lucas U, V and Q**K modulo N for any integer
   --  P and Q (PP.pm lucas_sequence); N = 1 gives zeros. N must be
   --  positive and K nonnegative (contract error otherwise).
   function Lucas_Sequence (N, P, Q, K : BI.Big_Integer) return Sequence_Result
     with Pre => N > 0 and then K >= 0,
          Post => Lucas_Sequence'Result.U >= 0
            and then Lucas_Sequence'Result.U < N
            and then Lucas_Sequence'Result.V >= 0
            and then Lucas_Sequence'Result.V < N
            and then Lucas_Sequence'Result.Qk >= 0
            and then Lucas_Sequence'Result.Qk < N;
   --  primality.c: is_lucas_pseudoprime (Selfridge parameters).
   --  Negative N and N below two give False; no errors.
   function Is_Lucas_Pseudoprime (N : BI.Big_Integer) return Boolean;
   --  primality.c: is_lucas_pseudoprime (strong variant).
   function Is_Strong_Lucas_Pseudoprime (N : BI.Big_Integer) return Boolean;
   --  primality.c: is_lucas_pseudoprime (extra strong variant).
   function Is_Extra_Strong_Lucas_Pseudoprime
     (N : BI.Big_Integer) return Boolean;
   --  primality.c: is_almost_extra_strong_lucas_pseudoprime. The increment
   --  of the parameter search is in 1 .. 256 (contract error otherwise).
   function Is_Almost_Extra_Strong_Lucas_Pseudoprime
     (N : BI.Big_Integer; Increment : BI.Big_Integer := 1) return Boolean
     with Pre => Increment >= 1 and then Increment <= 256;
   --  primality.c: is_pseudoprime. Fermat test to every base; an empty list
   --  means base two. Each base must be at least two (contract error).
   function Is_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
     with Pre => Valid_Bases (Bases);
   --  primality.c: is_strong_pseudoprime. Miller-Rabin to every base; an
   --  empty list means base two. Each base must be at least two.
   function Is_Strong_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
     with Pre => Valid_Bases (Bases);
   --  primality.c: is_euler_pseudoprime. Euler-Jacobi test to every base;
   --  an empty list means base two. Each base must be at least two.
   function Is_Euler_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
     with Pre => Valid_Bases (Bases);
   --  primality.c: is_euler_plumb_pseudoprime (base two and N mod 8).
   function Is_Euler_Plumb_Pseudoprime (N : BI.Big_Integer) return Boolean;
   --  PP.pm: _is_bpsw_prime. Miller-Rabin to base two, then the almost extra
   --  strong Lucas test up to 2**64 - 1 (result 2) or the extra strong test
   --  above it (result 1). Negative N and N below two give 0; no errors.
   function Is_BPSW_Prime (N : BI.Big_Integer) return Prime_Result
     with Post => (if N < 2 then Is_BPSW_Prime'Result = 0);
   --  PP.pm: is_prime. Trial division by the primes below 100, then BPSW;
   --  2 up to 2**64 - 1, 1 above it. Negative N and N below two give 0.
   function Is_Prime (N : BI.Big_Integer) return Prime_Result
     with Post => (if N < 2 then Is_Prime'Result = 0);
   --  PP.pm: is_prob_prime, which is the same function as is_prime.
   function Is_Prob_Prime (N : BI.Big_Integer) return Prime_Result
     with Post => (if N < 2 then Is_Prob_Prime'Result = 0);
   --  PP.pm: is_mersenne_prime. P is the exponent: True when 2**P - 1 is
   --  prime. The known exponents and the GIMPS bound come first, then the
   --  prime and safe-prime screens, then Lucas-Lehmer (as slow as the
   --  reference); an exponent beyond Natural raises Constraint_Error there.
   function Is_Mersenne_Prime (P : BI.Big_Integer) return Boolean
     with Post => (if P < 2 then not Is_Mersenne_Prime'Result);
   --  PP.pm: next_prime. The least prime above N, searched in windows that
   --  a small-prime wheel screens before BPSW. N must not be negative.
   function Next_Prime (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Next_Prime'Result > N and then Next_Prime'Result >= 2;
   --  PP.pm: prev_prime. The greatest prime below N; undefined (MPU undef)
   --  for N of two or less. N must not be negative.
   function Prev_Prime (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => (if N <= 2 then not Prev_Prime'Result.Defined
                   else Prev_Prime'Result.Defined
                     and then Prev_Prime'Result.Value < N);
   --  Frobenius parameters P and Q are valid when the discriminant
   --  P**2 - 4*Q is negative or not a perfect square.
   function Valid_Frobenius (P, Q : BI.Big_Integer) return Boolean is
     (P * P - 4 * Q < 0
      or else not Math_Prime_Util.Big.Arith.Is_Square (P * P - 4 * Q));
   --  PP.pm: is_chen_prime. N is prime and N + 2 is prime or a semiprime.
   --  Negative N and N below two give False. The semiprime test finds a
   --  factor by trial division and Pollard rho, so it is slow for a
   --  hard N + 2 with two large factors.
   function Is_Chen_Prime (N : BI.Big_Integer) return Boolean;
   --  PP.pm: is_delicate_prime. N is prime and no change of one digit in
   --  the given base (leading zeros allowed) gives a prime. The base is in
   --  2 .. 2**32 - 1 (contract error otherwise), as in the reference.
   --  Negative N and N below two give False; no errors.
   function Is_Delicate_Prime
     (N : BI.Big_Integer; Base : BI.Big_Integer := 10) return Boolean
     with Pre => Base >= 2 and then Base <= 4_294_967_295;
   --  PP.pm: is_safe_prime. N and (N - 1) / 2 are both prime. Negative N
   --  gives False; no errors.
   function Is_Safe_Prime (N : BI.Big_Integer) return Boolean;
   --  PP.pm: is_gaussian_prime. Tests A + B*i with the signs ignored: 0
   --  composite, 1 probable prime, 2 prime (the Is_Prime classification of
   --  the norm or of the single nonzero part). No errors.
   function Is_Gaussian_Prime (A, B : BI.Big_Integer) return Prime_Result;
   --  primality.c: is_perrin_pseudoprime, calc_perrin_sig; PP.pm:
   --  is_perrin_pseudoprime. Restricted is in 0 .. 3 (contract error
   --  otherwise): 0 plain, 1 and 2 restricted, 3 also odd and not a
   --  multiple of 23 beyond the case N = 23.
   function Is_Perrin_Pseudoprime
     (N : BI.Big_Integer; Restricted : BI.Big_Integer := 0) return Boolean
     with Pre => Restricted >= 0 and then Restricted <= 3;
   --  PP.pm: is_frobenius_pseudoprime (one argument). Searches the
   --  parameters P and Q = 2 as the reference does.
   function Is_Frobenius_Pseudoprime (N : BI.Big_Integer) return Boolean;
   --  PP.pm: is_frobenius_pseudoprime (three arguments). A square
   --  discriminant P**2 - 4*Q is a contract error.
   function Is_Frobenius_Pseudoprime
     (N, P, Q : BI.Big_Integer) return Boolean
     with Pre => Valid_Frobenius (P, Q);
   --  PP.pm: is_frobenius_khashin_pseudoprime.
   function Is_Frobenius_Khashin_Pseudoprime
     (N : BI.Big_Integer) return Boolean;
   --  PP.pm: is_frobenius_underwood_pseudoprime. A parameter search that
   --  passes 999,999 raises Math_Prime_Util.Errors.Lucas_Parameter_Exceeded.
   function Is_Frobenius_Underwood_Pseudoprime
     (N : BI.Big_Integer) return Boolean;
end Math_Prime_Util.Big.Primality;
