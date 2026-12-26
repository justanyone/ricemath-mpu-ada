with Math_Prime_Util.Int;

--  Native combinatorics from MPU 0.75.
package Math_Prime_Util.Combinat with SPARK_Mode => On is
   use type U64;
   use type U128;
   type I128 is range -(2 ** 127) .. 2 ** 127 - 1;
   type Optional_I128 (Defined : Boolean := False) is record
      case Defined is
         when True => Value : I128;
         when False => null;
      end case;
   end record;
   subtype Optional_U64 is Math_Prime_Util.Int.Optional_U64;
   use type Optional_U64;
   use type Math_Prime_Util.Int.I128;
   use type Math_Prime_Util.Int.Optional_I128;

   --  util.c: factorial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Factorial (N : U64) return Optional_U64
     with Pre => True,
          Post => Factorial'Result.Defined = (N <= 20);

   --  util.c: subfactorial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Subfactorial (N : U64) return Optional_U64
     with Pre => True,
          Post => Subfactorial'Result.Defined = (N <= 20);

   --  util.c: multifactorial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Multifactorial (N, K : U64) return Optional_U64
     with Pre => K > 0,
          Post => (if N = 0 then
                     Multifactorial'Result.Defined);

   --  util.c: binomial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Binomial (N, K : U64) return Optional_U64
     with Pre => True,
          Post => (if N = 0 and then K = 0 then
                     Binomial'Result.Defined);

   --  util.c: catalan_number. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Catalan_Number (N : U64) return Optional_U64
     with Pre => True,
          Post => Catalan_Number'Result.Defined = (N <= 36);

   --  util.c: bell_number. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Bell_Number (N : U64) return Optional_U64
     with Pre => True,
          Post => Bell_Number'Result.Defined = (N <= 25);

   --  util.c: primorial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Primorial (N : U64) return Optional_U64
     with Pre => True,
          Post => Primorial'Result.Defined = (N <= 52);

   --  util.c: pn_primorial. Exact nonnegative result; undefined on
   --  native overflow. Inputs are unsigned integers.
   function Pn_Primorial (N : U64) return Optional_U64
     with Pre => True,
          Post => Pn_Primorial'Result.Defined = (N <= 15);

   type Optional_Fraction (Defined : Boolean := False) is record
      case Defined is
         when True =>
            Num : I128;
            Den : U128;
         when False => null;
      end case;
   end record;

   --  util.c: harmfrac and _harmonic_split. Reduced harmonic sum
   --  1 + 1/2 + ... + 1/N, with H(0) = 0/1. Undefined past I128/U128.
   function Harmfrac (N : U64) return Optional_Fraction
     with Pre => True,
          Post => (if Harmfrac'Result.Defined then
                     Harmfrac'Result.Num >= 0
                     and then Harmfrac'Result.Den > 0);

   --  util.c: falling_factorial and falling_factorial_s. Signed product
   --  of M descending terms. Undefined when the magnitude exceeds U64.
   function Falling_Factorial (N : I128; M : U64) return Optional_I128
     with Pre => N in -I128 (U64'Last) .. I128 (U64'Last),
          Post => (if M = 0 then Falling_Factorial'Result = (True, 1));

   --  util.c: rising_factorial and rising_factorial_s. Signed product
   --  of M ascending terms. Undefined when the magnitude exceeds U64.
   function Rising_Factorial (N : I128; M : U64) return Optional_I128
     with Pre => N in -I128 (U64'Last) .. I128 (U64'Last),
          Post => (if M = 0 then Rising_Factorial'Result = (True, 1));

   --  util.c: consecutive_integer_lcm. LCM of 1 through N, with the
   --  empty product equal to one. Undefined on native overflow.
   function Consecutive_Integer_Lcm (N : U64) return Optional_U64
     with Pre => True,
          Post => Consecutive_Integer_Lcm'Result.Defined = (N <= 46);

   --  util.c: fubini, using factorial(k)*stirling2(n,k). Returns the
   --  ordered Bell number, or undefined on native overflow.
   function Fubini (N : U64) return Optional_U64
     with Pre => True,
          Post => (if N = 0 then Fubini'Result = (True, 1));

   --  util.c: powersum. Sum of the K-th powers of 1 through N.
   --  Undefined on native overflow; the zeroth power is one.
   function Powersum (N, K : U64) return Optional_U64
     with Pre => True,
          Post => (if K = 0 then Powersum'Result = (True, N));

   --  util.c: happy_height. Steps for N to reach 1 under the sum of the
   --  Exp-th powers of its base-Base digits (1 for N = 1); 0 when N is
   --  not happy or a sum overflows.
   function Is_Happy
     (N : U64; Base : U64 := 10; Exp : U64 := 2) return U64
     with Pre => Base >= 2 and then Base <= 2 ** 32 - 1
                 and then Exp <= 2 ** 32 - 1,
          Post => (if N = 1 then Is_Happy'Result = 1);

   --  util.c: polygonal_root. True when N is a K-gonal number.
   function Is_Polygonal (N, K : U64) return Boolean
     with Pre => K >= 3,
          Post => (if N <= 1 then Is_Polygonal'Result);
   --  Util.pm: is_polygonal (n, k, \root); util.c: polygonal_root. As
   --  above, and Root is the index of N when True (N itself for N <= 1),
   --  and 0 when False.
   function Is_Polygonal (N, K : U64; Root : out U64) return Boolean
     with SPARK_Mode => Off,
          Pre => K >= 3,
          Post => (if N <= 1 then Is_Polygonal'Result and then Root = N)
                  and then (if not Is_Polygonal'Result then Root = 0);

   --  util.c: pillai_v. Smallest V with V! = -1 mod N and N mod V /= 1,
   --  else 0.
   function Is_Pillai (N : U64) return U64
     with Pre => True,
          Post => (if N < 23 then Is_Pillai'Result = 0);

   --  Kind of Stirling number for Stirling.
   subtype Stirling_Kind is Positive range 1 .. 3;

   --  util.c: stirling1 (Kind 1, signed), stirling2 (Kind 2) and
   --  stirling3 (Kind 3, Lah numbers). Undefined past a native U64.
   function Stirling (N, K : U64; Kind : Stirling_Kind := 1)
     return Optional_I128
     with Pre => True,
          Post => (if N = K then Stirling'Result = (True, 1));

   --  util.c: partitions. Number of partitions of N; undefined past U64.
   function Partitions (N : U64) return Optional_U64
     with Pre => True,
          Post => (if N <= 1 then Partitions'Result = (True, 1));

   --  util.c: partitions into distinct parts (partitionsq); undefined
   --  past U64.
   function Partitionsq (N : U64) return Optional_U64
     with Pre => True,
          Post => (if N <= 1 then Partitionsq'Result = (True, 1));

   type Perm_Array is array (Natural range <>) of U64;

   --  util.c: numtoperm. The K-th (0-based, lexicographic) permutation of
   --  0 .. N-1, for N <= 20; undefined when N > 20 or K >= N!.
   procedure Numtoperm
     (N, K : U64; Perm : out Perm_Array; Defined : out Boolean)
     with Pre => N <= 20 and then Perm'Length = Natural (N);

   --  util.c: permtonum. Lexicographic rank of a permutation of
   --  0 .. P'Length-1; undefined when P is not a permutation or longer
   --  than 20 entries.
   function Permtonum (P : Perm_Array) return Optional_U64
     with Pre => True,
          Post => (if P'Length <= 1 and then P'Length = 0 then
                     Permtonum'Result = (True, 0));

   type Permtonum_Status is (Ok, Invalid_Input, Too_Long);
   type Permtonum_Result is record
      Status : Permtonum_Status := Invalid_Input;
      Value : U64 := 0;
   end record;
   --  util.c: permtonum. MPU undef case: the rank is undefined; this form
   --  tells the causes apart. Too_Long: more than 20 entries (the rank
   --  would not fit U64). Invalid_Input: 20 entries or fewer that are not
   --  a permutation of 0 .. P'Length-1 (an entry out of range or
   --  repeated). Value is the rank when Status is Ok, else zero.
   function Permtonum_Checked (P : Perm_Array) return Permtonum_Result
     with Pre => True,
          Post => (if P'Length > 20 then
                     Permtonum_Checked'Result = (Too_Long, 0)
                   elsif Permtonum_Checked'Result.Status /= Ok then
                     Permtonum_Checked'Result.Value = 0);
   --  intcomplexity.c: integer_complexity (A005245), the fewest ones
   --  needed to write N with + and *. Table method of Martin N. Fuller
   --  with a shared protected cache. N is capped by memory: one byte
   --  per integer up to N.
   --  Bounds. C: n in 1 .. UV_MAX - 1 (n = UV_MAX croaks; n = 0 only
   --  frees the cache), limited in practice by the table of n + 32_768
   --  bytes, so a 2 GB budget would allow about 2 * 10**9.
   --  Ada: 1 .. Integer_Complexity_Limit = 2**28 - 32_768 = 268_402_688.
   --  Reason: a memory budget of 512 MiB (2**29 bytes) for the table.
   --  The table for N has N + 32_768 bytes, and a growth step briefly
   --  holds the old and the new table, so the peak is below
   --  2 * (N + 32_768) <= 2**29 bytes. The time is no bound of the
   --  contract (the test rule is 60 seconds); the C loops of expand_ic
   --  are ported unchanged, and a fresh table for 2 * 10**8 is measured
   --  and printed by the test "native integer_complexity 2e8".
   Integer_Complexity_Limit : constant U64 := 2 ** 28 - 32_768;
   --  Minimum number of ones using addition and multiplication; bounded N.
   function Integer_Complexity (N : U64) return U64
     with Pre => N >= 1 and then N <= Integer_Complexity_Limit,
          Post => Integer_Complexity'Result >= 1;
   --  intcomplexity.c: integer_complexity (0) frees the table. Release the
   --  shared table; later calls rebuild it. Safe to repeat.
   procedure Integer_Complexity_Release
     with Pre => True, Post => True;
   --  Entries held in the shared table, zero when it is released.
   function Integer_Complexity_Cached return U64
     with Pre => True, Post => True;
   --  intcomplexity.c: integer_complexity. MPU undef case: N = 0 (the C
   --  function only frees its cache). N above Integer_Complexity_Limit
   --  is also undefined (the Ada table bound), not a failed Pre.
   function Integer_Complexity_Checked (N : U64) return Optional_U64
     with Pre => True,
          Post => Integer_Complexity_Checked'Result.Defined =
                    (N >= 1 and then N <= Integer_Complexity_Limit);

   --  real.c: bernfrac. Bernoulli number B_N as a reduced fraction with
   --  B_1 = +1/2, by von Staudt-Clausen and the tangent numbers of
   --  Brent and Harvey. Undefined when the numerator leaves I128
   --  (even N above 62).
   function Bernfrac (N : U64) return Optional_Fraction
     with Pre => True,
          Post => (if Bernfrac'Result.Defined then
                     Bernfrac'Result.Den > 0);

   type Number_Array is array (Natural range <>) of U64;

   --  True when the gcd of all entries is 1 (fewer than two entries are
   --  taken as coprime).
   function Coprime_Set (A : Number_Array) return Boolean;

   --  util.c: frobenius_number. Largest integer that is no non-negative
   --  combination of A: closed form for two entries, the Round Robin
   --  method of Boecker and Liptak for more. A set with a 1 gives -1;
   --  fewer than two entries give an undefined result, as does a result
   --  that leaves I128 or a smallest entry above 5 000 000 (table size).
   function Frobenius_Number (A : Number_Array) return Optional_I128
     with Pre => (for all X of A => X > 0) and then Coprime_Set (A);

   --  congruent_numbers.c: is_congruent_number. True when N is the area
   --  of a right triangle with rational sides (A003273). N = 0 gives
   --  False. The square-free part S of N decides: S below 13 is true for
   --  5 .. 7; else the three filters of congruent_numbers.c (proven
   --  theorems: Genocchi, Bastien, Lagrange, Monsky, Serf, Iskra, Feng,
   --  Reinholz, Cheng and Guo, Das, Evink, and the ACK rule S = 5, 6, 7
   --  mod 8) decide many S at once, and the rest go to Tunnell's count of
   --  ternary quadratic solutions (weak BSD, proven below 10**6).
   --  Bounds. C and Ada: N in 0 .. 2**64-1, the whole U64. The count
   --  does about S / 4 square tests (4_294_967_291 took 18 s on the
   --  checked worker) and is exact for every S: each term is below S
   --  and the two solution sums are U128. The time is no bound of the
   --  contract; the test prints the measured times.
   function Is_Congruent_Number (N : U64) return Boolean
     with Pre => True,
          Post => (if N >= 5 and then N <= 7
                   then Is_Congruent_Number'Result
                   elsif N < 5 then not Is_Congruent_Number'Result);

   --  congruent_numbers.c: is_congruent_number_filter. The filters alone:
   --  1 (congruent) or 0 (not congruent) when the square-free part of N
   --  is below 13 or a filter decides it, else -1 (unknown, Tunnell's
   --  count decides). N = 0 gives 0.
   subtype Congruent_Filter_Result is Integer range -1 .. 1;
   --  Apply the congruent-number filter described above; N is an integer.
   function Is_Congruent_Number_Filter (N : U64)
     return Congruent_Filter_Result
     with Pre => True;

   --  congruent_numbers.c: is_congruent_number_tunnell. Tunnell's count
   --  alone on the square-free part of N (no filter), for a check of the
   --  filters. N = 0 gives False. About S / 4 square tests.
   function Is_Congruent_Number_Tunnell (N : U64) return Boolean
     with Pre => True;

   --  util.c: hclassno. 12 * H(N), the Hurwitz class number times 12.
   --  Undefined for N = 0 (MPU returns UV_MAX) and on overflow.
   --  Bounds. C: n in 0 .. IV_MAX (larger n gives UV_MAX, as does zero
   --  and 12 * H(n) above UV_MAX); the loop runs about sqrt (n / 3) steps
   --  and each step counts divisors of a number near n / 4. Ada Hclassno:
   --  0 .. 2**36 (2**36 took 3.0 s and 2**37 took 4.3 s on the checked
   --  worker, too close to 5 s to promise); Hclassno_Wide below takes the
   --  whole C domain.
   function Hclassno (N : U64) return Optional_U64
     with Pre => N <= 2 ** 36,
          Post => (if N mod 4 in 1 | 2 then Hclassno'Result = (True, 0));
   --  util.c: hclassno on the signed domain. 12 * H(N) as an exact signed
   --  value: -1 at zero (the MPU UV_MAX read as IV, H(0) = -1/12), zero
   --  for every negative N and for N congruent to 1 or 2 mod 4 (no class
   --  number), else 12 * H(N). No Optional_U64 carries the -1. Defined for
   --  the whole domain; the result never overflows (12 * H(N) < 2**64 for
   --  N < 2**63). Time grows like N**0.5 * divisor work: N up to 2**36
   --  fits 5 s, N near 2**63 needs far longer, as in C.
   function Hclassno_Wide (N : Math_Prime_Util.Int.I128)
     return Math_Prime_Util.Int.Optional_I128
     with Pre => N >= -(2 ** 63) and then N <= 2 ** 63 - 1,
          Post => (if N < 0 then Hclassno_Wide'Result = (True, 0)
                   elsif N = 0 then Hclassno_Wide'Result = (True, -1)
                   elsif N mod 4 in 1 | 2 then Hclassno_Wide'Result = (True, 0)
                   else Hclassno_Wide'Result.Defined);

end Math_Prime_Util.Combinat;
