--  Unbounded callback iterators, after PP.pm and the native counterparts
--  in Math_Prime_Util.Iter and Math_Prime_Util.Iter.Ranges. All bounds are
--  inclusive Big_Integer values, with no cutoff at 2**64. The loops visit
--  values in ascending order; reversed bounds give no callbacks. Callbacks
--  may nest loops and exceptions propagate to the caller. A loop costs
--  about one primality or factoring step for each integer of its range,
--  as in the pure Perl reference, so wide ranges are slow. Big_Integers
--  only, no external library.
package Math_Prime_Util.Big.Iter with SPARK_Mode => Off is
   --  State of one running loop; Lastfor ends that loop after the callback
   --  returns. Each loop has its own context.
   type Loop_Context is limited private;
   --  XS.xs: lastfor. Request termination after this callback returns.
   --  Pass the context of the loop to stop. An inactive context raises
   --  Constraint_Error, including a default initialized context.
   procedure Lastfor (Context : in out Loop_Context);
   --  PP.pm: forprimes. Visit primes in [Low, High], ascending (next_prime
   --  walk). Negative bounds are contract errors, as the PP.pm croak.
   procedure Forprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit primes from 2 through High; same errors as the range overload.
   procedure Forprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forcomposites (_forcomp_sub). Visit composites of four or
   --  more in [Low, High]; Low below four starts at four.
   procedure Forcomposites
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit composites from 4 through High; same errors as the range one.
   procedure Forcomposites
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forsemiprimes. Visit products of two primes in [Low, High],
   --  with multiplicity; Low below four starts at four.
   procedure Forsemiprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit semiprimes from 4 through High.
   procedure Forsemiprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: foralmostprimes (_foralmostprimes). Visit integers in
   --  [Low, High] with exactly K prime factors counted with multiplicity.
   --  K of zero, or K above log2 (High), gives no callbacks; Low below
   --  2**K starts at 2**K; Low below one starts at one.
   procedure Foralmostprimes
     (K : Natural; Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit K-almost-primes from 1 through High.
   procedure Foralmostprimes
     (K : Natural; High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forsquarefree (_forfac_sub). Visit square-free integers of
   --  [Low, High] with their sorted prime factors; one has none. Zero is
   --  omitted: Low below one starts at one.
   procedure Forsquarefree
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit square-free integers from 1 through High with their factors.
   procedure Forsquarefree
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forsquarefreeint. Visit square-free integers of [Low, High]
   --  without their factors; Low below one starts at one.
   procedure Forsquarefreeint
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit square-free integers from 1 through High.
   procedure Forsquarefreeint
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forfactored (_forfac_sub). Visit every integer of [Low, High]
   --  with its sorted prime factors, with multiplicity; one has none.
   --  Zero is omitted: Low below one starts at one.
   procedure Forfactored
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  Visit the integers from 1 through High with their factors.
   procedure Forfactored
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: fordivisors. Visit the divisors of N in ascending order;
   --  zero has none.
   procedure Fordivisors
     (N : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => N >= 0;
   --  Independent cursor over the primes, after PrimeIterator.pm.
   type Prime_Cursor is private;
   --  PrimeIterator.pm: prime_iterator. The first result of Next is the
   --  smallest prime of Start or more (start of two by default).
   function Prime_Iterator (Start : BI.Big_Integer := 2) return Prime_Cursor
     with Pre => Start >= 0;
   --  PrimeIterator.pm: next. Return the next prime and advance. The
   --  result is always defined: the primes have no largest member here.
   procedure Next (Cursor : in out Prime_Cursor; Value : out BI.Big_Integer)
     with Post => Value >= 2;
private
   type Loop_Context is limited record
      Active : Boolean := False;
      Stop : Boolean := False;
   end record;
   --  Bound is the number below the next result: Next_Prime (Bound).
   type Prime_Cursor is record
      Bound : BI.Big_Integer := BI.To_Big_Integer (1);
   end record;
end Math_Prime_Util.Big.Iter;
