with Math_Prime_Util.Vec;
--  Unbounded arithmetic functions, after PP.pm and the native counterparts
--  in Math_Prime_Util.Arith and Math_Prime_Util.Arith.Totients. Prime
--  factoring goes through Math_Prime_Util.Big.Factor; the modular helpers
--  stay private to the body. Big_Integers only, no external library.
--  MPU undef is an undefined Removal or Optional_Big, or an empty list
--  where the native tier returns a list.
package Math_Prime_Util.Big.Functions with SPARK_Mode => Off is
   --  Result of the Liouville function: never zero.
   subtype Liouville_Value is Integer range -1 .. 1
     with Static_Predicate => Liouville_Value /= 0;
   --  Remaining cofactor and the number of divisions of a removal.
   type Removal (Defined : Boolean := False) is record
      case Defined is
         when True =>
            Remaining : BI.Big_Integer;
            Count : Natural;
         when False =>
            null;
      end case;
   end record;
   --  PP.pm: abundance. Sum of the proper divisors minus N; zero for N of
   --  zero, minus one for N of one.
   function Abundance (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Abundance'Result >= -N;
   --  PP.pm: aliquot_sum. Sum of the proper divisors of N; zero for N of
   --  zero or one.
   function Aliquot_Sum (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Aliquot_Sum'Result >= 0
            and then (if N <= 1 then Aliquot_Sum'Result = 0);
   --  PP.pm: crootint. Ceiling of the K-th root of N; zero for N of zero.
   function Crootint (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K > 0,
          Post => Crootint'Result >= 0 and then Crootint'Result <= N + 1;
   --  PP.pm: dedekind_psi. N times the product of one plus the inverse of
   --  each prime factor; zero for N of zero or less.
   function Dedekind_Psi (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Dedekind_Psi'Result >= 0
       and then (if N <= 0 then Dedekind_Psi'Result = 0
                 else Dedekind_Psi'Result >= N);
   --  PP.pm: exp_mangoldt. The prime P when N is a power of P, otherwise
   --  one (also for N of zero or one).
   function Exp_Mangoldt (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Exp_Mangoldt'Result >= 1
            and then (if N > 1 then Exp_Mangoldt'Result <= N);
   --  PP.pm: inverse_totient. Ascending list of the M with phi (M) = N;
   --  empty for N of zero and when no such M exists.
   function Inverse_Totient (N : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => N >= 0,
          Post => (if N = 0 then Inverse_Totient'Result.Is_Empty);
   --  PP.pm: jordan_totient. The K-th Jordan totient of N; one for N of one
   --  and K of zero, otherwise zero when N is zero. K must fit a Natural.
   function Jordan_Totient (K, N : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then K <= 2 ** 31 - 1 and then N >= 0,
          Post => Jordan_Totient'Result >= 0;
   --  PP.pm: liouville. Minus one to the number of prime factors counted
   --  with multiplicity; minus one for N of zero.
   function Liouville (N : BI.Big_Integer) return Liouville_Value
     with Pre => N >= 0,
          Post => (if N = 0 then Liouville'Result = -1);
   --  PP.pm: powerfree_part. The largest divisor of N that is K-free; the
   --  sign of N is kept. Zero for N of zero and for K below two (but one
   --  for N of one). K defaults to two and must fit 32 bits.
   function Powerfree_Part
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return BI.Big_Integer
     with Pre => K >= 0 and then K <= 2 ** 32 - 1,
          Post => BI.Is_Valid (Powerfree_Part'Result);
   --  PP.pm: prime_signature. Exponents of the prime factorization in
   --  descending order; (1) for N of zero, two or three, empty for one.
   function Prime_Signature (N : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => N >= 0,
          Post => (if N = 1 then Prime_Signature'Result.Is_Empty
                   else not Prime_Signature'Result.Is_Empty);
   --  Util.pm: scalar prime_signature. Smallest integer with N's prime
   --  signature; zero for one, two for zero. N must be nonnegative.
   function Prime_Signature_Value (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Prime_Signature_Value'Result >= 0
            and then (if N = 1 then Prime_Signature_Value'Result = 0);
   --  PP.pm: ramanujan_sum. The Ramanujan sum c_K (N); zero when K or N is
   --  zero.
   function Ramanujan_Sum (K, N : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then N >= 0,
          Post => abs Ramanujan_Sum'Result <= K;
   --  PP.pm: remove_factors. N with every factor K divided out; the sign of
   --  N is kept. Undefined for N of zero. K must exceed one.
   function Remove_Factors (N, K : BI.Big_Integer) return Optional_Big
     with Pre => K > 1,
          Post => Remove_Factors'Result.Defined = (N /= 0);
   --  PP.pm: remove_factors_exp. As Remove_Factors, with the number of
   --  divisions. Undefined for N of zero. K must exceed one.
   function Remove_Factors_Exp (N, K : BI.Big_Integer) return Removal
     with Pre => K > 1,
          Post => Remove_Factors_Exp'Result.Defined = (N /= 0);
   --  PP.pm: sopf. Sum of the distinct prime factors; zero for N of zero
   --  or one.
   function Sopf (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Sopf'Result >= 0 and then Sopf'Result <= N;
   --  PP.pm: sopfr. Sum of the prime factors with multiplicity; zero for N
   --  of zero or one.
   function Sopfr (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Sopfr'Result >= 0 and then Sopfr'Result <= N;
   --  PP.pm: squarefree_kernel. Product of the distinct prime factors, with
   --  the sign of N; zero for N of zero.
   function Squarefree_Kernel (N : BI.Big_Integer) return BI.Big_Integer
     with Post => abs Squarefree_Kernel'Result <= abs N;
end Math_Prime_Util.Big.Functions;
