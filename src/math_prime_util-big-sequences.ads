--  Unbounded integer sequences after lucas_seq.c, util.c and PP.pm and the
--  native Math_Prime_Util.Lucas, Combinat and Vec packages: Lucas U and V
--  sequences, Fibonacci and Lucas numbers, the primorials, the least common
--  multiple of consecutive integers, power sums, the floor sum and the
--  Frobenius number. Big_Integers only, no external library.
--  Work grows with the size of the result, so the arguments that set the
--  length of a sequence are bounded (Max_Index, Max_Power, Max_Count,
--  Max_Base) and a larger argument violates the Pre contract. An MPU croak
--  is a failed Pre contract here; MPU undef is an undefined Optional_Big.
package Math_Prime_Util.Big.Sequences with SPARK_Mode => Off is
   --  Largest index of Fibonacci, Lucas_Number and of a Lucas sequence whose
   --  terms grow; a bounded sequence (see Bounded) may have any index.
   Max_Index : constant := 2 ** 16;
   --  Largest exponent of Powersum.
   Max_Power : constant := 2 ** 8;
   --  Largest argument of Primorial, Pn_Primorial and Consecutive_Integer_Lcm.
   Max_Count : constant := 2 ** 16;
   --  Largest smallest element of a Frobenius set of three or more numbers.
   Max_Base : constant := 2 ** 16;
   --  True when every term of the Lucas sequences of P and Q has an absolute
   --  value of at most two, so that any index is cheap: P in -1 .. 1 and
   --  Q in 0 .. 1.
   function Bounded (P, Q : BI.Big_Integer) return Boolean is
     (P >= -1 and then P <= 1 and then Q >= 0 and then Q <= 1);
   --  True when Lucasu, Lucasv and Lucasuv of P, Q and K are supported.
   function Lucas_Supported (P, Q, K : BI.Big_Integer) return Boolean is
     (K >= 0 and then (K <= Max_Index or else Bounded (P, Q)));
   --  The pair U (K) and V (K) of a Lucas sequence.
   type Uv_Pair is record
      U : BI.Big_Integer;
      V : BI.Big_Integer;
   end record;
   --  lucas_seq.c: lucasu. U (0) = 0, U (1) = 1,
   --  U (K) = P * U (K - 1) - Q * U (K - 2).
   function Lucasu (P, Q, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => Lucas_Supported (P, Q, K),
          Post => (if K = 0 then Lucasu'Result = 0);
   --  lucas_seq.c: lucasv. V (0) = 2, V (1) = P,
   --  V (K) = P * V (K - 1) - Q * V (K - 2).
   function Lucasv (P, Q, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => Lucas_Supported (P, Q, K),
          Post => (if K = 0 then Lucasv'Result = 2);
   --  lucas_seq.c: lucasuv. Both terms in one pass.
   function Lucasuv (P, Q, K : BI.Big_Integer) return Uv_Pair
     with Pre => Lucas_Supported (P, Q, K),
          Post => (if K = 0 then Lucasuv'Result.U = 0
                   and then Lucasuv'Result.V = 2);
   --  PP.pm: fibonacci. F (0) = 0, F (1) = 1; K at most Max_Index.
   function Fibonacci (K : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then K <= Max_Index,
          Post => (if K <= 1 then Fibonacci'Result = K);
   --  PP.pm: lucas_number. L (0) = 2, L (1) = 1; K at most Max_Index.
   function Lucas_Number (K : BI.Big_Integer) return BI.Big_Integer
     with Pre => K >= 0 and then K <= Max_Index,
          Post => Lucas_Number'Result >= 1;
   --  util.c: primorial. Product of the primes not above N; one for N < 2.
   function Primorial (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Count,
          Post => Primorial'Result >= 1;
   --  util.c: pn_primorial. Product of the first N primes; one for N = 0.
   function Pn_Primorial (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Count,
          Post => Pn_Primorial'Result >= 1;
   --  PP.pm: consecutive_integer_lcm. Least common multiple of 1 .. N; one
   --  for N = 0.
   function Consecutive_Integer_Lcm (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then N <= Max_Count,
          Post => Consecutive_Integer_Lcm'Result >= 1;
   --  PP.pm: powersum. The sum of I ** K for I in 1 .. N; N for K = 0.
   function Powersum (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K >= 0 and then K <= Max_Power,
          Post => Powersum'Result >= 0;
   --  util.c: floor_sum. The sum of floor ((A * I + B) / M) for I in
   --  0 .. N - 1. M = 0 and a negative argument are croaks.
   function Floor_Sum (N, M, A, B : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then M > 0 and then A >= 0 and then B >= 0,
          Post => Floor_Sum'Result >= 0;
   --  PP.pm: frobenius_number. Largest integer that is not a sum of the
   --  given positive numbers. Undefined for an empty set and when the
   --  smallest element is above one with fewer than two elements; minus one
   --  when the smallest element is one. A set with a gcd above one, and a set
   --  of three or more elements with a smallest element above Max_Base,
   --  raise Constraint_Error.
   function Frobenius_Valid (Items : Int_Vector) return Boolean is
     (for all I in Items.First_Index .. Items.Last_Index =>
        Items.Element (I) >= 1);
   --  Largest non-representable sum; see bounds and errors above.
   function Frobenius_Number (Items : Int_Vector) return Optional_Big
     with Pre => Frobenius_Valid (Items);
end Math_Prime_Util.Big.Sequences;
