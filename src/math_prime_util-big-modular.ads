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
   --  two uses the carry rule. As the reference does, an N above U64'Last
   --  with K in 100 .. N-2 raises Constraint_Error (a bigint binomial is
   --  not attempted), and so does a negative N whose index leaves U64.
   --  Undefined when M is zero.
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
end Math_Prime_Util.Big.Modular;
