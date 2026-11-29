with Ada.Calendar;
with Ada.Numerics.Big_Numbers.Big_Integers;
with Math_Prime_Util;
with Math_Prime_Util.Big;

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
   package Big_Ints renames Ada.Numerics.Big_Numbers.Big_Integers;
   use type Big_Ints.Big_Integer;
   --  Draw Words random 64-bit digits after a leading one, a value in
   --  2**(64*Words) .. 2**(64*Words+64)-1: always above 2**64.
   function Big_Above
     (Seed : in out U64; Words : Positive := 1) return Big_Ints.Big_Integer
     with Post => Big_Above'Result > Math_Prime_Util.Big.To_Big (U64'Last);
   --  Draw in 0 .. Bound-1 for a positive Bound, with 64 spare bits.
   function Big_Below
     (Seed : in out U64; Bound : Big_Ints.Big_Integer)
      return Big_Ints.Big_Integer
     with Pre => Bound > 0,
          Post => Big_Below'Result >= 0 and then Big_Below'Result < Bound;
   --  Wall-clock limit of one property law: the 60 seconds of the test
   --  practices. The measured time is printed for each law.
   Time_Limit : constant Duration := 60.0;
   --  Print the seconds since Start for Suite and Law and assert that they
   --  stay below Time_Limit.
   procedure Report_Time
     (Suite, Law : String; Start : Ada.Calendar.Time) with Pre => True;
end Prop_Support;
