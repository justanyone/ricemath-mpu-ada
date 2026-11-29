--  Unbounded modular arithmetic, Chinese remainder, Lucas residues and
--  combinatorial residues, after PP.pm and reference/mpu/factmod.c. The
--  native counterparts live in Math_Prime_Util.Modular and Lucas. Existing
--  arithmetic comes from Math_Prime_Util.Big.Arith and Big.Primality;
--  Big_Integers only, no external library.
--  Every modulus is read as its absolute value, as PP.pm does: a zero
--  modulus gives MPU undef, a modulus of one gives zero, and results lie in
--  0 .. |N| - 1. Contract errors cover the croak cases of MPU.
package Math_Prime_Util.Big.Modular with SPARK_Mode => Off is
   --  One congruence X = Residue (modulo |Modulus|) for Chinese.
   type Congruence is record
      Residue, Modulus : BI.Big_Integer;
   end record;
   type Congruence_List is array (Positive range <>) of Congruence;
   --  A residue with its combined modulus, or MPU undef.
   type Chinese_Result (Defined : Boolean := False) is record
      case Defined is
         when True => Remainder, Modulus : BI.Big_Integer;
         when False => null;
      end case;
   end record;
   --  The pair U and V of a Lucas sequence, or MPU undef.
   type Lucas_Pair (Defined : Boolean := False) is record
      case Defined is
         when True => U, V : BI.Big_Integer;
         when False => null;
      end case;
   end record;
   --  PP.pm: negmod. (-A) modulo |N|; undefined when N is zero.
   function Negmod (A, N : BI.Big_Integer) return Optional_Big
     with Post => Negmod'Result.Defined = (N /= 0) and then
       (if Negmod'Result.Defined then
          Negmod'Result.Value >= 0 and then Negmod'Result.Value < abs N);
   --  PP.pm: submod. (A-B) modulo |N|; undefined when N is zero.
   function Submod (A, B, N : BI.Big_Integer) return Optional_Big
     with Post => Submod'Result.Defined = (N /= 0) and then
       (if Submod'Result.Defined then
          Submod'Result.Value >= 0 and then Submod'Result.Value < abs N);
   --  PP.pm: muladdmod. (A*B+C) modulo |N|; undefined when N is zero.
   function Muladdmod (A, B, C, N : BI.Big_Integer) return Optional_Big
     with Post => Muladdmod'Result.Defined = (N /= 0) and then
       (if Muladdmod'Result.Defined then
          Muladdmod'Result.Value >= 0
          and then Muladdmod'Result.Value < abs N);
   --  PP.pm: mulsubmod. (A*B-C) modulo |N|; undefined when N is zero.
   function Mulsubmod (A, B, C, N : BI.Big_Integer) return Optional_Big
     with Post => Mulsubmod'Result.Defined = (N /= 0) and then
       (if Mulsubmod'Result.Defined then
          Mulsubmod'Result.Value >= 0
          and then Mulsubmod'Result.Value < abs N);
   --  PP.pm: chinese2. Least nonnegative X meeting every congruence, with
   --  the lcm of the absolute moduli. Undefined for a zero modulus or an
   --  inconsistent system; an empty list gives (0, 0).
   function Chinese2 (Pairs : Congruence_List) return Chinese_Result
     with Post => (if Chinese2'Result.Defined then
       Chinese2'Result.Remainder >= 0 and then Chinese2'Result.Modulus >= 0
       and then (for all C of Pairs =>
         C.Modulus /= 0 and then
           Chinese2'Result.Remainder mod abs C.Modulus =
             C.Residue mod abs C.Modulus));
   --  PP.pm: chinese. The residue of Chinese2; an empty list gives zero.
   function Chinese (Pairs : Congruence_List) return Optional_Big
     with Post => (if Pairs'Length = 0 then Chinese'Result.Defined
                   and then Chinese'Result.Value = 0);
   --  factmod.c: factorialmod; PP.pm: factorialmod. N! modulo |M| for a
   --  nonnegative N (contract error otherwise). N at or above |M| gives
   --  zero; a prime modulus above 2*N uses Wilson's theorem. A
   --  composite modulus gives zero from N >= p*e for a prime power p**e; an
   --  N beyond one million terms of direct product raises Constraint_Error
   --  (the reference sieve is not ported). Undefined when M is zero.
   function Factorialmod (N, M : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => Factorialmod'Result.Defined = (M /= 0) and then
       (if Factorialmod'Result.Defined then
          Factorialmod'Result.Value >= 0
          and then Factorialmod'Result.Value < abs M);
   --  factmod.c: binomialmod; PP.pm: binomialmod. C(N, K) modulo |M| for
   --  signed N and K, with the zero ranges of Arith.Binomial. A modulus of
   --  two uses the carry rule. An N above U64'Last with K in 100 .. N-2
   --  gives the exact value: PP.pm dies there only because Math::BigInt
   --  bnok fails (docs/upstream-findings.md, entry 8), and no number above
   --  the Ada big integer limit is formed. Constraint_Error is kept where
   --  the index min (K, N - K) of such an N does not fit U64, and for a
   --  negative N whose index leaves U64. Undefined when M is zero.
   function Binomialmod (N, K, M : BI.Big_Integer) return Optional_Big
     with Post => Binomialmod'Result.Defined = (M /= 0) and then
       (if Binomialmod'Result.Defined then
          Binomialmod'Result.Value >= 0
          and then Binomialmod'Result.Value < abs M);
   --  lucas_seq.c: lucasuvmod; PP.pm: lucasuvmod. U_K and V_K of the
   --  sequence with parameters P and Q, modulo |N|. K must not be negative
   --  (contract error). Undefined when N is zero.
   function Lucasuvmod (P, Q, K, N : BI.Big_Integer) return Lucas_Pair
     with Pre => K >= 0,
          Post => Lucasuvmod'Result.Defined = (N /= 0) and then
       (if Lucasuvmod'Result.Defined then
          Lucasuvmod'Result.U >= 0 and then Lucasuvmod'Result.U < abs N
          and then Lucasuvmod'Result.V >= 0
          and then Lucasuvmod'Result.V < abs N);
   --  PP.pm: lucasumod. U_K modulo |N|; undefined when N is zero.
   function Lucasumod (P, Q, K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0,
          Post => Lucasumod'Result.Defined = (N /= 0);
   --  PP.pm: lucasvmod. V_K modulo |N|; undefined when N is zero.
   function Lucasvmod (P, Q, K, N : BI.Big_Integer) return Optional_Big
     with Pre => K >= 0,
          Post => Lucasvmod'Result.Defined = (N /= 0);
   --  A solution of X**2 + D*Y**2 = N, or MPU undef.
   type Cornacchia_Result (Defined : Boolean := False) is record
      case Defined is
         when True => X, Y : BI.Big_Integer;
         when False => null;
      end case;
   end record;
   --  Most roots that Allsqrtmod and Allrootmod return; a longer list
   --  raises Math_Prime_Util.Errors.Maximum_Roots_Exceeded (MPU stops at
   --  600000000; a list of that size cannot be held here).
   Maximum_Roots : constant := 1_000_000;
   --  PP.pm: sqrtmod. A square root of A modulo |N|, the smaller of the
   --  root and its negative. Undefined when N is zero or A is not a
   --  square modulo |N|; a modulus of one gives zero. A is reduced first.
   function Sqrtmod (A, N : BI.Big_Integer) return Optional_Big
     with Post => (if N = 0 then not Sqrtmod'Result.Defined)
       and then (if Sqrtmod'Result.Defined then
          Sqrtmod'Result.Value >= 0 and then Sqrtmod'Result.Value < abs N
          and then (Sqrtmod'Result.Value * Sqrtmod'Result.Value - A)
            mod abs N = 0);
   --  PP.pm: allsqrtmod. Every square root of A modulo |N|, ascending;
   --  empty when N is zero or A is not a square. A modulus of one gives
   --  zero. More than Maximum_Roots roots raise Maximum_Roots_Exceeded.
   function Allsqrtmod (A, N : BI.Big_Integer) return Int_Vector
     with Post => (for all I in 1 .. Natural (Allsqrtmod'Result.Length) =>
       Allsqrtmod'Result.Element (I) >= 0
       and then Allsqrtmod'Result.Element (I) < abs N
       and then (Allsqrtmod'Result.Element (I) * Allsqrtmod'Result.Element (I)
                 - A) mod abs N = 0);
   --  PP.pm: rootmod. One K-th root of A modulo |N|. A negative K first
   --  inverts A; a zero K needs A = 1 modulo |N| and gives one; a square
   --  root is the smaller of the root and its negative. Undefined when N is
   --  zero, A has no root or no inverse, or A is zero and K is not positive.
   --  A modulus of one gives zero. A prime power modulus gives the
   --  smallest of its roots, as PP.pm does; a modulus with more than
   --  Maximum_Roots roots gives one root computed directly, so Rootmod
   --  does not raise Maximum_Roots_Exceeded for it (a composite K whose
   --  first chosen root has no further root falls back to Allrootmod, as
   --  PP.pm does, and that list can exceed the cap). A discrete logarithm
   --  in a subgroup of more than 10_000_000 elements raises
   --  Constraint_Error.
   function Rootmod (A, K, N : BI.Big_Integer) return Optional_Big
     with Post => (if N = 0 then not Rootmod'Result.Defined)
       and then (if Rootmod'Result.Defined then
          Rootmod'Result.Value >= 0 and then Rootmod'Result.Value < abs N);
   --  PP.pm: allrootmod. Every K-th root of A modulo |N|, ascending, with
   --  the sign rules of Rootmod. K = 0 lists every residue when A = 1 modulo
   --  |N| and none otherwise. More than Maximum_Roots roots raise
   --  Maximum_Roots_Exceeded.
   function Allrootmod (A, K, N : BI.Big_Integer) return Int_Vector
     with Post => (for all I in 1 .. Natural (Allrootmod'Result.Length) =>
       Allrootmod'Result.Element (I) >= 0
       and then Allrootmod'Result.Element (I) < abs N);
   --  PP.pm: is_qr. True when A is a square modulo |N|. A modulus of one or
   --  two gives True; a modulus of zero gives False (MPU undef).
   function Is_Qr (A, N : BI.Big_Integer) return Boolean
     with Post => (if N = 0 then not Is_Qr'Result);
   --  PP.pm: qnr. The least prime that is a quadratic nonresidue of |N|;
   --  one and two for moduli one and two, undefined for zero, and zero when
   --  no such prime is found (as in PP.pm).
   function Qnr (N : BI.Big_Integer) return Optional_Big
     with Post => Qnr'Result.Defined = (N /= 0);
   --  PP.pm: cornacchia. A solution (X, Y) of X**2 + D*Y**2 = N for
   --  nonnegative D and N (contract error otherwise). N = 0 gives (0, 0).
   --  Undefined when no solution exists. A composite N is searched over
   --  Y up to sqrt (N / D); a range above 10_000_000 raises Constraint_Error.
   function Cornacchia (D, N : BI.Big_Integer) return Cornacchia_Result
     with Pre => D >= 0 and then N >= 0,
          Post => (if Cornacchia'Result.Defined then
            Cornacchia'Result.X >= 0 and then Cornacchia'Result.Y >= 0
            and then Cornacchia'Result.X * Cornacchia'Result.X
              + D * Cornacchia'Result.Y * Cornacchia'Result.Y = N);
   --  znlog.c, PP.pm: znlog. The least X >= 0 with G**X = A modulo |N|,
   --  or MPU undef. Undefined when N is zero or no X exists; a modulus of
   --  one gives zero. A and G are reduced first. Non-coprime G strips the
   --  common factors; the rest is Pohlig-Hellman with baby-step
   --  giant-step in each prime-order subgroup. A prime factor of the order
   --  of G above the reach of that search (a table of 2_000_000 baby steps
   --  and 20_000_000 giant steps) raises Constraint_Error.
   function Znlog (A, G, N : BI.Big_Integer) return Optional_Big
     with Post => (if N = 0 then not Znlog'Result.Defined)
       and then (if Znlog'Result.Defined then Znlog'Result.Value >= 0);
   --  PP.pm: znorder. The multiplicative order of A modulo |N|. Undefined
   --  when N is zero or A is not a unit; a modulus of one gives one.
   function Znorder (A, N : BI.Big_Integer) return Optional_Big
     with Post => (if N = 0 then not Znorder'Result.Defined)
       and then (if Znorder'Result.Defined then Znorder'Result.Value >= 1);
   --  PP.pm: znprimroot. The least primitive root modulo |N|, undefined
   --  when N is zero or there is none. Moduli one to four give N - 1.
   function Znprimroot (N : BI.Big_Integer) return Optional_Big
     with Post => (if N = 0 then not Znprimroot'Result.Defined)
       and then (if Znprimroot'Result.Defined then
          Znprimroot'Result.Value >= 0
          and then Znprimroot'Result.Value < abs N);
   --  PP.pm: is_primitive_root. True when A generates the units modulo
   --  |N|. A modulus of one gives True. A modulus of zero gives False, as
   --  the native function does (MPU undef).
   function Is_Primitive_Root (A, N : BI.Big_Integer) return Boolean
     with Post => (if N = 0 then not Is_Primitive_Root'Result);
   --  PP.pm: is_carmichael. Korselt's criterion; False below 561 and for
   --  even or negative N. Above 50 digits of cofactor the test is the
   --  probabilistic one of PP.pm (it does not factor).
   function Is_Carmichael (N : BI.Big_Integer) return Boolean
     with Post => (if Is_Carmichael'Result then
                     N >= 561 and then N mod 2 = 1);
   --  PP.pm: is_quasi_carmichael. The number of bases B (including
   --  negative ones) for which every prime factor P of N has P - B
   --  dividing N - B; zero for primes and for N that is not square free.
   --  N must not be negative (contract error).
   function Is_Quasi_Carmichael (N : BI.Big_Integer) return Natural
     with Pre => N >= 0,
          Post => (if N < 35 then Is_Quasi_Carmichael'Result = 0);
   --  PP.pm: pisano_period. The period of the Fibonacci numbers modulo N;
   --  zero for N = 0. N must not be negative (contract error).
   function Pisano_Period (N : BI.Big_Integer) return Optional_Big
     with Pre => N >= 0,
          Post => (if N <= 1 then Pisano_Period'Result.Defined
                   and then Pisano_Period'Result.Value = N);
end Math_Prime_Util.Big.Modular;
