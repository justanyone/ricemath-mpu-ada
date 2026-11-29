with Math_Prime_Util.Vec;
--  Unbounded nth values of the almost prime, omega prime and powerful
--  families, after PP.pm (nth_almost_prime, nth_omega_prime, nth_powerful,
--  powerful_numbers) with the C sources almost_primes.c, omega_primes.c and
--  powerful.c in the native packages.
--  A value that fits U64 comes from the native packages (Families, Powers).
--  A value above U64 is built with Big_Integers only, from the reductions of
--  almost_primes.c (the first K-almost primes carry a power of two), the
--  prime-by-prime walk of omega_primes.c, and the nested root loops of
--  powerful.c, and each of them states its bound. A value that no stated
--  algorithm can reach within its bound raises Constraint_Error; a failed
--  contract raises Assertion_Error (Constraint_Error with checks off).
--  Optional_Big is undefined where MPU returns undef: an index of zero, and
--  K of zero with an index above one. No external big-number library.
--  The argument order follows PP.pm and the fixture rows: the order K, N
--  for the almost and omega primes, the index N and then K for nth_powerful,
--  and Low, High, K for powerful_numbers.
package Math_Prime_Util.Big.Family_Nth with SPARK_Mode => Off is
   --  Largest K of the powerful functions that build a value above U64.
   Powerful_K_Limit : constant := 1_024;
   --  Largest root High**(1/(K+1)) of a powerful range above U64: a table
   --  of that size is sieved, and the root High**(1/(2*K-1)) walked.
   Powerful_Root_Limit : constant := 12_000_000;
   --  Widest list that powerful_numbers makes for K of one or less.
   Powerful_List_Limit : constant := 1_000_000;
   --  Most nodes of the omega prime walk above U64 (PP.pm has no bound).
   Omega_Node_Limit : constant := 4_000_000;
   --  True when powerful_numbers can list Low .. High for K: the range is
   --  empty, K is above the base-2 logarithm of High, or the roots fit.
   function Powerful_Range_Supported (Low, High, K : BI.Big_Integer)
      return Boolean
     with Pre => Low >= 0 and then High >= 0 and then K >= 0;
   --  PP.pm: nth_almost_prime. The N-th integer with exactly K prime
   --  factors, counted with multiplicity; the index is one based. The
   --  value 2**K at index one; undefined for N of zero, and for K of zero
   --  with N above one. A value above U64 must reduce through the
   --  powers of two (almost_primes.c) to a native value, else
   --  Constraint_Error.
   function Nth_Almost_Prime (K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0 and then N >= 0,
          Post => (if N = 0 then not Nth_Almost_Prime'Result.Defined);
   --  PP.pm: nth_omega_prime. The N-th integer with exactly K distinct
   --  prime factors; the index is one based. The primorial of K at index
   --  one; undefined for N of zero, and for K of zero with N above one.
   --  A value above U64 is found by walking the primes below the bound,
   --  for an index of at most one million and within Omega_Node_Limit
   --  nodes, else Constraint_Error.
   function Nth_Omega_Prime (K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0 and then N >= 0,
          Post => (if N = 0 then not Nth_Omega_Prime'Result.Defined);
   --  PP.pm: nth_powerful. The N-th K-powerful integer (every prime
   --  exponent reaches K, default two); undefined for N of zero. K of one
   --  or less, and N of one, return N. K is at most Powerful_K_Limit and a
   --  value above U64 must be within Powerful_Range_Supported.
   function Nth_Powerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Optional_Big
     with Pre => N >= 0 and then K >= 0 and then K <= Powerful_K_Limit,
          Post => Nth_Powerful'Result.Defined = (N /= 0);
   --  PP.pm: powerful_numbers. Sorted K-powerful integers in Low .. High
   --  (inclusive, default K two, values below one are skipped); an empty
   --  list where High is below Low. For K of one or less every integer in
   --  the range is listed, so the range holds fewer than
   --  Powerful_List_Limit of them.
   function Powerful_Numbers
     (Low, High : BI.Big_Integer; K : BI.Big_Integer := 2)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => Low >= 0 and then High >= 0 and then K >= 0
                 and then Powerful_Range_Supported (Low, High, K);
   --  The same for High alone: the range from one, K of two.
   function Powerful_Numbers (High : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector
     with Pre => High >= 0 and then Powerful_Range_Supported (1, High, 2);
end Math_Prime_Util.Big.Family_Nth;
