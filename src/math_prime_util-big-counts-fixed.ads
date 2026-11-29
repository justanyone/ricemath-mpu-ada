--  Private decimal fixed-point arithmetic for Math_Prime_Util.Big.Counts.
--  Scale: a Fixed value V stands for the real number V / 10**100, so every
--  Fixed carries exactly 100 decimal places (Scale_Digits). Mul and Div
--  truncate toward zero at that scale; the error of one operation is below
--  10**-100. Number adds a count of significant digits (Acc, zero for none)
--  that mimics the accuracy of the Math::BigFloat values in PP.pm.
private package Math_Prime_Util.Big.Counts.Fixed with SPARK_Mode => Off is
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
   function Mul (A, B : Fixed) return Fixed is (A * B / Unit);
   function Div (A, B : Fixed) return Fixed
     with Pre => B /= 0;
   --  Round to Digits significant digits, ties to even (Math::BigFloat).
   function Round_Sig (F : Fixed; Digits_Kept : Positive) return Fixed;
   --  Natural logarithm and square root; the argument must be positive.
   function Ln (F : Fixed) return Fixed
     with Pre => F > 0;
   function Sqrt (F : Fixed) return Fixed
     with Pre => F >= 0;
   --  pi and Euler's constant at the scale.
   function Pi return Fixed;
   function Euler return Fixed;
   --  li (R) for an integer R >= 2, rounded to 15 significant digits: the
   --  text PP.pm gets from a Perl double.
   function Li_Double_Text (R : BI.Big_Integer) return Fixed
     with Pre => R >= 2;
   type Number is record
      Val : BI.Big_Integer;
      Acc : Natural := 0;
   end record;
   type Number_Array is array (Positive range <>) of Number;
   function Make (F : Fixed; Acc : Natural := 0) return Number is
     (Val => F, Acc => Acc);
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
   procedure Li_Asymptotic (X : in out Number; Result : out Number)
     with Pre => X.Val > 0;
end Math_Prime_Util.Big.Counts.Fixed;
