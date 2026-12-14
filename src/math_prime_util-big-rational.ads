with Math_Prime_Util.Big.Arith;

--  Unbounded rational functions, after rational.c and the "Rational maps"
--  section of PP.pm, with native Ada names. Big_Integers only, no external
--  library; every helper stays private to the body.
--  Fractions are named records; a continued fraction is an Int_Vector, and
--  the list of convergents is one flat Int_Vector of numerator and
--  denominator pairs, as the fixture prints it. MPU undef is an undefined
--  Optional_Fraction; MPU croak cases are precondition failures, and a
--  result that cannot be built (too many bits) raises Constraint_Error.
--  The farey_rank argument order follows PP.pm: order N, then the fraction.
package Math_Prime_Util.Big.Rational with SPARK_Mode => Off is
   --  A rational number Num / Den; the functions below return Den above zero.
   type Fraction is record
      Num, Den : BI.Big_Integer;
   end record;

   --  A fraction, or MPU undef.
   type Optional_Fraction (Defined : Boolean := False) is record
      case Defined is
         when True => Value : Fraction;
         when False => null;
      end case;
   end record;
   Undefined_Fraction : constant Optional_Fraction := (Defined => False);

   --  PP.pm: contfrac. Simple continued fraction of Num / Den, any sign of
   --  Num; a negative Num gives the last-term-adjusted form of PP.pm.
   --  Den must be positive (precondition). The vector is never empty.
   function Contfrac (Num, Den : BI.Big_Integer) return Int_Vector
     with Pre => Den > 0,
          Post => not Contfrac'Result.Is_Empty;

   --  PP.pm: convergents. Numerator and denominator of every convergent,
   --  flattened as p0, q0, p1, q1, and so on. Empty input gives an empty
   --  vector. Terms after the first must be positive (precondition).
   function Convergents (Terms : Int_Vector) return Int_Vector
     with Pre => (for all I in 2 .. Terms.Last_Index =>
                    Terms.Element (I) > 0),
          Post => Convergents'Result.Is_Empty = Terms.Is_Empty;

   --  PP.pm: from_contfrac. The last convergent; no terms give 0 / 1.
   --  Terms after the first must be positive (precondition).
   function From_Contfrac (Terms : Int_Vector) return Fraction
     with Pre => (for all I in 2 .. Terms.Last_Index =>
                    Terms.Element (I) > 0),
          Post => From_Contfrac'Result.Den > 0;

   --  PP.pm: next_calkin_wilf. The successor of a reduced fraction in the
   --  Calkin-Wilf sequence; the numerator of the result is Den.
   --  Positive, reduced input is required (precondition).
   function Next_Calkin_Wilf (Num, Den : BI.Big_Integer) return Fraction
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Big.Arith.Gcd (Num, Den) = 1,
          Post => Next_Calkin_Wilf'Result.Num = Den
            and then Next_Calkin_Wilf'Result.Den > 0;

   --  PP.pm: next_stern_brocot. The successor of a reduced fraction in the
   --  Stern-Brocot sequence, through its index.
   --  Positive, reduced input is required (precondition).
   function Next_Stern_Brocot (Num, Den : BI.Big_Integer) return Fraction
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Big.Arith.Gcd (Num, Den) = 1,
          Post => Next_Stern_Brocot'Result.Num > 0
            and then Next_Stern_Brocot'Result.Den > 0;

   --  PP.pm: calkin_wilf_n. The one-based index of a reduced fraction in
   --  the Calkin-Wilf sequence (the inverse of Nth_Calkin_Wilf). More than
   --  2**63-1 bits in the index raises Constraint_Error, as PP.pm croaks.
   function Calkin_Wilf_N (Num, Den : BI.Big_Integer) return BI.Big_Integer
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Big.Arith.Gcd (Num, Den) = 1,
          Post => Calkin_Wilf_N'Result >= 1
            and then (if Num = Den then Calkin_Wilf_N'Result = 1);

   --  PP.pm: stern_brocot_n. The one-based index of a reduced fraction in
   --  the Stern-Brocot sequence; limits as for Calkin_Wilf_N.
   function Stern_Brocot_N (Num, Den : BI.Big_Integer) return BI.Big_Integer
     with Pre => Num > 0 and then Den > 0
       and then Math_Prime_Util.Big.Arith.Gcd (Num, Den) = 1,
          Post => Stern_Brocot_N'Result >= 1
            and then (if Num = Den then Stern_Brocot_N'Result = 1);

   --  PP.pm: nth_calkin_wilf. The fraction at one-based index N.
   function Nth_Calkin_Wilf (N : BI.Big_Integer) return Fraction
     with Pre => N > 0,
          Post => Nth_Calkin_Wilf'Result.Num > 0
            and then Nth_Calkin_Wilf'Result.Den > 0;

   --  PP.pm: nth_stern_brocot. The fraction at one-based index N.
   function Nth_Stern_Brocot (N : BI.Big_Integer) return Fraction
     with Pre => N > 0,
          Post => Nth_Stern_Brocot'Result.Num > 0
            and then Nth_Stern_Brocot'Result.Den > 0;

   --  PP.pm: nth_stern_diatomic. Stern's diatomic sequence at the
   --  zero-based index N; the value is zero only at N = 0.
   function Nth_Stern_Diatomic (N : BI.Big_Integer) return BI.Big_Integer
     with Pre => N >= 0,
          Post => Nth_Stern_Diatomic'Result >= 0
            and then (N = 0) = (Nth_Stern_Diatomic'Result = 0);

   --  PP.pm: next_farey. The member of the Farey sequence of order N that
   --  follows Num / Den, which need not be reduced or a member. Undefined
   --  when Num >= Den. Order, numerator, denominator in the MPU order.
   --  A fraction with Den above N is a non-member, and its successor is
   --  found by a Stern-Brocot descent (see the body).
   function Next_Farey (N, Num, Den : BI.Big_Integer) return Optional_Fraction
     with Pre => N > 0 and then Num >= 0 and then Den > 0,
          Post => (Num >= Den) = (not Next_Farey'Result.Defined)
            and then (if Next_Farey'Result.Defined then
                        Next_Farey'Result.Value.Den >= 1
                        and then Next_Farey'Result.Value.Den <= N);

   --  PP.pm: farey_rank. The number of members of the Farey sequence of
   --  order N that lie strictly below Num / Den (zero for Num = 0; the
   --  length of the sequence for a fraction above one, one less for one).
   --  N must fit an unsigned 64-bit word. The work is a sum of O(sqrt (N))
   --  floor sums.
   function Farey_Rank (N, Num, Den : BI.Big_Integer) return BI.Big_Integer
     with Pre => N > 0 and then Fits_U64 (N) and then Num >= 0
       and then Den > 0,
          Post => Farey_Rank'Result >= 0
            and then (if Num = 0 then Farey_Rank'Result = 0);
end Math_Prime_Util.Big.Rational;
