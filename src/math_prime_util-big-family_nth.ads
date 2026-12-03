with Math_Prime_Util.Vec;
--  Unbounded nth values of the almost prime, omega prime and powerful
--  families, after PP.pm (nth_almost_prime, nth_omega_prime, nth_powerful,
--  powerful_numbers) with the C sources almost_primes.c, omega_primes.c and
--  powerful.c in the native packages.
--  A value that fits U64 comes from the native packages (Families, Powers).
--  A value above U64 is built with Big_Integers only: the almost and omega
--  primes from the reductions of almost_primes.c (the first K-almost primes
--  carry a power of two) and a search for the least integer whose count of
--  Big.Family_Counts (native below 2**64) reaches the index, the powerful
--  numbers from the nested root loops of powerful.c with their stated
--  bounds (a powerful value past them raises Constraint_Error). A failed
--  contract raises Assertion_Error (Constraint_Error with checks off).
--  Optional_Big is undefined where MPU returns undef: an index of zero, and
--  K of zero with an index above one; for the almost and omega primes also
--  where the value needs a prime count above 2**64 - 1. The time of such a
--  count grows with the size of its prime count arguments. No external
--  big-number library.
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
   --  True when powerful_numbers can list Low .. High for K: the range is
   --  empty, K is above the base-2 logarithm of High, or the roots fit.
   function Powerful_Range_Supported (Low, High, K : BI.Big_Integer)
      return Boolean
     with Pre => Low >= 0 and then High >= 0 and then K >= 0;
   --  PP.pm: nth_almost_prime. The N-th integer with exactly K prime
   --  factors, counted with multiplicity; the index is one based. The
   --  value 2**K at index one; undefined for N of zero, and for K of zero
   --  with N above one. A value above U64 that does not reduce through
   --  the powers of two (almost_primes.c) to a native value is the least
   --  X above 2**64 - 1 (and 2**K - 1) whose count reaches N: the count
   --  is twice the (K - 1)-almost primes to X / 2 plus the odd ones, to
   --  the native count once X fits U64. Undefined where the odd part
   --  needs a prime count above 2**64 - 1 (X / 3**(K - 1) above it), and
   --  for K of one at an index past the nth prime of Big.Counts.
   function Nth_Almost_Prime (K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0 and then N >= 0 and then K <= 2 ** 31 - 1,
          Post => (if N = 0 then not Nth_Almost_Prime'Result.Defined);
   --  PP.pm: nth_omega_prime. The N-th integer with exactly K distinct
   --  prime factors; the index is one based. The primorial of K at index
   --  one; undefined for N of zero, and for K of zero with N above one.
   --  A value above U64 is the least X at or above the primorial and
   --  2**64 whose count (the recursion of PP.pm, native below 2**64)
   --  reaches N. Undefined where that count needs a prime count above
   --  2**64 - 1 (X over the primorial of K - 1 above it), so for K of one
   --  past the native prime powers.
   function Nth_Omega_Prime (K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0 and then N >= 0 and then K <= 2 ** 31 - 1,
          Post => (if N = 0 then not Nth_Omega_Prime'Result.Defined);
   --  PP.pm: nth_powerful. The N-th K-powerful integer (every prime
   --  exponent reaches K, default two); undefined for N of zero. K of one
   --  or less, and N of one, return N. K is at most Powerful_K_Limit. Above
   --  U64 the value is found from an estimate of the count (it grows as
   --  X**(1/K)), one to a few exact counts past 2**64 - 1, and listed
   --  windows; there is no limit on the index past the native count.
   --  Constraint_Error is raised when the window that holds the value is
   --  not supported by Powerful_Range_Supported, and at once when N is
   --  above a proved bound of the count of the whole supported range.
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
