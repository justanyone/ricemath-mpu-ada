with Math_Prime_Util.Big.Arith;
package body Math_Prime_Util.Big.Counts.Fixed is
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
   function Div (A, B : Fixed) return Fixed is (A * Unit / B);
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
   function Atanh (Z : Fixed) return Fixed;
   function Atan_Inv (Q : Positive) return Fixed;
   --  atanh (Z) for a Fixed Z with |Z| < 1/2, by its odd power series.
   function Atanh (Z : Fixed) return Fixed is
      Z2 : constant Fixed := Mul (Z, Z);
      Term : Fixed := Z;
      Sum : Fixed := Z;
      K : BI.Big_Integer := 3;
   begin
      loop
         Term := Mul (Term, Z2);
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
   Ln_Two : constant Fixed := 2 * Atanh (Unit / 3);
   Pi_Value : constant Fixed := 4 * (4 * Atan_Inv (5) - Atan_Inv (239));
   --  Euler-Mascheroni constant, 100 decimals (a mathematical constant).
   Euler_Value : constant Fixed := From_Text
     ("0.57721566490153286060651209008240243104215933593992" &
      "35988057672348848677267776646709369470632917467495");
   function Pi return Fixed is (Pi_Value);
   function Euler return Fixed is (Euler_Value);
   function Ln (F : Fixed) return Fixed is
      M : Fixed := F;
      K : Integer := 0;
      High : constant Fixed := Unit * 3 / 2;
      Low : constant Fixed := Unit * 3 / 4;
   begin
      while M >= High loop
         M := M / 2;
         K := K + 1;
      end loop;
      while M < Low loop
         M := M * 2;
         K := K - 1;
      end loop;
      return BI.To_Big_Integer (K) * Ln_Two
        + 2 * Atanh (Div (M - Unit, M + Unit));
   end Ln;
   function Sqrt (F : Fixed) return Fixed is
     (Arith.Sqrtint (F * Unit));
   function Li_Double_Text (R : BI.Big_Integer) return Fixed is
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
      return Round_Sig (Euler_Value + Ln (L) + Sum, 15);
   end Li_Double_Text;
   function Min_Acc (X, Y : Number) return Natural is
     (if X.Acc = 0 then Y.Acc
      elsif Y.Acc = 0 then X.Acc
      else Natural'Min (X.Acc, Y.Acc));
   function Rounded (F : Fixed; Acc : Natural) return Number is
     (if Acc = 0 then Make (F) else Make (Round_Sig (F, Acc), Acc));
   function "+" (X, Y : Number) return Number is
     (Rounded (X.Val + Y.Val, Min_Acc (X, Y)));
   function "-" (X, Y : Number) return Number is
     (Rounded (X.Val - Y.Val, Min_Acc (X, Y)));
   function "*" (X, Y : Number) return Number is
     (Rounded (Mul (X.Val, Y.Val), Min_Acc (X, Y)));
   function "/" (X, Y : Number) return Number is
      A : constant Natural := Min_Acc (X, Y);
      Q : constant Fixed := Div (X.Val, Y.Val);
   begin
      if A = 0 then
         return Make (Round_Sig (Q, Default_Digits));
      end if;
      return Make (Round_Sig (Q, A), A);
   end "/";
   function Sqrt (X : Number) return Number is
      S : constant Fixed := Sqrt (X.Val);
   begin
      if X.Acc = 0 then
         return Make (Round_Sig (S, Default_Digits));
      end if;
      return Make (Round_Sig (S, X.Acc), X.Acc);
   end Sqrt;
   function Ln (X : Number; Acc : Natural := 0) return Number is
      A : constant Natural := (if Acc /= 0 then Acc else X.Acc);
      L : constant Fixed := Ln (X.Val);
   begin
      if A = 0 then
         return Make (Round_Sig (L, Default_Digits));
      end if;
      return Make (Round_Sig (L, A), A);
   end Ln;
   procedure Li_Asymptotic (X : in out Number; Result : out Number) is
      Base : constant Natural :=
        Natural'Max ((if X.Acc = 0 then Default_Digits else X.Acc),
                     Digit_Count (To_Int (X.Val)));
      Final : constant Natural := Base;
      Digs : constant Natural :=
        Base + Digit_Count (To_Int (Ln (X.Val))) + 1;
      Tol : constant Fixed := Unit / (Ten ** Digs);
      Log_X : Number;
      Inv_X : Number;
      Term : Number;
      Last : Number;
      Sum : Number;
   begin
      X := Make (Round_Sig (X.Val, Digs), Digs);
      Log_X := Ln (X, Digs);
      Inv_X := Num (1) / Log_X;
      Term := Inv_X;
      Sum := Num (1) + Term;
      for N in 2 .. 1000 loop
         Last := Term;
         Term := Term * (Num (N) * Inv_X);
         exit when Term.Val < Tol;
         if Term.Val < Last.Val then
            Sum := Sum + Term;
         else
            Sum := Sum - Last / Num (3);
            exit;
         end if;
         Term := Make (Round_Sig (Term.Val, Digs), Digs);
      end loop;
      Inv_X := Inv_X * Sum;
      Inv_X := Inv_X * X;
      Result := Make (Round_Sig (Inv_X.Val, Final), Final);
   end Li_Asymptotic;
end Math_Prime_Util.Big.Counts.Fixed;
