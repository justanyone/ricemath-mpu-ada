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
private
   type Loop_Context is limited record
      Active : Boolean := False;
      Stop : Boolean := False;
   end record;
end Math_Prime_Util.Big.Iter;
