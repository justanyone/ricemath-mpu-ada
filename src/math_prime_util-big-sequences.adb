with Math_Prime_Util.Sieve;
package body Math_Prime_Util.Big.Sequences is
   type Big_Array is array (Natural range <>) of BI.Big_Integer;
   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting
     ("<" => BI."<");
   function Lucas_Pair (P, Q, K : BI.Big_Integer) return Uv_Pair;
   function Gcd (A, B : BI.Big_Integer) return BI.Big_Integer;
   function Round_Robin (Sorted : Int_Vector) return BI.Big_Integer;
   --  lucas_seq.c: the doubling walk over the bits of K from the top, with
   --  Qk = Q ** K. Both halves of each step divide exactly by two.
   function Lucas_Pair (P, Q, K : BI.Big_Integer) return Uv_Pair is
      D : constant BI.Big_Integer := P * P - 4 * Q;
      U : BI.Big_Integer := 0;
      V : BI.Big_Integer := 2;
      Qk : BI.Big_Integer := 1;
      Rest : BI.Big_Integer := K;
      Bit : BI.Big_Integer := 1;
   begin
      while Bit * 2 <= K loop
         Bit := Bit * 2;
      end loop;
      while K > 0 and then Bit >= 1 loop
         U := U * V;
         V := V * V - 2 * Qk;
         Qk := Qk * Qk;
         if Rest >= Bit then
            Rest := Rest - Bit;
            declare
               Nu : constant BI.Big_Integer := (P * U + V) / 2;
               Nv : constant BI.Big_Integer := (D * U + P * V) / 2;
            begin
               U := Nu;
               V := Nv;
               Qk := Qk * Q;
            end;
         end if;
         Bit := Bit / 2;
      end loop;
      return (U => U, V => V);
   end Lucas_Pair;
   function Lucasu (P, Q, K : BI.Big_Integer) return BI.Big_Integer is
     (Lucas_Pair (P, Q, K).U);
   function Lucasv (P, Q, K : BI.Big_Integer) return BI.Big_Integer is
     (Lucas_Pair (P, Q, K).V);
   function Lucasuv (P, Q, K : BI.Big_Integer) return Uv_Pair is
     (Lucas_Pair (P, Q, K));
   function Fibonacci (K : BI.Big_Integer) return BI.Big_Integer is
     (Lucas_Pair (1, -1, K).U);
   function Lucas_Number (K : BI.Big_Integer) return BI.Big_Integer is
     (Lucas_Pair (1, -1, K).V);
   --  The primes through High; the sieve works on the 64-bit range.
   function Small_Primes (High : BI.Big_Integer)
      return Math_Prime_Util.Sieve.Prime_Vectors.Vector is
     (Math_Prime_Util.Sieve.Primes (To_U64 (High)));
   function Primorial (N : BI.Big_Integer) return BI.Big_Integer is
      Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
        Small_Primes (N);
      Result : BI.Big_Integer := 1;
   begin
      for I in Primes.First_Index .. Primes.Last_Index loop
         Result := Result * To_Big (Primes.Element (I));
      end loop;
      return Result;
   end Primorial;
   function Pn_Primorial (N : BI.Big_Integer) return BI.Big_Integer is
      Count : constant Natural := Natural (BI.To_Integer (N));
      High : BI.Big_Integer := 16;
      Result : BI.Big_Integer := 1;
   begin
      while Natural (Small_Primes (High).Length) < Count loop
         High := High * 2;
      end loop;
      declare
         Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
           Small_Primes (High);
      begin
         for I in 0 .. Count - 1 loop
            Result := Result * To_Big (Primes.Element (I));
         end loop;
      end;
      return Result;
   end Pn_Primorial;
   function Consecutive_Integer_Lcm (N : BI.Big_Integer) return BI.Big_Integer
   is
      Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
        Small_Primes (N);
      Result : BI.Big_Integer := 1;
   begin
      for I in Primes.First_Index .. Primes.Last_Index loop
         declare
            P : constant BI.Big_Integer := To_Big (Primes.Element (I));
            Power : BI.Big_Integer := P;
         begin
            while Power * P <= N loop
               Power := Power * P;
            end loop;
            Result := Result * Power;
         end;
      end loop;
      return Result;
   end Consecutive_Integer_Lcm;
   --  The identity sum of C (J + 1, I) * S (I) for I in 0 .. J equals
   --  (N + 1) ** (J + 1) - 1 gives S (J), the sum of I ** J, from the lower
   --  sums with one exact division; no Bernoulli numbers are needed.
   function Powersum (N, K : BI.Big_Integer) return BI.Big_Integer is
      Top : constant Natural := Natural (BI.To_Integer (K));
      Sums : Big_Array (0 .. Top);
      Base : constant BI.Big_Integer := N + 1;
      Base_Power : BI.Big_Integer := Base;
   begin
      Sums (0) := N;
      for J in 1 .. Top loop
         declare
            Rest : BI.Big_Integer := Base_Power * Base - 1;
            Choose : BI.Big_Integer := 1;
         begin
            Base_Power := Base_Power * Base;
            --  Choose runs over C (J + 1, I) for I = 0 .. J - 1.
            for I in 0 .. J - 1 loop
               Rest := Rest - Choose * Sums (I);
               Choose := Choose * BI.To_Big_Integer (J + 1 - I)
                 / BI.To_Big_Integer (I + 1);
            end loop;
            Sums (J) := Rest / BI.To_Big_Integer (J + 1);
         end;
      end loop;
      return Sums (Top);
   end Powersum;
   --  PP.pm: _floor_sum. Reduce A and B below M, then transpose the lattice
   --  count so that the arguments shrink like the Euclidean algorithm.
   function Floor_Sum (N, M, A, B : BI.Big_Integer) return BI.Big_Integer is
      Count : BI.Big_Integer := N;
      Modulus : BI.Big_Integer := M;
      Slope : BI.Big_Integer := A;
      Offset : BI.Big_Integer := B;
      Sum : BI.Big_Integer := 0;
   begin
      while Count > 0 loop
         if Slope >= Modulus then
            Sum := Sum + Count * (Count - 1) / 2 * (Slope / Modulus);
            Slope := Slope mod Modulus;
         end if;
         if Offset >= Modulus then
            Sum := Sum + Count * (Offset / Modulus);
            Offset := Offset mod Modulus;
         end if;
         declare
            Y : constant BI.Big_Integer := Slope * Count + Offset;
            Old : constant BI.Big_Integer := Modulus;
         begin
            exit when Y < Modulus;
            Count := Y / Modulus;
            Offset := Y mod Modulus;
            Modulus := Slope;
            Slope := Old;
         end;
      end loop;
      return Sum;
   end Floor_Sum;
   function Gcd (A, B : BI.Big_Integer) return BI.Big_Integer is
      X : BI.Big_Integer := A;
      Y : BI.Big_Integer := B;
   begin
      while Y /= 0 loop
         declare
            T : constant BI.Big_Integer := X mod Y;
         begin
            X := Y;
            Y := T;
         end;
      end loop;
      return X;
   end Gcd;
   --  Boecker and Liptak, round robin: N (R) is the least sum of the
   --  elements above the least one that is R modulo the least one, or minus
   --  one while there is none.
   function Round_Robin (Sorted : Int_Vector) return BI.Big_Integer is
      Modulus : constant Natural :=
        Natural (BI.To_Integer (Sorted.First_Element));
      Least : Big_Array (0 .. Modulus - 1) :=
        [others => BI.To_Big_Integer (-1)];
      Big_Modulus : constant BI.Big_Integer := BI.To_Big_Integer (Modulus);
      Result : BI.Big_Integer := 0;
   begin
      Least (0) := 0;
      for I in Sorted.First_Index + 1 .. Sorted.Last_Index loop
         declare
            Ai : constant BI.Big_Integer := Sorted.Element (I);
            Known : constant BI.Big_Integer :=
              Least (Natural (BI.To_Integer (Ai mod Big_Modulus)));
         begin
            if Known < 0 or else Known > Ai then
               declare
                  D : constant Natural := Natural (BI.To_Integer
                    (Gcd (Big_Modulus, Ai)));
                  Steps : constant Natural := Modulus / D;
               begin
                  for R in 0 .. D - 1 loop
                     declare
                        Start : BI.Big_Integer := -1;
                     begin
                        if R = 0 then
                           Start := 0;
                        else
                           for J in 0 .. Steps - 1 loop
                              declare
                                 Value : constant BI.Big_Integer :=
                                   Least (R + J * D);
                              begin
                                 if Value >= 0
                                   and then (Start < 0 or else Value < Start)
                                 then
                                    Start := Value;
                                 end if;
                              end;
                           end loop;
                        end if;
                        if Start >= 0 then
                           for J in 1 .. Steps - 1 loop
                              Start := Start + Ai;
                              declare
                                 Slot : constant Natural := Natural
                                   (BI.To_Integer (Start mod Big_Modulus));
                              begin
                                 if Least (Slot) < 0
                                   or else Least (Slot) >= Start
                                 then
                                    Least (Slot) := Start;
                                 else
                                    Start := Least (Slot);
                                 end if;
                              end;
                           end loop;
                        end if;
                     end;
                  end loop;
               end;
            end if;
         end;
      end loop;
      for R in Least'Range loop
         if Least (R) > Result then
            Result := Least (R);
         end if;
      end loop;
      return Result - Big_Modulus;
   end Round_Robin;
   function Frobenius_Number (Items : Int_Vector) return Optional_Big is
      Sorted : Int_Vector := Items;
      Common : BI.Big_Integer;
   begin
      if Sorted.Is_Empty then
         return Undefined;
      end if;
      Sorting.Sort (Sorted);
      if Sorted.First_Element = 1 then
         return (Defined => True, Value => BI.To_Big_Integer (-1));
      elsif Natural (Sorted.Length) < 2 then
         return Undefined;
      end if;
      Common := Sorted.First_Element;
      for I in Sorted.First_Index + 1 .. Sorted.Last_Index loop
         Common := Gcd (Common, Sorted.Element (I));
      end loop;
      if Common /= 1 then
         raise Constraint_Error with "frobenius_number: set is not coprime";
      end if;
      if Natural (Sorted.Length) = 2 then
         return (Defined => True,
                 Value => Sorted.First_Element * Sorted.Element
                   (Sorted.First_Index + 1)
                   - Sorted.First_Element
                   - Sorted.Element (Sorted.First_Index + 1));
      end if;
      if Sorted.First_Element > Max_Base then
         raise Constraint_Error
           with "frobenius_number: least element too large";
      end if;
      return (Defined => True, Value => Round_Robin (Sorted));
   end Frobenius_Number;
end Math_Prime_Util.Big.Sequences;
