--  Unbounded counterparts of Int arithmetic; PP.pm supplies signed semantics.
package Math_Prime_Util.Big.Arith with SPARK_Mode => Off is
   --  Big_Integer exponentiation with the correct signed result at exponent 1.
   function Big_Power (X : BI.Big_Integer; Exponent : Natural)
      return BI.Big_Integer
     with Post =>
       (if Exponent = 0 then Big_Power'Result = 1
        elsif Exponent = 1 then Big_Power'Result = X);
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
        else Lcm'Result mod abs A = 0
          and then Lcm'Result mod abs B = 0
          and then Lcm'Result / abs A = abs B / Gcd (A, B));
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
   --  True when N is a perfect square; negative N gives False; no errors.
   function Is_Square (N : BI.Big_Integer) return Boolean;
   --  Floor of the square root; N must be nonnegative (contract error).
   function Sqrtint (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Sqrtint'Result >= 0
            and then Sqrtint'Result * Sqrtint'Result <= N
            and then (Sqrtint'Result + 1) * (Sqrtint'Result + 1) > N;
   --  Floor of the K-th root of N; N nonnegative and K positive (contract
   --  error otherwise). A root of zero is zero; K beyond the bits of N
   --  gives one.
   function Rootint (N, K : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0 and then K > 0,
          Post => Rootint'Result >= 0 and then Rootint'Result <= N
            and then (if N > 0 then Rootint'Result >= 1);
   --  Floor of the logarithm of N to base B; N positive and B above one
   --  (contract error otherwise). The result is zero exactly when N < B.
   function Logint (N, B : BI.Big_Integer) return Natural
     with Pre => N > 0 and then B > 1,
          Post => (Logint'Result = 0) = (N < B);
   --  Largest exponent E >= 2 with N an exact E-th power, or zero.
   --  Magnitudes up to 3 give zero; negative N allows only odd exponents.
   function Is_Power_Exp (N : BI.Big_Integer) return Natural
     with Post => Is_Power_Exp'Result /= 1;
   --  True when N is an exact K-th power (negative N needs odd K).
   --  Every N is a first power; K = 0 asks for any power, as Is_Power_Exp.
   function Is_Power (N : BI.Big_Integer; K : BI.Big_Integer) return Boolean
     with Pre => K >= 0;
   --  Count of times K divides N, using the absolute value of N.
   --  Undefined for N = 0; K must exceed one (contract error).
   function Valuation (N, K : BI.Big_Integer) return Optional_Big
     with Pre => K > 1,
          Post => Valuation'Result.Defined = (N /= 0) and then
            (if Valuation'Result.Defined then Valuation'Result.Value >= 0);
   --  N! for a native unsigned N; a larger or negative N is a contract error.
   function Factorial (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => Fits_U64 (N), Post => Factorial'Result >= 1;
   --  Binomial coefficient for signed N and K, zero outside the Pascal range
   --  and (-1)**K times C(K-N-1, K) for negative N. The index used for the
   --  product must fit U64, otherwise Constraint_Error is raised; the
   --  indices N and N - 1 are exempt, as in PP.pm.
   function Binomial (N, K : BI.Big_Integer) return BI.Big_Integer;
   --  Largest bit length that Powint returns. The standard big integer
   --  package of the project compiler stops at 6432 bits and raises
   --  Storage_Error beyond it, so a result of 6401 bits or more is undefined.
   Max_Power_Bits : constant := 6400;
   --  PP.pm: powint. A**K for signed A and a K of zero or more. A K of zero
   --  gives one, also for A = 0; a negative K is the MPU croak "exponent
   --  must be >= 0" (contract error). A negative A gives the sign (-1)**K.
   --  Zero, one and minus one are defined for every K. Undefined when
   --  abs (A)**K needs more than Max_Power_Bits bits.
   function Powint (A : BI.Big_Integer; K : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0,
          Post => (if K = 0 then
                     Powint'Result.Defined and then Powint'Result.Value = 1);
end Math_Prime_Util.Big.Arith;
