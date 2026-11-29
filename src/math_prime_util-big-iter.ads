--  Callback iterators over Big_Integer bounds, after PP.pm (forsemiprimes,
--  foralmostprimes, forfactored, forsquarefree, forsquarefreeint,
--  fordivisors) and the native Math_Prime_Util.Iter callback style.
--  Prime factoring goes through Math_Prime_Util.Big.Factor and primality
--  through Math_Prime_Util.Big.Primality. The range loops visit every
--  integer of the span one by one, so they serve short spans above 2**64;
--  they are no sieve. Big_Integers only, no external library.
--  Bounds are inclusive and callbacks run in ascending order. A reversed
--  range gives no callbacks. A negative bound violates the precondition, as
--  the MPU croak does; with assertions enabled that raises Assertion_Error.
--  Callbacks may nest loops; exceptions of a callback propagate.
package Math_Prime_Util.Big.Iter with SPARK_Mode => Off is
   type Loop_Context is limited private;
   --  PP.pm: lastfor. Request termination after this callback returns.
   --  Pass the context of the loop to stop. An inactive context raises
   --  Constraint_Error, including a default initialized context.
   procedure Lastfor (Context : in out Loop_Context);
   --  PP.pm: forsemiprimes. Visit products of two primes, with
   --  multiplicity, in [Low, High]. Nothing below four is visited.
   procedure Forsemiprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forsemiprimes, default lower bound 4. Same errors as above.
   procedure Forsemiprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: foralmostprimes. Visit integers with exactly K prime factors
   --  counted with multiplicity. K of zero, or K above the bit length of
   --  High, gives no visits (as in MPU, one is not visited for K of zero).
   procedure Foralmostprimes
     (K, Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => K >= 0 and then Low >= 0 and then High >= 0;
   --  PP.pm: foralmostprimes, default lower bound 1. Same errors as above.
   procedure Foralmostprimes
     (K, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => K >= 0 and then High >= 0;
   --  PP.pm: forfactored. Visit each positive integer of the range with its
   --  sorted prime factors, repeated by multiplicity. One has an empty
   --  list; zero is omitted.
   procedure Forfactored
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forfactored, default lower bound 1. Same errors as above.
   procedure Forfactored
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forsquarefree. Visit the square-free positive integers of the
   --  range with their sorted prime factors. One has an empty list.
   procedure Forsquarefree
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forsquarefree, default lower bound 1. Same errors as above.
   procedure Forsquarefree
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forsquarefreeint. Visit the square-free positive integers of
   --  the range without their factors.
   procedure Forsquarefreeint
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forsquarefreeint, default lower bound 1. Same errors as above.
   procedure Forsquarefreeint
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: fordivisors. Visit the divisors of N in ascending order; zero
   --  has none, one has itself. A negative N violates the precondition.
   procedure Fordivisors
     (N : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => N >= 0;
   --  PP.pm: forprimes. Visit primes in [Low, High], ascending. Low below
   --  two starts at two; a reversed range gives no callbacks.
   procedure Forprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forprimes, default lower bound 2. Same errors as above.
   procedure Forprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  PP.pm: forcomposites. Visit the composites in [Low, High]; Low below
   --  four starts at four (one and the primes are not visited).
   procedure Forcomposites
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  PP.pm: forcomposites, default lower bound 4. Same errors as above.
   procedure Forcomposites
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  XS.xs: foroddcomposites. Visit the odd composites in [Low, High];
   --  Low below nine starts at nine.
   procedure Foroddcomposites
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => Low >= 0 and then High >= 0;
   --  XS.xs: foroddcomposites, default lower bound 9. Same errors as above.
   procedure Foroddcomposites
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
     with Pre => High >= 0;
   --  Cursor over the primes, after PrimeIterator.pm. Unlike the native
   --  cursors, no result is ever undefined: the primes have no largest
   --  member here.
   type Prime_Cursor is private;
   --  PrimeIterator.pm: prime_iterator. The first result of Next is the
   --  smallest prime of Start or more (two by default).
   function Prime_Iterator (Start : BI.Big_Integer := 2) return Prime_Cursor
     with Pre => Start >= 0;
   --  Return the next prime and advance the cursor.
   procedure Next (Cursor : in out Prime_Cursor; Value : out BI.Big_Integer)
     with Post => Value >= 2;
   --  Util.pm: prime_iterator_object. Object that holds a current prime.
   type Prime_Object is tagged private;
   --  PrimeIterator.pm: new. Start at the first prime of Start or more.
   function Prime_Iterator_Object
     (Start : BI.Big_Integer := 2) return Prime_Object
     with Pre => Start >= 0;
   --  PrimeIterator.pm: value. The current prime.
   function Value (Cursor : Prime_Object) return BI.Big_Integer
     with Post => Value'Result >= 2;
   --  PrimeIterator.pm: next. Advance to the next prime.
   procedure Next (Cursor : in out Prime_Object);
   --  PrimeIterator.pm: prev. Move to the previous prime; stays at two.
   procedure Prev (Cursor : in out Prime_Object);
   --  PrimeIterator.pm: peek. The successor, without moving.
   function Peek (Cursor : Prime_Object) return BI.Big_Integer
     with Post => Peek'Result >= 3;
   --  PrimeIterator.pm: rewind. Reset to the first prime of Start or more.
   procedure Rewind (Cursor : in out Prime_Object; Start : BI.Big_Integer := 2)
     with Pre => Start >= 0;
   --  PrimeIterator.pm: iterate. Return the current prime, then advance.
   procedure Iterate
     (Cursor : in out Prime_Object; Result : out BI.Big_Integer)
     with Post => Result >= 2;
private
   type Loop_Context is limited record
      Active : Boolean := False;
      Stop : Boolean := False;
   end record;
   --  Pending is the prime that the next result returns.
   type Prime_Cursor is record
      Pending : BI.Big_Integer := BI.To_Big_Integer (2);
   end record;
   type Prime_Object is tagged record
      Current : BI.Big_Integer := BI.To_Big_Integer (2);
   end record;
end Math_Prime_Util.Big.Iter;
