--  Unbounded counterparts of Int arithmetic; PP.pm supplies signed semantics.
package Math_Prime_Util.Big.Arith with SPARK_Mode => Off is
   --  Bezout coefficients: A*X + B*Y = D, with D nonnegative.
   type Bezout_Result is record
      D, X, Y : BI.Big_Integer;
   end record;

   --  Greatest common divisor of signed integers; Gcd (0, 0) = 0.
   function Gcd (A, B : BI.Big_Integer) return BI.Big_Integer
     with Post => Gcd'Result >= 0 and then
       (if Gcd'Result = 0 then A = 0 and then B = 0
        else A mod Gcd'Result = 0 and then B mod Gcd'Result = 0);
   --  Nonnegative least common multiple; zero if either input is zero.
   function Lcm (A, B : BI.Big_Integer) return BI.Big_Integer
     with Post => Lcm'Result >= 0 and then
       (if A = 0 or else B = 0 then Lcm'Result = 0
        else Lcm'Result * Gcd (A, B) = abs (A * B));
   --  Extended Euclid, including signed and zero inputs; no errors.
   function Gcdext (A, B : BI.Big_Integer) return Bezout_Result
     with Post => Gcdext'Result.D = Gcd (A, B) and then
       A * Gcdext'Result.X + B * Gcdext'Result.Y = Gcdext'Result.D;

   --  (A+B) modulo |N|; undefined when N is zero; no errors.
   function Addmod (A, B, N : BI.Big_Integer) return Optional_Big
     with Post => Addmod'Result.Defined = (N /= 0) and then
       (if Addmod'Result.Defined then
          Addmod'Result.Value >= 0 and then Addmod'Result.Value < abs N);
   --  A*B modulo |N|; undefined when N is zero; no errors.
   function Mulmod (A, B, N : BI.Big_Integer) return Optional_Big
     with Post => Mulmod'Result.Defined = (N /= 0) and then
       (if Mulmod'Result.Defined then
          Mulmod'Result.Value >= 0 and then Mulmod'Result.Value < abs N);
   --  A**K modulo |N|. Negative K uses the inverse; 0**0 = 1.
   --  Undefined for N = 0 or a missing inverse; modulus one returns zero.
   function Powmod (A, K, N : BI.Big_Integer) return Optional_Big
     with Post => (if Powmod'Result.Defined then
       N /= 0 and then Powmod'Result.Value >= 0
       and then Powmod'Result.Value < abs N);
   --  Inverse of A modulo |N|; undefined for zero N or nonunit A.
   --  Modulus one returns zero, including for A = 0; no errors.
   function Invmod (A, N : BI.Big_Integer) return Optional_Big
     with Post => (if Invmod'Result.Defined then
       N /= 0 and then Invmod'Result.Value >= 0
       and then Invmod'Result.Value < abs N
       and then (A * Invmod'Result.Value) mod abs N = 1 mod abs N);
   --  A times inverse B modulo |N|; same undefined cases as Invmod.
   function Divmod (A, B, N : BI.Big_Integer) return Optional_Big
     with Post => (if Divmod'Result.Defined then
       N /= 0 and then Divmod'Result.Value >= 0
       and then Divmod'Result.Value < abs N);

   --  Jacobi symbol (A/B); B must be positive and odd (contract error).
   function Jacobi (A, B : BI.Big_Integer) return Integer
     with Pre => B > 0 and then B mod 2 = 1,
          Post => Jacobi'Result in -1 .. 1;
   --  Kronecker symbol (A/B), including zero, negative and even B.
   function Kronecker (A, B : BI.Big_Integer) return Integer
     with Post => Kronecker'Result in -1 .. 1;
end Math_Prime_Util.Big.Arith;
