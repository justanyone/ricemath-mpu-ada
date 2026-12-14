with Ada.Containers.Vectors;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Arith.Totients;
package body Math_Prime_Util.Big.Rational is
   package Ar renames Math_Prime_Util.Big.Arith;
   subtype Big is BI.Big_Integer;
   use type U64;

   --  Largest order that takes the table of Mertens values; above it each
   --  group asks the native Mertens function, as PP.pm does.
   Table_Limit : constant := 1_000_000;

   package Count_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Integer);

   function Min (A, B : Big) return Big;
   function Min (A, B : Big) return Big is (if A < B then A else B);

   --  2**E for a big exponent; an exponent beyond Natural is out of range.
   function Pow2 (E : Big) return Big;

   function Pow2 (E : Big) return Big is
   begin
      if E > BI.To_Big_Integer (Natural'Last) then
         raise Constraint_Error with "bit run too long";
      end if;
      return 2 ** Natural (BI.To_Integer (E));
   end Pow2;

   --  rational.c: contfrac. Euclidean quotients of nonnegative inputs
   --  (PP.pm: _rational_cfrac with truncating division).
   function Quotients (Num, Den : Big) return Int_Vector
     with Pre => Num >= 0 and then Den > 0;

   function Quotients (Num, Den : Big) return Int_Vector is
      A : Big := Num;
      B : Big := Den;
      R : Big;
      Result : Int_Vector;
   begin
      while B > 0 loop
         Result.Append (A / B);
         R := A rem B;
         A := B;
         B := R;
      end loop;
      return Result;
   end Quotients;

   --  PP.pm: _negcfrac. The continued fraction of -x from that of x.
   function Negated (CF : Int_Vector) return Int_Vector
     with Pre => not CF.Is_Empty;

   function Negated (CF : Int_Vector) return Int_Vector is
      Neg0 : constant Big := -CF.Element (1);
      Result : Int_Vector;
      Next : Positive;
   begin
      if CF.Last_Index = 1 then
         Result.Append (Neg0);
         return Result;
      end if;
      --  A last term of a longer fraction is two or more, so a second term
      --  of one always has a third behind it.
      if CF.Element (2) = 1 then
         Result.Append (Neg0 - 1);
         Result.Append (CF.Element (3) + 1);
         Next := 4;
      else
         Result.Append (Neg0 - 1);
         Result.Append (1);
         Result.Append (CF.Element (2) - 1);
         Next := 3;
      end if;
      for I in Next .. CF.Last_Index loop
         Result.Append (CF.Element (I));
      end loop;
      return Result;
   end Negated;

   function Contfrac (Num, Den : BI.Big_Integer) return Int_Vector is
      CF : constant Int_Vector := Quotients (abs Num, Den);
   begin
      return (if Num >= 0 then CF else Negated (CF));
   end Contfrac;

   function Convergents (Terms : Int_Vector) return Int_Vector is
      Result : Int_Vector;
      P0 : Big := 1;
      Q0 : Big := 0;
      P1 : Big;
      Q1 : Big := 1;
      P2 : Big;
      Q2 : Big;
   begin
      if Terms.Is_Empty then
         return Result;
      end if;
      P1 := Terms.Element (1);
      Result.Append (P1);
      Result.Append (Q1);
      for I in 2 .. Terms.Last_Index loop
         P2 := Terms.Element (I) * P1 + P0;
         Q2 := Terms.Element (I) * Q1 + Q0;
         Result.Append (P2);
         Result.Append (Q2);
         P0 := P1;
         Q0 := Q1;
         P1 := P2;
         Q1 := Q2;
      end loop;
      return Result;
   end Convergents;

   function From_Contfrac (Terms : Int_Vector) return Fraction is
      A0 : Big := 1;
      A1 : Big;
      B0 : Big := 0;
      B1 : Big := 1;
      T : Big;
   begin
      if Terms.Is_Empty then
         return (Num => 0, Den => 1);
      end if;
      A1 := Terms.Element (1);
      for I in 2 .. Terms.Last_Index loop
         T := A1;
         A1 := Terms.Element (I) * A1 + A0;
         A0 := T;
         T := B1;
         B1 := Terms.Element (I) * B1 + B0;
         B0 := T;
      end loop;
      return (Num => A1, Den => B1);
   end From_Contfrac;

   --  PP.pm: calkin_wilf_n and stern_brocot_n share the bit counting. The
   --  index is the binary number 1 followed by runs of equal bits, one run
   --  per quotient (the last one reduced by one); a run is made of ones for
   --  an even term position. Calkin-Wilf reads the terms from the last
   --  to the first, Stern-Brocot from the first to the last.
   function Tree_Index (Num, Den : Big; Reverse_Order : Boolean) return Big
     with Pre => Num > 0 and then Den > 0;

   function Tree_Index (Num, Den : Big; Reverse_Order : Boolean) return Big is
      CF : Int_Vector := Quotients (Num, Den);
      Total : Big := 0;
      Result : Big := 1;

      --  Append one run of bits for the term at one-based position I.
      procedure Run (I : Positive);

      procedure Run (I : Positive) is
         Length : constant Big := CF.Element (I);
         Ones : Big;
      begin
         if Length > 0 then
            Ones := Pow2 (Length);
            Result := Result * Ones + (if I mod 2 = 1 then Ones - 1 else 0);
         end if;
      end Run;
   begin
      for I in 1 .. CF.Last_Index loop
         Total := Total + CF.Element (I);
      end loop;
      --  PP.pm croaks when the index has more than SINTMAX bits.
      if Total > 2 ** 63 - 1 then
         raise Constraint_Error with "too many bits in output";
      end if;
      CF.Replace_Element (CF.Last_Index, CF.Element (CF.Last_Index) - 1);
      if Reverse_Order then
         for I in reverse 1 .. CF.Last_Index loop
            Run (I);
         end loop;
      else
         for I in 1 .. CF.Last_Index loop
            Run (I);
         end loop;
      end if;
      return Result;
   end Tree_Index;

   function Calkin_Wilf_N (Num, Den : BI.Big_Integer) return BI.Big_Integer is
     (Tree_Index (Num, Den, Reverse_Order => True));

   function Stern_Brocot_N (Num, Den : BI.Big_Integer) return BI.Big_Integer is
     (Tree_Index (Num, Den, Reverse_Order => False));

   function Next_Calkin_Wilf (Num, Den : BI.Big_Integer) return Fraction is
     (Num => Den, Den => 2 * Den * (Num / Den) + Den - Num);

   function Next_Stern_Brocot (Num, Den : BI.Big_Integer) return Fraction is
     (Nth_Stern_Brocot (Stern_Brocot_N (Num, Den) + 1));

   --  PP.pm: nth_calkin_wilf and nth_stern_diatomic walk the bits of N from
   --  the high end: a one bit makes the second entry the sum of both, a zero
   --  bit makes the first entry the sum.
   procedure Walk_Bits (N : Big; M0, M1 : out Big)
     with Pre => N >= 0;

   procedure Walk_Bits (N : Big; M0, M1 : out Big) is
      Rest : Big := N;
      Power : Big := 1;
   begin
      M0 := 1;
      M1 := 0;
      while Power * 2 <= N loop
         Power := Power * 2;
      end loop;
      while Power > 0 loop
         if Rest >= Power then
            Rest := Rest - Power;
            M1 := M0 + M1;
         else
            M0 := M0 + M1;
         end if;
         Power := Power / 2;
      end loop;
   end Walk_Bits;

   function Nth_Calkin_Wilf (N : BI.Big_Integer) return Fraction is
      M0, M1 : Big;
   begin
      Walk_Bits (N, M0, M1);
      return (Num => M1, Den => M0);
   end Nth_Calkin_Wilf;

   function Nth_Stern_Brocot (N : BI.Big_Integer) return Fraction is
      M0 : Big := 1;
      M1 : Big := 1;
      Rest : Big := N;
   begin
      --  The first step is the leading one bit; the others, low to high,
      --  leave out the leading bit.
      while Rest > 1 loop
         if Rest mod 2 = 1 then
            M1 := M0 + M1;
         else
            M0 := M0 + M1;
         end if;
         Rest := Rest / 2;
      end loop;
      return (Num => M1, Den => M0);
   end Nth_Stern_Brocot;

   function Nth_Stern_Diatomic (N : BI.Big_Integer) return BI.Big_Integer is
      M0, M1 : Big;
   begin
      Walk_Bits (N, M0, M1);
      return M1;
   end Nth_Stern_Diatomic;

   --  The first member of the Farey sequence of order N above P / Q, for a
   --  reduced P / Q with Q above N (so not a member) and P / Q below one.
   --  PP.pm takes the member whose index is farey_rank (N, P / Q); this
   --  descends the Stern-Brocot tree between 0/1 and 1/1 instead, in runs of
   --  equal turns, and stops when the mediant denominator exceeds N. The
   --  two bounds are then neighbours in the sequence, so the upper one is
   --  the answer. The run length is the largest one that keeps the bound
   --  on its side of P / Q and its denominator at most N.
   function Successor (N, P, Q : Big) return Fraction
     with Pre => N > 0 and then P > 0 and then Q > N and then P < Q;

   function Successor (N, P, Q : Big) return Fraction is
      LP : Big := 0;
      LQ : Big := 1;
      RP : Big := 1;
      RQ : Big := 1;
      Below, Above, K : Big;
   begin
      while LQ + RQ <= N loop
         Below := P * LQ - LP * Q;
         Above := RP * Q - P * RQ;
         if Below > Above then
            K := Min ((N - LQ) / RQ, (Below - 1) / Above);
            LP := LP + K * RP;
            LQ := LQ + K * RQ;
         else
            K := Min ((N - RQ) / LQ, (Above - 1) / Below);
            RP := RP + K * LP;
            RQ := RQ + K * LQ;
         end if;
      end loop;
      return (Num => RP, Den => RQ);
   end Successor;

   function Next_Farey (N, Num, Den : BI.Big_Integer) return Optional_Fraction
   is
      G : Big;
      P, Q, U, D : Big;
   begin
      if Num >= Den then
         return Undefined_Fraction;
      end if;
      G := Ar.Gcd (Num, Den);
      P := Num / G;
      Q := Den / G;
      if Q > N then
         return (Defined => True, Value => Successor (N, P, Q));
      end if;
      --  P / Q is a member: with U * P + V * Q = 1, the next member has the
      --  denominator D = N - (N + U) mod Q and the numerator (D * P + 1) / Q.
      U := Ar.Gcdext (P, Q).X;
      D := N - (N + U) mod Q;
      return (Defined => True,
              Value => (Num => (D * P + 1) / Q, Den => D));
   end Next_Farey;

   --  PP.pm: _floor_sum. The sum of floor ((A * I + B) / M) for I in
   --  0 .. N - 1, by the Euclidean reduction.
   function Floor_Sum (N0, M0, A0, B0 : Big) return Big
     with Pre => N0 >= 0 and then M0 > 0 and then A0 >= 0 and then B0 >= 0;

   function Floor_Sum (N0, M0, A0, B0 : Big) return Big is
      N : Big := N0;
      M : Big := M0;
      A : Big := A0;
      B : Big := B0;
      Sum : Big := 0;
      Y, T : Big;
   begin
      while N > 0 loop
         if A >= M then
            Sum := Sum + N * (N - 1) / 2 * (A / M);
            A := A rem M;
         end if;
         if B >= M then
            Sum := Sum + N * (B / M);
            B := B rem M;
         end if;
         Y := A * N + B;
         exit when Y < M;
         N := Y / M;
         B := Y rem M;
         T := M;
         M := A;
         A := T;
      end loop;
      return Sum;
   end Floor_Sum;

   function Farey_Rank (N, Num, Den : BI.Big_Integer) return BI.Big_Integer is
      Order : constant U64 := To_U64 (N);
      G, P, Q : Big;
      Sum : Big := 1;
      Lo : U64 := 1;
      Hi : U64;
      V : U64 := 1;
      Mu_Sum : Integer := 0;
      Table : Count_Vectors.Vector;

      --  Add the group of divisors Lo .. Hi, which all give the quotient V.
      procedure Group;

      procedure Group is
         Floor_Total : Big;
      begin
         if Mu_Sum /= 0 then
            Floor_Total := Floor_Sum (To_Big (V), Q, P, P - 1);
            Sum := Sum + BI.To_Big_Integer (Mu_Sum) * Floor_Total;
         end if;
      end Group;
   begin
      if Num = 0 then
         return 0;
      end if;
      if Num >= Den then
         declare
            Length : constant Big :=
              1 + To_Big (Math_Prime_Util.Arith.Totients.Sumtotient (Order));
         begin
            return (if Num = Den then Length - 1 else Length);
         end;
      end if;
      G := Ar.Gcd (Num, Den);
      P := Num / G;
      Q := Den / G;
      --  Mobius inversion: one plus the sum over d of mu (d) times the sum
      --  over m up to N / d of floor ((P * m - 1) / Q), grouped by N / d.
      if Order <= Table_Limit then
         declare
            Signs : constant Math_Prime_Util.Arith.Sign_Vectors.Vector :=
              Math_Prime_Util.Arith.Moebius_Range (1, Order);
            Run : Integer := 0;
         begin
            Table.Append (0);
            for S of Signs loop
               Run := Run + S;
               Table.Append (Run);
            end loop;
         end;
      end if;
      loop
         V := Order / Lo;
         Hi := Order / V;
         if Order <= Table_Limit then
            Mu_Sum := Table (Natural (Hi)) - Table (Natural (Lo - 1));
         else
            Mu_Sum := Integer
              (Math_Prime_Util.Arith.Mertens (Lo, Hi));
         end if;
         Group;
         exit when Hi = Order;
         Lo := Hi + 1;
      end loop;
      return Sum;
   end Farey_Rank;
end Math_Prime_Util.Big.Rational;
