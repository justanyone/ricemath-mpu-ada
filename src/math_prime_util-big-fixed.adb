with Math_Prime_Util.Big.Arith;
package body Math_Prime_Util.Big.Fixed is
   Ten : constant BI.Big_Integer := BI.To_Big_Integer (10);
   function Digit_Count (N : BI.Big_Integer) return Positive is
     (Image (BI.Big_Integer'(abs N))'Length);
   function From_Text (Text : String) return Fixed is
      Dot : Natural := 0;
      Neg : constant Boolean :=
        Text'Length > 0 and then Text (Text'First) = '-';
      First : constant Positive :=
        (if Neg then Text'First + 1 else Text'First);
   begin
      for I in First .. Text'Last loop
         if Text (I) = '.' then
            Dot := I;
         end if;
      end loop;
      declare
         Whole : constant String :=
           (if Dot = 0 then Text (First .. Text'Last)
            else Text (First .. Dot - 1));
         Frac : constant String :=
           (if Dot = 0 then "" else Text (Dot + 1 .. Text'Last));
         Pad : constant String (1 .. Scale_Digits) := (others => '0');
         Kept : constant String :=
           (if Frac'Length >= Scale_Digits
            then Frac (Frac'First .. Frac'First + Scale_Digits - 1)
            else Frac & Pad (1 .. Scale_Digits - Frac'Length));
         V : constant BI.Big_Integer := Value (Whole & Kept);
      begin
         return (if Neg then -V else V);
      end;
   end From_Text;
   function Scale_Unit (Scale : Positive) return BI.Big_Integer is
     (if Scale = Scale_Digits then Unit else Ten ** Scale);
   function Mul (A, B : Fixed; Scale : Positive := Scale_Digits) return Fixed
   is (A * B / Scale_Unit (Scale));
   function Div (A, B : Fixed; Scale : Positive := Scale_Digits) return Fixed
   is (A * Scale_Unit (Scale) / B);
   function Round_Sig (F : Fixed; Digits_Kept : Positive) return Fixed is
      M : constant BI.Big_Integer := abs F;
      N : Positive;
   begin
      if F = 0 then
         return F;
      end if;
      N := Digit_Count (M);
      if N <= Digits_Kept then
         return F;
      end if;
      declare
         P : constant BI.Big_Integer := Ten ** (N - Digits_Kept);
         Q : BI.Big_Integer := M / P;
         R : constant BI.Big_Integer := M rem P;
         H : constant BI.Big_Integer := P / 2;
      begin
         if R > H or else (R = H and then Q rem 2 = 1) then
            Q := Q + 1;
         end if;
         return (if F < 0 then -(Q * P) else Q * P);
      end;
   end Round_Sig;
   function Atanh (Z : Fixed; Scale : Positive) return Fixed;
   function Atan_Inv (Q : Positive) return Fixed;
   --  atanh (Z) for a Z at Scale places with |Z| < 1/2, by its odd power
   --  series.
   function Atanh (Z : Fixed; Scale : Positive) return Fixed is
      Z2 : constant Fixed := Mul (Z, Z, Scale);
      Term : Fixed := Z;
      Sum : Fixed := Z;
      K : BI.Big_Integer := 3;
   begin
      loop
         Term := Mul (Term, Z2, Scale);
         exit when Term = 0;
         Sum := Sum + Term / K;
         K := K + 2;
      end loop;
      return Sum;
   end Atanh;
   --  atan (1 / Q) for an integer Q > 1, by its alternating series.
   function Atan_Inv (Q : Positive) return Fixed is
      QQ : constant BI.Big_Integer := BI.To_Big_Integer (Q * Q);
      Term : Fixed := Unit / BI.To_Big_Integer (Q);
      Sum : Fixed := Term;
      K : BI.Big_Integer := 3;
      Negative : Boolean := True;
   begin
      loop
         Term := Term / QQ;
         exit when Term = 0;
         Sum := (if Negative then Sum - Term / K else Sum + Term / K);
         Negative := not Negative;
         K := K + 2;
      end loop;
      return Sum;
   end Atan_Inv;
   Ln_Two : constant Fixed := 2 * Atanh (Unit / 3, Scale_Digits);
   Pi_Value : constant Fixed := 4 * (4 * Atan_Inv (5) - Atan_Inv (239));
   --  Euler-Mascheroni constant, 100 decimals (a mathematical constant).
   Euler_Value : constant Fixed := From_Text
     ("0.57721566490153286060651209008240243104215933593992" &
      "35988057672348848677267776646709369470632917467495");
   function Pi return Fixed is (Pi_Value);
   function Euler return Fixed is (Euler_Value);
   function Ln (F : Fixed; Scale : Positive := Scale_Digits) return Fixed is
      U : constant BI.Big_Integer := Scale_Unit (Scale);
      M : Fixed := F;
      K : Integer := 0;
      High : constant Fixed := U * 3 / 2;
      Low : constant Fixed := U * 3 / 4;
      Log_Two : constant Fixed :=
        (if Scale = Scale_Digits then Ln_Two else 2 * Atanh (U / 3, Scale));
   begin
      while M >= High loop
         M := M / 2;
         K := K + 1;
      end loop;
      while M < Low loop
         M := M * 2;
         K := K - 1;
      end loop;
      return BI.To_Big_Integer (K) * Log_Two
        + 2 * Atanh (Div (M - U, M + U, Scale), Scale);
   end Ln;
   function Sqrt (F : Fixed) return Fixed is
     (Arith.Sqrtint (F * Unit));
   function Li (R : BI.Big_Integer) return Fixed is
      L : constant Fixed := Ln (From_Int (R));
      Term : Fixed := L;
      Sum : Fixed := L;
      N : BI.Big_Integer := 1;
   begin
      loop
         N := N + 1;
         Term := Mul (Term, L) / N;
         exit when Term = 0;
         Sum := Sum + Term / N;
      end loop;
      return Euler_Value + Ln (L) + Sum;
   end Li;
   function Li_Double_Text (R : BI.Big_Integer) return Fixed is
     (Round_Sig (Li (R), 15));
   function Min_Acc (X, Y : Number) return Natural is
     (if X.Acc = 0 then Y.Acc
      elsif Y.Acc = 0 then X.Acc
      else Natural'Min (X.Acc, Y.Acc));
   function At_Scale (N : BI.Big_Integer; Scale : Positive) return Number is
     (Make (N * Scale_Unit (Scale), Scale => Scale));
   function Op_Scale (X, Y : Number) return Positive is
     (Positive'Max (X.Scale, Y.Scale));
   function Rescale (F : Fixed; From, To : Positive) return Fixed is
     (if From = To then F
      elsif From < To then F * (Ten ** (To - From))
      else F / (Ten ** (From - To)));
   function Rounded
     (F : Fixed; Acc : Natural; Scale : Positive) return Number is
     (if Acc = 0 then Make (F, Scale => Scale)
      else Make (Round_Sig (F, Acc), Acc, Scale));
   function "+" (X, Y : Number) return Number is
     (Rounded (Rescale (X.Val, X.Scale, Op_Scale (X, Y))
               + Rescale (Y.Val, Y.Scale, Op_Scale (X, Y)),
               Min_Acc (X, Y), Op_Scale (X, Y)));
   function "-" (X, Y : Number) return Number is
     (Rounded (Rescale (X.Val, X.Scale, Op_Scale (X, Y))
               - Rescale (Y.Val, Y.Scale, Op_Scale (X, Y)),
               Min_Acc (X, Y), Op_Scale (X, Y)));
   function "*" (X, Y : Number) return Number is
      S : constant Positive := Op_Scale (X, Y);
   begin
      return Rounded
        (Mul (Rescale (X.Val, X.Scale, S),
              Rescale (Y.Val, Y.Scale, S), S), Min_Acc (X, Y), S);
   end "*";
   function "/" (X, Y : Number) return Number is
      A : constant Natural := Min_Acc (X, Y);
      S : constant Positive := Op_Scale (X, Y);
      Q : constant Fixed := Div (Rescale (X.Val, X.Scale, S),
                                 Rescale (Y.Val, Y.Scale, S), S);
   begin
      if A = 0 then
         return Make (Round_Sig (Q, Default_Digits), Scale => S);
      end if;
      return Make (Round_Sig (Q, A), A, S);
   end "/";
   function Sqrt (X : Number) return Number is
      S : constant Fixed := Sqrt (X.Val * Scale_Unit (X.Scale) / Unit);
   begin
      if X.Acc = 0 then
         return Make (Round_Sig (S, Default_Digits), Scale => X.Scale);
      end if;
      return Make (Round_Sig (S, X.Acc), X.Acc, X.Scale);
   end Sqrt;
   function Ln (X : Number; Acc : Natural := 0) return Number is
      A : constant Natural := (if Acc /= 0 then Acc else X.Acc);
      L : constant Fixed := Ln (X.Val, X.Scale);
   begin
      if A = 0 then
         return Make (Round_Sig (L, Default_Digits), Scale => X.Scale);
      end if;
      return Make (Round_Sig (L, A), A, X.Scale);
   end Ln;
   procedure Li_Asymptotic (X : in out Number; Result : out Number) is
      Base : constant Natural :=
        Natural'Max ((if X.Acc = 0 then Default_Digits else X.Acc),
                     Digit_Count (To_Int (X.Val)));
      Final : constant Natural := Base;
      Digs : constant Natural :=
        Base + Digit_Count (To_Int (Ln (X.Val))) + 1;
      --  Working scale: Scale_Digits while Digs and the guard digits fit in
      --  it (the former 100-place code path), else Digs + Guard_Digits.
      Scale : constant Positive :=
        (if Digs + Guard_Digits <= Scale_Digits then Scale_Digits
         else Digs + Guard_Digits);
      U : constant BI.Big_Integer := Scale_Unit (Scale);
      Shift : constant BI.Big_Integer := Ten ** (Scale - Scale_Digits);
      Tol : constant Fixed := U / (Ten ** Digs);
      --  Every Math::BigFloat operation of PP.pm rounds to Digs digits.
      function R (F : Fixed) return Fixed is (Round_Sig (F, Digs));
      Xw : Fixed;
      Log_X : Fixed;
      Inv_X : Fixed;
      Term : Fixed;
      Last : Fixed;
      Sum : Fixed;
   begin
      X := Make (Round_Sig (X.Val, Digs), Digs);
      Xw := X.Val * Shift;
      Log_X := R (Ln (Xw, Scale));
      Inv_X := R (Div (U, Log_X, Scale));
      Term := Inv_X;
      Sum := R (U + Term);
      for N in 2 .. 1000 loop
         Last := Term;
         Term := R (Mul (Term, R (Mul (BI.To_Big_Integer (N) * U, Inv_X,
                                       Scale)), Scale));
         exit when Term < Tol;
         if Term < Last then
            Sum := R (Sum + Term);
         else
            Sum := R (Sum - R (Div (Last, 3 * U, Scale)));
            exit;
         end if;
      end loop;
      Inv_X := R (Mul (Inv_X, Sum, Scale));
      Inv_X := R (Mul (Inv_X, Xw, Scale));
      Result := Make (Round_Sig (Inv_X, Final) / Shift, Final);
   end Li_Asymptotic;
end Math_Prime_Util.Big.Fixed;
