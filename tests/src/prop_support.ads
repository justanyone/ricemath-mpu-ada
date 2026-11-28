with Math_Prime_Util;

--  Deterministic inputs and reproducible AUnit failure messages.
package Prop_Support is
   use Math_Prime_Util;
   use type U64;
   Default_Seed : constant U64 := 20_261_020;
   subtype Prime_Index is Positive range 1 .. 1_229;

   --  Advance the Prop_Primality LCG modulo 2**64, returning the new state.
   function Next_U64 (Seed : in out U64) return U64
     with Post => Next_U64'Result = Seed;
   --  Draw in 0 .. Bound-1; a zero bound violates the contract.
   function Below (Seed : in out U64; Bound : U64) return U64
     with Pre => Bound > 0, Post => Below'Result < Bound;
   --  Draw in the inclusive interval; reversed bounds violate the contract.
   function In_Range (Seed : in out U64; Low, High : U64) return U64
     with Pre => Low <= High,
          Post => In_Range'Result in Low .. High;
   --  Draw an odd native integer, including the full U64 range.
   function Odd (Seed : in out U64) return U64
     with Post => Odd'Result mod 2 = 1;
   --  Return the one-based indexed prime in the ordered primes below 10,000.
   function Small_Prime (Index : Prime_Index) return U64
     with Post => Small_Prime'Result in 2 .. 9_999;
   --  Positive MPUADA_PROP_CASES, or 200 for absent/invalid values.
   function Case_Count return Positive with Post => Case_Count'Result > 0;
   --  AUnit assertion; failures identify suite, original seed, and case index.
   procedure Check
     (Condition : Boolean; Suite : String; Seed : U64;
      Case_Index : Positive; Law : String) with Pre => True;
end Prop_Support;
