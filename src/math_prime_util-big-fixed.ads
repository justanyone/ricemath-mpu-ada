--  Private decimal fixed-point arithmetic for the Big units that follow the
--  Math::BigFloat code of PP.pm (Big.Counts and Big.Family_Bounds).
--  Scale: a Fixed value V stands for the real number V / 10**100, so every
--  Fixed carries exactly 100 decimal places (Scale_Digits). Mul and Div
--  truncate toward zero at that scale; the error of one operation is below
--  10**-100. Number adds a count of significant digits (Acc, zero for none)
--  that mimics the accuracy of the Math::BigFloat values in PP.pm.
--  Precision rule: Mul, Div and Ln take an optional Scale (decimal places,
--  default Scale_Digits) for a value V / 10**Scale. Li_Asymptotic works at
--  Scale_Digits places while its PP.pm accuracy Digs (the caller accuracy
--  plus the digits of ln X plus one) plus Guard_Digits fits in them, and at
--  Digs + Guard_Digits places above that; its result returns at
--  Scale_Digits places. Prime_Count_Approx (accuracy 2 + digits of X)
--  keeps the 100-place path below 10**84. The count-bound polynomials
--  use at least digits of X plus Guard_Digits places so that multiplying
--  by X preserves the integer part above 100 input digits.
private package Math_Prime_Util.Big.Fixed with SPARK_Mode => Off is
   Scale_Digits : constant := 100;
   Unit : constant BI.Big_Integer := BI.To_Big_Integer (10) ** Scale_Digits;
   subtype Fixed is BI.Big_Integer;
   --  PP.pm Math::BigFloat default div_scale, in significant digits.
   Default_Digits : constant := 40;
   --  Decimal digits in the magnitude of N (N = 0 has one).
   function Digit_Count (N : BI.Big_Integer) return Positive;
   --  Decimal text such as "-11.508" to Fixed; extra decimals truncate.
   function From_Text (Text : String) return Fixed;
   function From_Int (N : BI.Big_Integer) return Fixed is (N * Unit);
   --  Integer part, truncated toward zero.
   function To_Int (F : Fixed) return BI.Big_Integer is (F / Unit);
   --  Guard digits of the working scale above the PP.pm accuracy.
   Guard_Digits : constant := 10;
   --  Product and quotient of two values at Scale places.
   function Mul (A, B : Fixed; Scale : Positive := Scale_Digits) return Fixed;
   function Div (A, B : Fixed; Scale : Positive := Scale_Digits) return Fixed
     with Pre => B /= 0;
   --  Round to Digits significant digits, ties to even (Math::BigFloat).
   function Round_Sig (F : Fixed; Digits_Kept : Positive) return Fixed;
   --  Natural logarithm and square root; the argument must be positive.
   --  Ln works at Scale places, for an argument at Scale places.
   function Ln (F : Fixed; Scale : Positive := Scale_Digits) return Fixed
     with Pre => F > 0;
   function Sqrt (F : Fixed) return Fixed
     with Pre => F >= 0;
   --  pi and Euler's constant at the scale.
   function Pi return Fixed;
   function Euler return Fixed;
   --  li (R) for an integer R >= 2 at the scale: the convergent series
   --  Euler + ln ln R + the sum of (ln R)**N / (N * N!) for N >= 1.
   function Li (R : BI.Big_Integer) return Fixed
     with Pre => R >= 2;
   --  li (R) for an integer R >= 2, rounded to 15 significant digits: the
   --  text PP.pm gets from a Perl double.
   function Li_Double_Text (R : BI.Big_Integer) return Fixed
     with Pre => R >= 2;
   type Number is record
      Val : BI.Big_Integer;
      Acc : Natural := 0;
      Scale : Positive := Scale_Digits;
   end record;
   type Number_Array is array (Positive range <>) of Number;
   function Make
     (F : Fixed; Acc : Natural := 0; Scale : Positive := Scale_Digits)
      return Number is
     (Val => F, Acc => Acc, Scale => Scale);
   function At_Scale (N : BI.Big_Integer; Scale : Positive) return Number;
   function Num (Text : String) return Number is (Make (From_Text (Text)));
   function Num (N : Natural) return Number is
     (Make (From_Int (BI.To_Big_Integer (N))));
   --  Results are rounded to the smaller Acc of the operands, as
   --  Math::BigFloat does; without any Acc they are exact (Add, Sub, Mul).
   function "+" (X, Y : Number) return Number;
   function "-" (X, Y : Number) return Number;
   function "*" (X, Y : Number) return Number;
   --  Quotient, rounded to the operand Acc or to Default_Digits.
   function "/" (X, Y : Number) return Number
     with Pre => Y.Val /= 0;
   function Sqrt (X : Number) return Number
     with Pre => X.Val >= 0;
   --  Logarithm to Acc digits (zero: X.Acc, else Default_Digits).
   function Ln (X : Number; Acc : Natural := 0) return Number
     with Pre => X.Val > 0;
   --  PP.pm LogarithmicIntegral for a Math::BigFloat above 10**16: the
   --  asymptotic series. X gains the accuracy PP gives the caller's value.
   --  The working scale follows the precision rule at the top.
   procedure Li_Asymptotic (X : in out Number; Result : out Number)
     with Pre => X.Val > 0;
end Math_Prime_Util.Big.Fixed;
