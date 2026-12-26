--  Affine points on an elliptic curve Y**2 = X**3 + A*X + B over Z/NZ, after
--  ECAffinePoint.pm (new, _add, _double, mul, is_infinity) of MPU 0.75. The
--  point (0, 1) stands for the point at infinity, as in ECAffinePoint.pm.
--  Big_Integers only. Used by the ECPP checks of Math_Prime_Util.Big.Proving.
private package Math_Prime_Util.Big.Proving.EC_Affine with SPARK_Mode => Off
is
   --  A point in affine coordinates; the coordinates need not be reduced.
   type Point is record
      X : BI.Big_Integer;
      Y : BI.Big_Integer;
   end record;
   --  The curve coefficients A and B, reduced modulo N, and the modulus N.
   type Curve is record
      A : BI.Big_Integer;
      B : BI.Big_Integer;
      N : BI.Big_Integer;
   end record;
   --  ECAffinePoint.pm: the point at infinity (0, 1).
   Infinity : constant Point := (X => 0, Y => 1);
   --  ECAffinePoint.pm: new. A and B are reduced modulo N.
   function Make_Curve (A, B, N : BI.Big_Integer) return Curve
     with Pre => N >= 2,
          Post => Make_Curve'Result.N = N
            and then Make_Curve'Result.A >= 0
            and then Make_Curve'Result.A < N
            and then Make_Curve'Result.B >= 0
            and then Make_Curve'Result.B < N;
   --  ECAffinePoint.pm: is_infinity; true exactly for the point (0, 1).
   function Is_Infinity (P : Point) return Boolean is
     (P.X = 0 and then P.Y = 1);
   --  ECAffinePoint.pm: _add (and _inplace_add), P1 + P2 with the chord
   --  rule. Equal X with Y1 + Y2 = 0 modulo N gives the point at infinity.
   --  A denominator that is zero modulo N gives the point at infinity, as in
   --  ECAffinePoint.pm. A denominator that is not zero modulo N but has no
   --  inverse (it shares a proper factor with N) gives the point at infinity
   --  and sets Failed: N is not prime, so no proof can use the result.
   function Add (C : Curve; P1, P2 : Point; Failed : in out Boolean)
      return Point
     with Post => (if Failed'Old then Failed);
   --  ECAffinePoint.pm: _double (and _inplace_double), 2P with the tangent
   --  rule. The denominator 2Y follows the same rules as in Add.
   function Double (C : Curve; P : Point; Failed : in out Boolean)
      return Point
     with Post => (if Failed'Old then Failed);
   --  ECAffinePoint.pm: mul, K times P by binary steps from the low bit, in
   --  the same order of adds and doubles as ECAffinePoint.pm. Zero K gives
   --  the point at infinity. Failed is set as in Add and Double.
   function Multiply
     (C : Curve; P : Point; K : BI.Big_Integer; Failed : in out Boolean)
      return Point
     with Pre => K >= 0,
          Post => (if Failed'Old then Failed);
end Math_Prime_Util.Big.Proving.EC_Affine;
