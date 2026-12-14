--  Unbounded integer predicates, after PP.pm and the native counterparts
--  in Math_Prime_Util.Factor, Factor.Classes, Families, Powers, Modular
--  and Arith.Totients. Prime factoring goes through Math_Prime_Util.Big.
--  Factor and primality through Math_Prime_Util.Big.Primality; the helpers
--  stay private to the body. Big_Integers only, no external library.
--  Argument order follows PP.pm: the index K comes first for
--  Is_Almost_Prime and Is_Omega_Prime, and last for the others. A Boolean
--  is the result unless MPU returns a count: Is_Prime_Power gives the
--  exponent, or zero.
package Math_Prime_Util.Big.Predicates with SPARK_Mode => Off is
   --  PP.pm: is_almost_prime. N has exactly K prime factors counted with
   --  multiplicity. False for N of zero or less; only one qualifies for K
   --  of zero.
   function Is_Almost_Prime (K, N : BI.Big_Integer) return Boolean
     with Pre => K >= 0,
          Post => (if N <= 0 then not Is_Almost_Prime'Result);
   --  PP.pm: is_cyclic. True when gcd (N, phi (N)) is one; zero and
   --  negative numbers are False.
   function Is_Cyclic (N : BI.Big_Integer) return Boolean
     with Post => (if N <= 0 then not Is_Cyclic'Result);
   --  PP.pm: is_fundamental. N is a fundamental discriminant; the sign of
   --  N is honoured, zero is False.
   function Is_Fundamental (N : BI.Big_Integer) return Boolean
     with Post => (if N = 0 then not Is_Fundamental'Result);
   --  PP.pm: is_omega_prime. N has exactly K distinct prime factors. False
   --  for N of zero or less; only one qualifies for K of zero.
   function Is_Omega_Prime (K, N : BI.Big_Integer) return Boolean
     with Pre => K >= 0,
          Post => (if N <= 0 then not Is_Omega_Prime'Result);
   --  PP.pm: is_perfect_number. The sum of the proper divisors is N. Odd
   --  numbers are False: the reference answers False below 2200 digits,
   --  which is every value a Big_Integer can hold.
   function Is_Perfect_Number (N : BI.Big_Integer) return Boolean
     with Post => (if N <= 0 then not Is_Perfect_Number'Result);
   --  PP.pm: is_perfect_power. N is an exact power with exponent two or
   --  more; zero and one count, minus one counts, and a negative N
   --  needs an odd exponent that is not a power of two.
   function Is_Perfect_Power (N : BI.Big_Integer) return Boolean
     with Post => (if N = 0 or else N = 1 then Is_Perfect_Power'Result);
   --  PP.pm: is_powerfree. No prime exponent of the magnitude of N reaches
   --  K (default two). K below two accepts only one; N of zero is False.
   function Is_Powerfree
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean
     with Pre => K >= 0,
          Post => (if N = 0 then not Is_Powerfree'Result);
   --  PP.pm: is_powerful. Every prime exponent of N reaches K (default
   --  two). Only one qualifies among N of one or less.
   function Is_Powerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean
     with Pre => K >= 0,
          Post => (if N <= 1 then Is_Powerful'Result = (N = 1));
   --  PP.pm: is_practical. Every integer up to N is a sum of distinct
   --  divisors of N. Includes one, excludes zero and negative numbers.
   function Is_Practical (N : BI.Big_Integer) return Boolean
     with Post => (if N <= 0 then not Is_Practical'Result);
   --  PP.pm: is_prime_power. The exponent E when N is P**E for a prime P
   --  (one for a prime), otherwise zero.
   function Is_Prime_Power (N : BI.Big_Integer) return Natural
     with Post => (if N <= 1 then Is_Prime_Power'Result = 0);
   --  PP.pm: is_rough. No prime factor of the magnitude of N is below K.
   --  One always qualifies; zero qualifies only for K of zero.
   function Is_Rough (N, K : BI.Big_Integer) return Boolean
     with Pre => K >= 0,
          Post => (if N = 1 then Is_Rough'Result);
   --  PP.pm: is_semiprime. N is a product of exactly two primes; False
   --  for N below four.
   function Is_Semiprime (N : BI.Big_Integer) return Boolean
     with Post => (if N < 4 then not Is_Semiprime'Result);
   --  PP.pm: is_smooth. No prime factor of the magnitude of N exceeds K.
   --  Zero and one always qualify.
   function Is_Smooth (N, K : BI.Big_Integer) return Boolean
     with Pre => K >= 0,
          Post => (if N = 0 or else N = 1 then Is_Smooth'Result);
   --  PP.pm: is_sum_of_squares. The magnitude of N is a sum of K squares
   --  (default two). Only zero is a sum of zero squares; K above three
   --  always holds.
   function Is_Sum_Of_Squares
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Boolean
     with Pre => K >= 0,
          Post => (if K > 3 then Is_Sum_Of_Squares'Result);
   --  PP.pm: is_totient. N is a value of Euler's phi; zero and negative
   --  numbers are False.
   function Is_Totient (N : BI.Big_Integer) return Boolean
     with Post => (if N <= 0 then not Is_Totient'Result);
end Math_Prime_Util.Big.Predicates;
