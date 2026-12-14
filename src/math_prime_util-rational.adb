with Ada.Containers.Vectors;
with Interfaces;
with Math_Prime_Util.Arith.Totients;

package body Math_Prime_Util.Rational is
   use Math_Prime_Util.Int;
   use type U128;
   Undefined : constant Fraction := (0, 1, False);

   function Contfrac (Num : I128; Den : U64) return Coefficients is
      A : I128 := Num;
      B : I128 := I128 (Den);
      Q, R : I128;
      Terms : Coefficients (1 .. 128);
      Last : Natural := 0;
   begin
      if Den = 0 then
         raise Constraint_Error;
      end if;
      if Num < 0 then
         declare
            Positive_Terms : constant Coefficients := Contfrac (-Num, Den);
            L : constant Positive := Positive_Terms'Length;
         begin
            if L = 1 then
               return [-Positive_Terms (1)];
            elsif Positive_Terms (2) = 1 then
               Terms (1) := -Positive_Terms (1) - 1;
               Terms (2) := Positive_Terms (3) + 1;
               Terms (3 .. L - 1) := Positive_Terms (4 .. L);
               return Terms (1 .. L - 1);
            else
               Terms (1) := -Positive_Terms (1) - 1;
               Terms (2) := 1;
               Terms (3) := Positive_Terms (2) - 1;
               Terms (4 .. L + 1) := Positive_Terms (3 .. L);
               return Terms (1 .. L + 1);
            end if;
         end;
      end if;
      while B > 0 loop
         Q := A / B;
         R := A rem B;
         if R < 0 then
            Q := Q - 1;
            R := R + B;
         end if;
         Last := Last + 1;
         Terms (Last) := Q;
         A := B;
         B := R;
      end loop;
      return Terms (1 .. Last);
   end Contfrac;

   function Convergents (Terms : Coefficients) return Fraction_Array is
      Result : Fraction_Array (Terms'Range);
      P0 : I128 := 0;
      P1 : I128 := 1;
      Q0 : U64 := 1;
      Q1 : U64 := 0;
      P2 : I128;
      Q2 : U128;
   begin
      for I in Terms'Range loop
         if (I /= Terms'First and then Terms (I) <= 0)
           or else abs Terms (I) > I128 (U64'Last)
         then
            return [Terms'Range => Undefined];
         end if;
         --  Check before multiplication to retain native overflow semantics.
         if P1 /= 0 and then abs Terms (I) >
           (I128 (U64'Last) - abs P0) / abs P1
         then
            return [Terms'Range => Undefined];
         end if;
         P2 := Terms (I) * P1 + P0;
         Q2 := U128 (abs Terms (I)) * U128 (Q1) + U128 (Q0);
         if Q2 > U128 (U64'Last) then
            return [Terms'Range => Undefined];
         end if;
         Result (I) := (P2, U64 (Q2), True);
         P0 := P1;
         P1 := P2;
         Q0 := Q1;
         Q1 := U64 (Q2);
      end loop;
      return Result;
   end Convergents;

   function From_Contfrac (Terms : Coefficients) return Fraction is
      Values : constant Fraction_Array := Convergents (Terms);
   begin
      if Values'Length = 0 then
         return (0, 1, True);
      end if;
      return Values (Values'Last);
   end From_Contfrac;

   function Bestrational (X : Long_Long_Float; Bound : U64) return Fraction is
      A, P0, Q0, P1, Q1, P2, Q2, Limit, PS, QS : U64;
      V : constant Long_Long_Float := abs X;
      R, Inverse : Long_Long_Float;
      Max : constant Long_Long_Float := Long_Long_Float (U64'Last);
   begin
      if Bound = 0 or else not (V < Max) then
         return Undefined;
      end if;
      P0 := 1;
      Q0 := 0;
      P1 := U64 (Long_Long_Float'Truncation (V));
      Q1 := 1;
      R := V - Long_Long_Float (P1);
      while R > 0.0 loop
         Inverse := 1.0 / R;
         if not (Inverse < Max) then
            return Undefined;
         end if;
         A := U64 (Long_Long_Float'Truncation (Inverse));
         R := Inverse - Long_Long_Float (A);
         if A = 0 then
            return Undefined;
         end if;
         Limit := (Bound - Q0) / Q1;
         if A > Limit then
            if Limit >= 1 then
               if P1 /= 0 and then Limit > (U64'Last - P0) / P1 then
                  return Undefined;
               end if;
               PS := Limit * P1 + P0;
               QS := Limit * Q1 + Q0;
               if abs (Long_Long_Float (PS) - V * Long_Long_Float (QS))
                 * Long_Long_Float (Q1) <
                 abs (Long_Long_Float (P1) - V * Long_Long_Float (Q1))
                 * Long_Long_Float (QS)
               then
                  P1 := PS;
                  Q1 := QS;
               end if;
            end if;
            exit;
         end if;
         Q2 := A * Q1 + Q0;
         if P1 > U64'Last / A or else A * P1 > U64'Last - P0 then
            return Undefined;
         end if;
         P2 := A * P1 + P0;
         P0 := P1;
         Q0 := Q1;
         P1 := P2;
         Q1 := Q2;
      end loop;
      return ((if X < 0.0 then -I128 (P1) else I128 (P1)), Q1, True);
   end Bestrational;

   function Next_Calkin_Wilf (Num, Den : U64) return Fraction is
      R, NR, DR : U64;
   begin
      if Num = 0 or else Den = 0 or else Gcd (Num, Den) /= 1 then
         return Undefined;
      end if;
      if Num < Den then
         return (I128 (Den), Den - Num, True);
      elsif Den = 1 then
         if Num = U64'Last then
            return Undefined;
         end if;
         return (1, Num + 1, True);
      end if;
      R := Num mod Den;
      NR := Num - R;
      DR := Den - R;
      if NR > U64'Last - DR then
         return Undefined;
      end if;
      return (I128 (Den), NR + DR, True);
   end Next_Calkin_Wilf;

   function Calkin_Wilf_N (Num, Den : U64) return U64 is
      CF : Coefficients := Contfrac (I128 (Num), Den);
      N : U64 := 0;
      Shift : Natural := 0;
      Bit : Boolean := True;
   begin
      if Num = 0 or else Den = 0 or else Gcd (Num, Den) /= 1 then
         raise Constraint_Error;
      end if;
      CF (CF'Last) := CF (CF'Last) - 1;
      for A of CF loop
         if A >= I128 (64 - Shift) then
            return 0;
         end if;
         for J in 1 .. Natural (A) loop
            if Bit then
               N := N or Interfaces.Shift_Left (U64 (1), Shift);
            end if;
            Shift := Shift + 1;
         end loop;
         Bit := not Bit;
      end loop;
      return N or Interfaces.Shift_Left (U64 (1), Shift);
   end Calkin_Wilf_N;

   function Stern_Brocot_N (Num, Den : U64) return U64 is
      M : U64 := Calkin_Wilf_N (Num, Den);
      N : U64 := 1;
   begin
      if M = 0 then
         return 0;
      end if;
      while M > 1 loop
         N := 2 * N + (M and 1);
         M := M / 2;
      end loop;
      return N;
   end Stern_Brocot_N;

   function Nth_Calkin_Wilf (N : U64) return Fraction is
      P : U64 := 0;
      Q : U64 := 1;
      Mask : U64 := 1;
   begin
      if N = 0 then
         raise Constraint_Error;
      end if;
      while Mask <= N / 2 loop
         Mask := Mask * 2;
      end loop;
      while Mask > 0 loop
         if (N and Mask) /= 0 then
            P := P + Q;
         else
            Q := Q + P;
         end if;
         Mask := Mask / 2;
      end loop;
      return (I128 (P), Q, True);
   end Nth_Calkin_Wilf;

   function Nth_Stern_Brocot (N : U64) return Fraction is
      M : U64 := N;
      P : U64 := 1;
      Q : U64 := 1;
   begin
      if N = 0 then
         raise Constraint_Error;
      end if;
      while M > 1 loop
         if M mod 2 = 1 then
            P := P + Q;
         else
            Q := Q + P;
         end if;
         M := M / 2;
      end loop;
      return (I128 (P), Q, True);
   end Nth_Stern_Brocot;

   function Next_Stern_Brocot (Num, Den : U64) return Fraction is
      Index : U64;
   begin
      if Num = 0 or else Den = 0 or else Gcd (Num, Den) /= 1 then
         return Undefined;
      end if;
      if Den = 1 then
         if Num = U64'Last then
            return Undefined;
         end if;
         return (1, Num + 1, True);
      end if;
      Index := Stern_Brocot_N (Num, Den);
      if Index = 0 or else Index = U64'Last then
         return Undefined;
      end if;
      return Nth_Stern_Brocot (Index + 1);
   end Next_Stern_Brocot;

   function Nth_Stern_Diatomic (N : U64) return U64 is
      M : U64 := N;
      P : U64 := 0;
      Q : U64 := 1;
   begin
      while M > 0 loop
         if M mod 2 = 1 then
            P := P + Q;
         else
            Q := Q + P;
         end if;
         M := M / 2;
      end loop;
      return P;
   end Nth_Stern_Diatomic;

   function Next_Farey (N, Num, Den : U64) return Fraction is
      P : U64 := Num;
      Q : U64 := Den;
      G, R, Tail, H : U64;
      B : Bezout_Result;
   begin
      if N = 0 or else P >= Q then
         return Undefined;
      end if;
      G := Gcd (P, Q);
      P := P / G;
      Q := Q / G;
      if Q > N then
         return Undefined;
      end if;
      B := Gcdext (I128 (P), I128 (Q));
      if B.X <= 0 then
         R := U64 (-B.X);
         Tail := U64 (B.Y);
      else
         R := Q - U64 (B.X);
         if -B.Y > I128 (P) then
            return Undefined;
         end if;
         Tail := P - U64 (-B.Y);
      end if;
      H := (N - R) / Q;
      return (I128 (H * P + Tail), H * Q + R, True);
   end Next_Farey;

   --  rational.c: farey_rank. The sieve of the C method on a workspace of
   --  N + 1 words of 32 bits (uint32_t count[]). The workspace is a vector
   --  of blocks of 4 MiB on the heap: the vector releases it on return and
   --  when an exception is raised, so no table that grows with N is a
   --  stack object and no Unchecked_Deallocation is needed. One vector
   --  holds at most 2**31-1 blocks, so the blocks keep the table below
   --  that bound for every N <= 2**32-1.
   Block_Bits : constant := 20;
   Block_Size : constant := 2 ** Block_Bits;
   type Block is array (0 .. Block_Size - 1) of Interfaces.Unsigned_32;
   package Block_Vectors is new Ada.Containers.Vectors (Natural, Block);

   function Rank_Sieve
     (N, Num, Den : U64; Table : in out Block_Vectors.Vector) return U64;
   function Rank_Sieve
     (N, Num, Den : U64; Table : in out Block_Vectors.Vector) return U64
   is
      use type Interfaces.Unsigned_32;
      Blocks : constant Natural := Natural ((N + Block_Size) / Block_Size);
      Sum : U64 := 1;
      Item : Interfaces.Unsigned_32;
      J, Base, Stop : U64;
   begin
      for B in 0 .. Blocks - 1 loop
         declare
            Ref : constant Block_Vectors.Reference_Type := Table.Reference (B);
         begin
            Base := U64 (B) * Block_Size;
            Stop := U64'Min (N, Base + Block_Size - 1);
            for I in Base .. Stop loop
               Ref.Element.all (Natural (I - Base)) :=
                 (if I < 2 then 0
                  else Interfaces.Unsigned_32 ((I * Num - 1) / Den));
            end loop;
         end;
      end loop;
      for B in 0 .. Blocks - 1 loop
         declare
            Ref : constant Block_Vectors.Reference_Type := Table.Reference (B);
            First : constant U64 := U64'Max (2, U64 (B) * Block_Size);
            Last : constant U64 :=
              U64'Min (N, U64 (B) * Block_Size + Block_Size - 1);
         begin
            Base := U64 (B) * Block_Size;
            for I in First .. Last loop
               Item := Ref.Element.all (Natural (I - Base));
               J := 2 * I;
               while J <= N loop
                  declare
                     Target : constant Block_Vectors.Reference_Type :=
                       Table.Reference (Natural (J / Block_Size));
                     Origin : constant U64 := (J / Block_Size) * Block_Size;
                     Limit : constant U64 :=
                       U64'Min (N, Origin + Block_Size - 1);
                  begin
                     while J <= Limit loop
                        Target.Element.all (Natural (J - Origin)) :=
                          Target.Element.all (Natural (J - Origin)) - Item;
                        J := J + I;
                     end loop;
                  end;
               end loop;
               Sum := Sum + U64 (Item);
            end loop;
         end;
      end loop;
      return Sum;
   end Rank_Sieve;

   function Farey_Rank (N : U64; Num, Den : U64) return U64 is
      Table : Block_Vectors.Vector;
   begin
      if N = 0 or else Den = 0 or else Num = 0 then
         return 0;
      end if;
      if Num > Den then
         return Farey_Rank (N, 1, 1) + 1;
      end if;
      Table.Set_Length
        (Ada.Containers.Count_Type ((N + Block_Size) / Block_Size));
      return Rank_Sieve (N, Num, Den, Table);
   end Farey_Rank;

   function Farey_Rank (N : Natural; Num, Den : U64) return U64 is
   begin
      return Farey_Rank (U64 (N), Num, Den);
   end Farey_Rank;

   function Farey_Len (N : U64) return Optional_U64 is
      --  Beyond this order the summatory totient alone exceeds U64.
      --  Avoid allocating Sumtotient workspace for huge undefined inputs.
      Sum : U128;
   begin
      if N > 7_790_208_950 then
         return (Defined => False);
      end if;
      Sum := Arith.Totients.Sumtotient (N);
      if Sum >= U128 (U64'Last) then
         return (Defined => False);
      end if;
      return (True, U64 (Sum) + 1);
   end Farey_Len;

   --  rational.c: kth_farey. Binary search on Farey_Rank over the points
   --  A/N (an estimate from K / Farey_Len and one probe near it narrow the
   --  range first), then a walk of Next_Farey from the found point.
   function Farey_Nth (N, K : U64) return Fraction is
      Len : constant U64 := Farey_Len (N).Value;
      Step : constant U64 := (N + 8191) / 8192;
      Lo : U64 := 1;
      Hi : U64 := N;
      Count : U64 := 1;
      Probe : U64;
      Result : Fraction;
      procedure Try (A : U64);
      procedure Try (A : U64) is
         R : constant U64 := Farey_Rank (N, A, N);
      begin
         if R <= K then
            Lo := A;
            Count := R;
         else
            Hi := A - 1;
         end if;
      end Try;
   begin
      if K = 0 then
         return (0, 1, True);
      elsif K = 1 then
         return (1, N, True);
      end if;
      Probe := U64 (U128 (K) * U128 (N) / U128 (Len));
      Probe := U64'Min (U64'Max (Probe, 2), N - 1);
      if Probe > Lo and then Probe < Hi then
         Try (Probe);
         Probe := (if Lo = Probe
                   then U64'Min (Hi, Probe + Step)
                   else U64'Max (Lo, Hi - U64'Min (Hi - Lo, Step)));
         if Probe > Lo and then Probe < Hi then
            Try (Probe);
         end if;
      end if;
      while Lo < Hi loop
         Try (Lo + (Hi - Lo + 1) / 2);
      end loop;
      if Lo = N then
         return (1, 1, True);
      end if;
      declare
         G : constant U64 := Gcd (Lo, N);
      begin
         Result := (I128 (Lo / G), N / G, True);
      end;
      for I in U64 range 1 .. K - Count loop
         Result := Next_Farey (N, U64 (Result.Num), Result.Den);
      end loop;
      return Result;
   end Farey_Nth;

   function Farey (N : Positive) return Fraction_Array is
      Len : constant U64 := Farey_Rank (U64 (N), 1, 1) + 1;
      Result : Fraction_Array (1 .. Natural (Len));
      P0 : U64 := 0;
      Q0 : U64 := 1;
      P1 : U64 := 1;
      Q1 : U64 := U64 (N);
      J, P2, Q2 : U64;
   begin
      for I in Result'Range loop
         Result (I) := (I128 (P0), Q0, True);
         exit when I = Result'Last;
         J := (Q0 + U64 (N)) / Q1;
         P2 := J * P1 - P0;
         Q2 := J * Q1 - Q0;
         P0 := P1;
         Q0 := Q1;
         P1 := P2;
         Q1 := Q2;
      end loop;
      return Result;
   end Farey;
   function Calkin_Wilf_N_Checked (Num, Den : U64)
      return Math_Prime_Util.Int.Optional_U64 is
   begin
      if Num = 0 or else Den = 0 or else Gcd (Num, Den) /= 1 then
         return (Defined => False);
      end if;
      declare
         N : constant U64 := Calkin_Wilf_N (Num, Den);
      begin
         return (if N = 0 then (Defined => False)
                 else (Defined => True, Value => N));
      end;
   end Calkin_Wilf_N_Checked;
   function Stern_Brocot_N_Checked (Num, Den : U64)
      return Math_Prime_Util.Int.Optional_U64 is
   begin
      if Num = 0 or else Den = 0 or else Gcd (Num, Den) /= 1 then
         return (Defined => False);
      end if;
      declare
         N : constant U64 := Stern_Brocot_N (Num, Den);
      begin
         return (if N = 0 then (Defined => False)
                 else (Defined => True, Value => N));
      end;
   end Stern_Brocot_N_Checked;
end Math_Prime_Util.Rational;
