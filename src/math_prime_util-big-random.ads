with Math_Prime_Util.Random;
with Math_Prime_Util.Vec;
--  Seeded random integers and primes of any size, after csprng.c,
--  random_prime.c, XS.xs, PP.pm and RandomPrimes.pm (MPU 0.75). The caller
--  owns and seeds the generator of Math_Prime_Util.Random; every function
--  takes its bytes from that one stream and no second generator exists.
--  A size that fits the native tier (an argument below 2**64 or a bit count
--  of at most 64) goes to the native routine of Math_Prime_Util.Random or
--  Math_Prime_Util.Random_Primes, as the XS code does; larger sizes follow
--  the pure Perl code, so a seeded call gives MPU's result bit for bit.
--  An MPU croak is a failed Pre contract; MPU undef is Optional_Big.
--  The Ada standard Big_Integer package holds at most 6432 bits: a result
--  or an intermediate value above that raises Storage_Error.
package Math_Prime_Util.Big.Random with SPARK_Mode => Off is
   package R renames Math_Prime_Util.Random;
   --  A number with its prime factors, ascending, with multiplicity.
   type Factored_Integer is record
      Value : BI.Big_Integer;
      Factors : Int_Vector := Math_Prime_Util.Vec.Int_Vectors.Empty_Vector;
   end record;
   --  PP.pm: urandomb. Uniform integer of Bits bits, 0 .. 2**Bits - 1.
   --  Up to 64 bits the native draw is used; above it ceil (Bits / 8) bytes
   --  are read, taken big-endian, and the low Nbytes * 8 - Bits bits cut.
   function Urandomb (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G),
          Post => Urandomb'Result >= 0 and then Urandomb'Result < 2 ** Bits;
   --  PP.pm: urandomm. Uniform integer below N; N of one returns zero with
   --  no byte read. A native N takes the native draw with rejection; a
   --  larger N draws ceil (3.322 * decimal digits / 8) bytes and rejects
   --  values at or above the largest multiple of N below 2**(8 * bytes).
   function Urandomm (G : in out R.Generator; N : BI.Big_Integer)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then N > 0,
          Post => Urandomm'Result >= 0 and then Urandomm'Result < N;
   --  PP.pm: urandomr. Uniform integer in Low .. High; undefined when
   --  Low > High (no byte read); Low = High returns Low with no byte read.
   function Urandomr (G : in out R.Generator; Low, High : BI.Big_Integer)
      return Optional_Big
     with Pre => R.Is_Seeded (G),
          Post => Urandomr'Result.Defined = (Low <= High)
            and then (if Urandomr'Result.Defined then
                        Urandomr'Result.Value >= Low
                        and then Urandomr'Result.Value <= High);
   --  RandomPrimes.pm: random_prime. Uniform prime in Low .. High, Low
   --  below two read as two. Undefined when High is below two, Low is above
   --  High, or no prime lies in the range. Negative bounds violate Pre.
   function Random_Prime
     (G : in out R.Generator; Low, High : BI.Big_Integer) return Optional_Big
     with Pre => R.Is_Seeded (G) and then Low >= 0 and then High >= 0,
          Post => (if Random_Prime'Result.Defined then
                     Random_Prime'Result.Value >= Low
                     and then Random_Prime'Result.Value <= High);
   --  Uniform prime in 2 .. High; undefined when High is below two.
   function Random_Prime (G : in out R.Generator; High : BI.Big_Integer)
      return Optional_Big
     with Pre => R.Is_Seeded (G) and then High >= 0,
          Post => (if Random_Prime'Result.Defined then
                     Random_Prime'Result.Value >= 2
                     and then Random_Prime'Result.Value <= High);
   --  RandomPrimes.pm: random_nbit_prime. Prime of exactly Bits bits. Up to
   --  64 bits the native routine is used; above it the Fouque-Tibouchi A1
   --  method: random low bits, then random upper bits until prime.
   function Random_Nbit_Prime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Nbit_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Nbit_Prime'Result < 2 ** Bits;
   --  RandomPrimes.pm: random_ndigit_prime. Prime of exactly Digits decimal
   --  digits; up to 19 digits the native routine is used.
   function Random_Ndigit_Prime
     (G : in out R.Generator; Digits_Count : Positive) return BI.Big_Integer
     with Pre => R.Is_Seeded (G),
          Post => Random_Ndigit_Prime'Result >= 10 ** (Digits_Count - 1)
            and then Random_Ndigit_Prime'Result < 10 ** Digits_Count;
   --  RandomPrimes.pm: random_safe_prime. Prime P of Bits bits for which
   --  (P - 1) / 2 is prime. Up to 64 bits the native routine is used. The
   --  large form (above 35 bits) has no final equality check: the MPU one
   --  fails on a floating point comparison (docs/upstream-findings.md,
   --  MPU075_PP_SAFE_INTERNAL), so fixture rows that record that failure
   --  are not replayed by value.
   function Random_Safe_Prime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 3,
          Post => Random_Safe_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Safe_Prime'Result < 2 ** Bits;
   --  RandomPrimes.pm: random_strong_prime, Gordon's algorithm. A prime of
   --  Bits bits whose neighbours P - 1 and P + 1 have large prime factors.
   function Random_Strong_Prime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 128,
          Post => Random_Strong_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Strong_Prime'Result < 2 ** Bits;
   --  PP.pm: random_semiprime. Product of two random primes of Bits / 2 and
   --  the remaining bits, retried until it has exactly Bits bits. Up to 64
   --  bits the native routine is used.
   function Random_Semiprime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 4,
          Post => Random_Semiprime'Result >= 2 ** (Bits - 1)
            and then Random_Semiprime'Result < 2 ** Bits;
   --  PP.pm: random_unrestricted_semiprime. A semiprime of Bits bits whose
   --  smaller factor follows the density of small divisors. Up to 64 bits
   --  the native routine is used.
   function Random_Unrestricted_Semiprime
     (G : in out R.Generator; Bits : Natural) return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 3,
          Post => Random_Unrestricted_Semiprime'Result >= 2 ** (Bits - 1)
            and then Random_Unrestricted_Semiprime'Result < 2 ** Bits;
   --  PP.pm: random_factored_integer. A uniform integer in 1 .. N with its
   --  prime factors (Kalai's method). N below 2**64 uses the native routine.
   function Random_Factored_Integer
     (G : in out R.Generator; N : BI.Big_Integer) return Factored_Integer
     with Pre => R.Is_Seeded (G) and then N > 0,
          Post => Random_Factored_Integer'Result.Value >= 1
            and then Random_Factored_Integer'Result.Value <= N;
   --  PP.pm: miller_rabin_random. K strong probable prime tests to uniform
   --  random bases in 2 .. N - 2; all bases when K reaches 3 * N / 4. False
   --  below two. N below 2**64 uses the native routine.
   function Miller_Rabin_Random
     (G : in out R.Generator; N : BI.Big_Integer; K : BI.Big_Integer := 1)
      return Boolean
     with Pre => R.Is_Seeded (G) and then K > 0,
          Post => (if N < 2 then not Miller_Rabin_Random'Result);
   --  A proven prime and its MPU 1.0 certificate (LF line ends), as the
   --  pair that the _with_cert functions of MPU return.
   type Certified_Prime (Certificate_Length : Natural) is record
      Value : BI.Big_Integer;
      Certificate : String (1 .. Certificate_Length);
   end record;
   --  RandomPrimes.pm: random_maurer_prime_with_cert, Maurer's FastPrime.
   --  A random prime Q of about F * Bits bits (F from Drand draws), then
   --  N = 2 R Q + 1 with R drawn by Urandomm until BLS75 theorem 3 proves N
   --  with a base from 2, 3, 5, 7, 11, 13. The certificate is a chain of
   --  Type BLS3 proofs down to the first factor below 2**64 (Type Small for
   --  a result below 2**64). Up to 64 bits the native routine is used.
   function Random_Maurer_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Maurer_Prime_With_Cert'Result.Value
                    >= 2 ** (Bits - 1)
            and then Random_Maurer_Prime_With_Cert'Result.Value < 2 ** Bits
            and then Random_Maurer_Prime_With_Cert'Result.Certificate_Length
                       > 0;
   --  PP.pm: random_maurer_prime. The prime of Random_Maurer_Prime_With_Cert
   --  after its certificate is verified (the same draws); up to 64 bits the
   --  native routine is used.
   function Random_Maurer_Prime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Maurer_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Maurer_Prime'Result < 2 ** Bits;
   --  PP.pm: random_proven_prime_with_cert. MPU's policy is Maurer's
   --  method: the same draws and result as Random_Maurer_Prime_With_Cert.
   function Random_Proven_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Proven_Prime_With_Cert'Result.Value
                    >= 2 ** (Bits - 1)
            and then Random_Proven_Prime_With_Cert'Result.Value < 2 ** Bits
            and then Random_Proven_Prime_With_Cert'Result.Certificate_Length
                       > 0;
   --  PP.pm: random_proven_prime, the same result as Random_Maurer_Prime.
   function Random_Proven_Prime (G : in out R.Generator; Bits : Natural)
      return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Proven_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Proven_Prime'Result < 2 ** Bits;
   --  RandomPrimes.pm: random_shawe_taylor_prime_with_cert, FIPS 186-4.
   --  One 64-byte seed is read from G; all later values come from SHA-256
   --  of that seed. The certificate is a chain of Type Pocklington proofs
   --  down to the first factor below 2**64. Up to 64 bits the native routine
   --  is used. Generation_Error of Math_Prime_Util.Random_Primes at the
   --  FIPS retry limit, where MPU croaks.
   function Random_Shawe_Taylor_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Shawe_Taylor_Prime_With_Cert'Result.Value
                    >= 2 ** (Bits - 1)
            and then Random_Shawe_Taylor_Prime_With_Cert'Result.Value
                       < 2 ** Bits
            and then
              Random_Shawe_Taylor_Prime_With_Cert'Result.Certificate_Length
                > 0;
   --  PP.pm: random_shawe_taylor_prime. The prime of
   --  Random_Shawe_Taylor_Prime_With_Cert after its certificate is verified;
   --  up to 64 bits the native routine is used.
   function Random_Shawe_Taylor_Prime
     (G : in out R.Generator; Bits : Natural) return BI.Big_Integer
     with Pre => R.Is_Seeded (G) and then Bits >= 2,
          Post => Random_Shawe_Taylor_Prime'Result >= 2 ** (Bits - 1)
            and then Random_Shawe_Taylor_Prime'Result < 2 ** Bits;
end Math_Prime_Util.Big.Random;
