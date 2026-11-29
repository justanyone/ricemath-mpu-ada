--  Unbounded prime counts, bounds, estimates, the nth prime and polygonal
--  numbers, after PP.pm (is_polygonal, nth_prime*, prime_count_*), with
--  prime_counts.c and lmo.c for the native range.
--  Arguments that fit U64 (and nth-prime indices up to Nth_Prime_Limit) go
--  to Math_Prime_Util.Count, the native result. Larger arguments follow the
--  PP.pm Math::BigFloat formulas, with the 40-digit accuracy of that code,
--  using private fixed-point arithmetic (Big.Fixed, scale 10**-100).
--  Precision rule: Prime_Count_Approx asks for 2 + (digits of X)
--  significant digits, as PP.pm does; where that accuracy and 10 guard
--  digits pass 100 decimal places (X from about 10**84 up), the li series
--  of Big.Fixed works at that accuracy plus the guard digits.
--  Optional_Big results are undefined where MPU returns undef (index 0).
--  A contract failure (negative argument, k below 3, index beyond the
--  chain limit) raises Assertion_Error, or Constraint_Error without checks.
package Math_Prime_Util.Big.Counts with SPARK_Mode => Off is
   --  Largest nth_prime index above the 64-bit prime range that is found
   --  by walking next_prime from the largest 64-bit prime (the source of
   --  the fixture rows); PP.pm sieves and does not return beyond it.
   Nth_Prime_Chain_Limit : constant := 10_000;
   --  PP.pm: is_polygonal. True when N is the r-th K-gonal number; N below
   --  zero gives False, 0 and 1 give True. K must be at least 3.
   function Is_Polygonal (N, K : BI.Big_Integer) return Boolean
     with Pre => K >= 3;
   --  PP.pm: is_polygonal with index. Root is the nonnegative index on
   --  success, zero on failure. K below three violates the contract.
   function Is_Polygonal
     (N, K : BI.Big_Integer; Root : out BI.Big_Integer) return Boolean
     with Pre => K >= 3,
          Post => Root >= 0 and then
            (if Is_Polygonal'Result then
               ((K - 2) * Root * Root - (K - 4) * Root) / 2 = N
             else Root = 0);
   --  PP.pm: nth_prime. Undefined for N = 0. Indices above the native
   --  limit walk next_prime and must be within Nth_Prime_Chain_Limit of it.
   function Nth_Prime (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0
       and then N <= Value ("425656284035217743")
                     + Nth_Prime_Chain_Limit,
          Post => Nth_Prime'Result.Defined = (N /= 0);
   --  PP.pm: nth_prime_approx. Undefined for N = 0.
   function Nth_Prime_Approx (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Approx'Result.Defined = (N /= 0);
   --  PP.pm: nth_prime_lower (Axler 2017). Undefined for N = 0.
   function Nth_Prime_Lower (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Lower'Result.Defined = (N /= 0);
   --  PP.pm: nth_prime_upper (Axler 2017). Undefined for N = 0.
   function Nth_Prime_Upper (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Nth_Prime_Upper'Result.Defined = (N /= 0);
   --  PP.pm: prime_count_approx (sum of li of integer roots).
   function Prime_Count_Approx (X : BI.Big_Integer) return BI.Big_Integer
     with Pre => X >= 0, Post => Prime_Count_Approx'Result >= 0;
   --  PP.pm: prime_count_lower.
   function Prime_Count_Lower (X : BI.Big_Integer) return BI.Big_Integer
     with Pre => X >= 0, Post => Prime_Count_Lower'Result >= 0;
   --  PP.pm: prime_count_upper.
   function Prime_Count_Upper (X : BI.Big_Integer) return BI.Big_Integer
     with Pre => X >= 0, Post => Prime_Count_Upper'Result >= 0;
end Math_Prime_Util.Big.Counts;
