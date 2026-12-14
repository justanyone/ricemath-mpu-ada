with Ada.Text_IO;
--  Unbounded prime and number families over intervals, after PP.pm and the
--  native Math_Prime_Util.Families, Iter and Sieve packages: primes, twin
--  primes, prime powers, semiprimes, almost and omega primes, the interval
--  and cluster sieves, the neighbouring perfect and prime powers, the next
--  Chen prime, the minimal Goldbach pair and the printing of primes.
--  Intervals are walked in short segments: small primes cross out most
--  numbers and the survivors are checked with Big.Primality. Big_Integers
--  only, no external library.
--  Range functions take Low and High, both inclusive, or High alone; an
--  empty interval gives an empty vector. MPU returns a list, so a result
--  that is a list is an Int_Vector in ascending order. MPU undef is an
--  undefined Optional_Big. An MPU croak is a failed Pre contract here.
package Math_Prime_Util.Big.Families with SPARK_Mode => Off is

   --  PP.pm: sieve_prime_cluster. A cluster is a list of even, strictly
   --  increasing, non-negative offsets; a leading zero is allowed.
   function Valid_Cluster (Cluster : Int_Vector) return Boolean is
     (for all I in Cluster.First_Index .. Cluster.Last_Index =>
        Cluster (I) >= 0 and then Cluster (I) mod 2 = 0
        and then (I = Cluster.First_Index
                  or else Cluster (I) > Cluster (I - 1)));

   --  PP.pm: primes. Every prime in Low .. High.
   function Primes (Low, High : BI.Big_Integer) return Int_Vector
     with Pre => Low >= 0 and then High >= 0,
          Post => (for all P of Primes'Result => P >= Low and then P <= High);
   --  Primes in 0 .. High; High must be non-negative.
   function Primes (High : BI.Big_Integer) return Int_Vector
     with Pre => High >= 0,
          Post => (for all P of Primes'Result => P <= High);

   --  PP.pm: twin_primes. The smaller member P of each twin pair with P in
   --  Low .. High; P + 2 may lie above High.
   function Twin_Primes (Low, High : BI.Big_Integer) return Int_Vector
     with Pre => Low >= 0 and then High >= 0,
          Post => (for all P of Twin_Primes'Result =>
                     P >= Low and then P <= High);
   --  Smaller twin-pair members in 0 .. High; High must be non-negative.
   function Twin_Primes (High : BI.Big_Integer) return Int_Vector
     with Pre => High >= 0,
          Post => (for all P of Twin_Primes'Result => P <= High);

   --  PP.pm: prime_powers. Every P ** E with P prime and E >= 1 in the
   --  interval, so every prime is included.
   function Prime_Powers (Low, High : BI.Big_Integer) return Int_Vector
     with Pre => Low >= 0 and then High >= 0,
          Post => (for all P of Prime_Powers'Result =>
                     P >= Low and then P <= High);
   --  Prime powers in 0 .. High; High must be non-negative.
   function Prime_Powers (High : BI.Big_Integer) return Int_Vector
     with Pre => High >= 0,
          Post => (for all P of Prime_Powers'Result => P <= High);

   --  PP.pm: semi_primes. Products of two primes in the interval; the
   --  smallest is four.
   function Semi_Primes (Low, High : BI.Big_Integer) return Int_Vector
     with Pre => Low >= 0 and then High >= 0,
          Post => (for all P of Semi_Primes'Result =>
                     P >= Low and then P <= High);
   --  Products of two primes in 0 .. High; High must be non-negative.
   function Semi_Primes (High : BI.Big_Integer) return Int_Vector
     with Pre => High >= 0,
          Post => (for all P of Semi_Primes'Result => P <= High);

   --  PP.pm: almost_primes. Numbers with exactly K prime factors counted
   --  with multiplicity; K = 0 gives only one.
   function Almost_Primes (K, Low, High : BI.Big_Integer) return Int_Vector
     with Pre => K >= 0 and then Low >= 0 and then High >= 0,
          Post => (for all P of Almost_Primes'Result =>
                     P >= Low and then P <= High);
   --  Integers in 0 .. High with K factors; K and High must be non-negative.
   function Almost_Primes (K, High : BI.Big_Integer) return Int_Vector
     with Pre => K >= 0 and then High >= 0,
          Post => (for all P of Almost_Primes'Result => P <= High);

   --  PP.pm: omega_primes. Numbers with exactly K distinct prime factors;
   --  K = 0 gives only one and K = 1 gives the prime powers.
   function Omega_Primes (K, Low, High : BI.Big_Integer) return Int_Vector
     with Pre => K >= 0 and then Low >= 0 and then High >= 0,
          Post => (for all P of Omega_Primes'Result =>
                     P >= Low and then P <= High);
   --  Integers in 0 .. High with K distinct prime factors; non-negative
   --  inputs.
   function Omega_Primes (K, High : BI.Big_Integer) return Int_Vector
     with Pre => K >= 0 and then High >= 0,
          Post => (for all P of Omega_Primes'Result => P <= High);

   --  PP.pm: sieve_range. Offsets from N of the numbers in N .. N + Width - 1
   --  that survive sieving by the primes up to Depth: depth below two keeps
   --  all of them, three and four cross out the even numbers and, from
   --  three, the multiples of three, and from five every number with a
   --  prime factor up to Depth other than itself is crossed out. The
   --  numbers two and three always appear when they are in the interval,
   --  and four when Depth is below two. Width and Depth must fit 64 bits,
   --  as in MPU, which croaks above that. A Depth above the square root of
   --  the last number only crosses out what a smaller depth does, so the
   --  sieve uses the primes up to the smaller of the two, taken from the
   --  native Math_Prime_Util.Sieve in chunks; no table grows with Depth.
   function Sieve_Range (N, Width, Depth : BI.Big_Integer) return Int_Vector
     with Pre => N >= 0 and then Width >= 0 and then Fits_U64 (Width)
                 and then Fits_U64 (Depth),
          Post => (for all Offset of Sieve_Range'Result =>
                     Offset >= 0 and then Offset < Width);

   --  PP.pm: sieve_prime_cluster. Every N in Low .. High such that N and
   --  N + C are prime for each offset C of the cluster. An empty cluster
   --  gives the primes. N + C may lie above High.
   function Sieve_Prime_Cluster
     (Low, High : BI.Big_Integer; Cluster : Int_Vector) return Int_Vector
     with Pre => Low >= 0 and then High >= 0 and then Valid_Cluster (Cluster),
          Post => (for all P of Sieve_Prime_Cluster'Result =>
                     P >= Low and then P <= High);

   --  PP.pm: next_perfect_power and prev_perfect_power. The nearest perfect
   --  power above or below N; the sign of N is honoured and the negative
   --  ones are the odd powers of negative numbers.
   function Next_Perfect_Power (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Next_Perfect_Power'Result > N;
   --  Nearest perfect power below N, including odd powers of negative bases.
   function Prev_Perfect_Power (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Prev_Perfect_Power'Result < N;

   --  PP.pm: next_prime_power and prev_prime_power. The nearest prime power
   --  above or below the magnitude of N; one is no prime power. Below the
   --  smallest, Prev_Prime_Power is undefined.
   function Next_Prime_Power (N : BI.Big_Integer) return BI.Big_Integer
     with Post => Next_Prime_Power'Result > abs N;
   --  Nearest prime power below abs N; undefined when abs N <= 2.
   function Prev_Prime_Power (N : BI.Big_Integer) return Optional_Big
     with Post => (if abs N <= 2 then not Prev_Prime_Power'Result.Defined
                   else Prev_Prime_Power'Result.Defined
                     and then Prev_Prime_Power'Result.Value < abs N);

   --  PP.pm: next_chen_prime. The smallest prime P above N such that P + 2
   --  is prime or a semiprime.
   function Next_Chen_Prime (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Next_Chen_Prime'Result > N;

   --  PP.pm: minimal_goldbach_pair. The smallest prime P such that N - P is
   --  prime too; undefined below four and when none exists.
   function Minimal_Goldbach_Pair (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => (if N < 4 then not Minimal_Goldbach_Pair'Result.Defined);

   --  PP.pm: print_primes, after the native Iter.Print_Primes. One decimal
   --  prime per line, in the interval Low .. High (reversed bounds write
   --  nothing). Text_IO exceptions propagate.
   procedure Print_Primes
     (Low, High : BI.Big_Integer;
      File : Ada.Text_IO.File_Type := Ada.Text_IO.Standard_Output)
     with Pre => Low >= 0 and then High >= 0;
   --  Print primes through High, one per line; Text_IO errors propagate.
   procedure Print_Primes
     (High : BI.Big_Integer;
      File : Ada.Text_IO.File_Type := Ada.Text_IO.Standard_Output)
     with Pre => High >= 0;

   --  The same output as a string: each prime is followed by a line feed.
   function Print_Primes_Text (Low, High : BI.Big_Integer) return String
     with Pre => Low >= 0 and then High >= 0;
end Math_Prime_Util.Big.Families;
