with Ada.Numerics.Long_Elementary_Functions;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Fixed;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Count;
package body Math_Prime_Util.Big.Counts is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fx renames Math_Prime_Util.Big.Fixed;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nc renames Math_Prime_Util.Count;
   package LEF renames Ada.Numerics.Long_Elementary_Functions;
   function "+" (X, Y : Fx.Number) return Fx.Number renames Fx."+";
   function "-" (X, Y : Fx.Number) return Fx.Number renames Fx."-";
   function "*" (X, Y : Fx.Number) return Fx.Number renames Fx."*";
   function "/" (X, Y : Fx.Number) return Fx.Number renames Fx."/";
   Native_Index_Limit : constant BI.Big_Integer :=
     To_Big (Nc.Nth_Prime_Limit);
   Max_Prime_64 : constant BI.Big_Integer := Value ("18446744073709551557");
   Two_53 : constant BI.Big_Integer := BI.To_Big_Integer (2) ** 53;
   --  PP.pm Mtoint on a Math::BigFloat: truncate toward zero.
   function Truncated (X : Fx.Number) return BI.Big_Integer is
     (X.Val / (BI.To_Big_Integer (10) ** X.Scale));
   function Is_Polygonal (N, K : BI.Big_Integer) return Boolean is
      D : BI.Big_Integer;
   begin
      if N < 0 then
         return False;
      elsif N <= 1 then
         return True;
      end if;
      D := N * (8 * K - 16) + (K - 4) * (K - 4);
      if not Ar.Is_Square (D) then
         return False;
      end if;
      return (Ar.Sqrtint (D) + K - 4) mod (2 * K - 4) = 0;
   end Is_Polygonal;
   function Is_Polygonal
     (N, K : BI.Big_Integer; Root : out BI.Big_Integer) return Boolean
   is
      Found : constant Boolean := Is_Polygonal (N, K);
   begin
      Root := (if not Found then BI.To_Big_Integer (0)
               elsif N <= 1 then N
               else (Ar.Sqrtint (N * (8 * K - 16) + (K - 4) ** 2)
                     + K - 4) / (2 * K - 4));
      return Found;
   end Is_Polygonal;
   --  PP.pm nth_prime_lower and nth_prime_upper for an index above the
   --  native range: the Axler 2017 formula with Math::BigFloat rounding.
   function Axler_Nth (N : BI.Big_Integer; Constant_Text : String)
      return Fx.Number;
   function Axler_Nth (N : BI.Big_Integer; Constant_Text : String)
      return Fx.Number
   is
      Nn : constant Fx.Number := Fx.Make (Fx.From_Int (N));
      F1 : constant Fx.Number := Fx.Ln (Nn);
      F2 : constant Fx.Number := Fx.Ln (F1);
      Top : constant Fx.Number :=
        F2 * F2 - Fx.Num (6) * F2 + Fx.Num (Constant_Text);
      Ratio : constant Fx.Number :=
        F1 + F2 - Fx.Num (1) + (F2 - Fx.Num (2)) / F1
        - Top / (Fx.Num (2) * F1 * F1);
   begin
      return Nn * Ratio;
   end Axler_Nth;
   function Big_Nth_Lower (N : BI.Big_Integer) return BI.Big_Integer;
   function Big_Nth_Lower (N : BI.Big_Integer) return BI.Big_Integer is
      R : constant BI.Big_Integer :=
        Truncated (Axler_Nth (N, "11.508") + Fx.Num ("0.999999999"));
   begin
      return (if N >= Native_Index_Limit and then R < Max_Prime_64
              then Max_Prime_64 else R);
   end Big_Nth_Lower;
   function Big_Nth_Upper (N : BI.Big_Integer) return BI.Big_Integer is
     (Truncated (Axler_Nth (N, "10.667") + Fx.Num (1)));
   --  Native double helpers for nth_prime_approx (PP.pm inverse_li_nv).
   function To_Double (N : BI.Big_Integer) return Long_Float;
   function To_Double (N : BI.Big_Integer) return Long_Float is
      Bits : Natural := 0;
      P : BI.Big_Integer := 1;
   begin
      while P <= N loop
         P := P * 2;
         Bits := Bits + 1;
      end loop;
      if Bits <= 53 then
         return Long_Float (To_U64 (N));
      elsif Bits > 1023 then
         raise Constraint_Error with "index outside the double range";
      end if;
      declare
         Shift : constant Natural := Bits - 53;
         Pw : constant BI.Big_Integer := BI.To_Big_Integer (2) ** Shift;
         Q : BI.Big_Integer := N / Pw;
         R : constant BI.Big_Integer := N rem Pw;
         H : constant BI.Big_Integer := Pw / 2;
      begin
         if R > H or else (R = H and then Q rem 2 = 1) then
            Q := Q + 1;
         end if;
         return Long_Float'Scaling (Long_Float (To_U64 (Q)), Shift);
      end;
   end To_Double;
   --  Exact integer value of a double of at least 2**52.
   function From_Double (T : Long_Float) return BI.Big_Integer;
   function From_Double (T : Long_Float) return BI.Big_Integer is
      E : constant Integer := Long_Float'Exponent (T);
      M : constant Long_Float :=
        Long_Float'Truncation (Long_Float'Scaling (T, 53 - E));
      MI : constant BI.Big_Integer := To_Big (U64 (M));
   begin
      return (if E >= 53 then MI * BI.To_Big_Integer (2) ** (E - 53)
              else MI / BI.To_Big_Integer (2) ** (53 - E));
   end From_Double;
   --  PP.pm LogarithmicIntegral for a native double above 1e16.
   function Li_Double (X : Long_Float) return Long_Float;
   function Li_Double (X : Long_Float) return Long_Float is
      Tol : constant Long_Float := 1.0E-16;
      Inv_X : Long_Float := 1.0 / LEF.Log (X);
      Term : Long_Float := Inv_X;
      Last : Long_Float;
      Sum : Long_Float := 1.0 + Term;
   begin
      for N in 2 .. 1000 loop
         Last := Term;
         Term := Term * (Long_Float (N) * Inv_X);
         exit when Term < Tol;
         if Term < Last then
            Sum := Sum + Term;
         else
            Sum := Sum - Last / 3.0;
            exit;
         end if;
      end loop;
      Inv_X := Inv_X * Sum;
      Inv_X := Inv_X * X;
      return Inv_X;
   end Li_Double;
   --  PP.pm inverse_li_nv: Halley iteration on the double li above.
   function Inverse_Li_Nv (N : Long_Float) return Long_Float;
   function Inverse_Li_Nv (N : Long_Float) return Long_Float is
      T : Long_Float := N * (LEF.Log (N) + LEF.Log (LEF.Log (N)));
      Old : Long_Float := Long_Float'Last;
      Dn : Long_Float;
      Term : Long_Float;
   begin
      for Iter in 1 .. 10_000 loop
         Dn := Li_Double (T) - N;
         Term := Dn * LEF.Log (T) / (1.0 + Dn / (2.0 * T));
         exit when abs Term >= abs Old;
         Old := Term;
         T := T - Term;
         exit when abs Term < 1.0E-6;
      end loop;
      return T;
   end Inverse_Li_Nv;
   function Big_Nth_Approx (N : BI.Big_Integer) return BI.Big_Integer;
   function Big_Nth_Approx (N : BI.Big_Integer) return BI.Big_Integer is
      T : constant Long_Float := Inverse_Li_Nv (To_Double (N)) + 0.5;
   begin
      --  PP.pm toint of a double keeps 15 significant digits.
      return Fx.To_Int (Fx.Round_Sig (Fx.From_Int (From_Double (T)), 15));
   end Big_Nth_Approx;
   function Nth_Prime (N : BI.Big_Integer) return Optional_Big is
      P : BI.Big_Integer := Max_Prime_64;
      Walked : BI.Big_Integer;
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Native_Index_Limit then
         return (Defined => True,
                 Value => To_Big (Nc.Nth_Prime (To_U64 (N))));
      end if;
      Walked := Native_Index_Limit;
      while Walked < N loop
         P := Pr.Next_Prime (P);
         Walked := Walked + 1;
      end loop;
      return (Defined => True, Value => P);
   end Nth_Prime;
   function Nth_Prime_Approx (N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Native_Index_Limit then
         return (Defined => True,
                 Value => To_Big (Nc.Nth_Prime_Approx (To_U64 (N))));
      end if;
      return (Defined => True, Value => Big_Nth_Approx (N));
   end Nth_Prime_Approx;
   function Nth_Prime_Lower (N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Native_Index_Limit then
         return (Defined => True,
                 Value => To_Big (Nc.Nth_Prime_Lower (To_U64 (N))));
      end if;
      return (Defined => True, Value => Big_Nth_Lower (N));
   end Nth_Prime_Lower;
   function Nth_Prime_Upper (N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif N <= Native_Index_Limit then
         return (Defined => True,
                 Value => To_Big (Nc.Nth_Prime_Upper (To_U64 (N))));
      end if;
      return (Defined => True, Value => Big_Nth_Upper (N));
   end Nth_Prime_Upper;
   --  Moebius function of a small positive integer, by trial division.
   function Moebius (N : Positive) return Integer;
   function Moebius (N : Positive) return Integer is
      M : Natural := N;
      Result : Integer := 1;
      P : Positive := 2;
   begin
      while P * P <= M loop
         if M mod P = 0 then
            M := M / P;
            if M mod P = 0 then
               return 0;
            end if;
            Result := -Result;
         end if;
         P := P + 1;
      end loop;
      return (if M > 1 then -Result else Result);
   end Moebius;
   --  li of an integer root, as PP.pm gets it: a double for roots up to
   --  2**53, the Math::BigFloat series above that.
   function Li_Of_Root (Root : BI.Big_Integer) return Fx.Number;
   function Li_Of_Root (Root : BI.Big_Integer) return Fx.Number is
      R : Fx.Number;
      Series : Fx.Number;
   begin
      if Root > Two_53 then
         R := Fx.Make (Fx.From_Int (Root), Fx.Digit_Count (Root) + 5);
         Fx.Li_Asymptotic (R, Series);
         return Series;
      end if;
      return Fx.Make (Fx.Li_Double_Text (Root));
   end Li_Of_Root;
   function Big_Count_Approx (X : BI.Big_Integer) return BI.Big_Integer;
   function Big_Count_Approx (X : BI.Big_Integer) return BI.Big_Integer is
      Acc : constant Positive := 2 + Image (X)'Length;
      Xn : Fx.Number :=
        Fx.Make (Fx.Round_Sig (Fx.From_Int (X), Acc), Acc);
      Terms : Fx.Number_Array (1 .. 2000);
      Used : Natural := 0;
      Lix : Fx.Number;
      L : Fx.Number;
      Root : BI.Big_Integer := Ar.Sqrtint (X);
      Sum : Fx.Fixed := 0;
   begin
      Fx.Li_Asymptotic (Xn, Lix);
      Used := 1;
      Terms (1) := Lix;
      L := Li_Of_Root (Root);
      if Root > Two_53 then
         Terms (2) := Fx.Make (-L.Val, L.Acc) / Fx.Num (2);
      else
         Terms (2) := Fx.Make (Fx.Round_Sig (-L.Val / 2, 15));
      end if;
      Used := 2;
      for K in 3 .. 2000 loop
         if Moebius (K) /= 0 then
            Root := Ar.Rootint (X, BI.To_Big_Integer (K));
            exit when Root <= 1;
            L := Li_Of_Root (Root);
            declare
               Q : constant Fx.Fixed :=
                 Fx.Round_Sig
                   (Fx.Div (L.Val, Fx.From_Int (BI.To_Big_Integer (K))),
                    Acc);
            begin
               exit when Q < Fx.From_Text ("0.001");
               Used := Used + 1;
               Terms (Used) :=
                 Fx.Make ((if Moebius (K) = 1 then Q else -Q), Acc);
            end;
         end if;
      end loop;
      for I in reverse 1 .. Used loop
         Sum := Fx.Round_Sig (Sum + Terms (I).Val, Acc);
      end loop;
      return Fx.To_Int (Fx.Round_Sig (Sum + Fx.From_Text ("0.5"), Acc));
   end Big_Count_Approx;
   --  Axler 2022 series  x r (1 + r (1 + r (2 + r (c3 + ... ))))  where
   --  R = 1 / log x; Inner is the value of the innermost bracket.
   function Axler_Count
     (X, R, Inner : Fx.Number; Cs : Fx.Number_Array) return Fx.Number;
   function Axler_Count
     (X, R, Inner : Fx.Number; Cs : Fx.Number_Array) return Fx.Number
   is
      V : Fx.Number := Inner;
   begin
      for C of Cs loop
         V := C + R * V;
      end loop;
      return X * R * V;
   end Axler_Count;
   function Big_Count_Lower (X : BI.Big_Integer) return BI.Big_Integer;
   function Big_Count_Lower (X : BI.Big_Integer) return BI.Big_Integer is
      Xn : Fx.Number := Fx.At_Scale (X, Fx.Scale_Digits);
      Fl1 : constant Fx.Number := Fx.Ln (Xn);
      Lix : Fx.Number;
      Sqx : Fx.Number;
   begin
      if X <= Value ("100000000000000000000") then
         Fx.Li_Asymptotic (Xn, Lix);
         Sqx := Fx.Sqrt (Xn);
         return Truncated (Lix - Fx.Num (2) * Sqx / Fl1);
      elsif X < Value ("110100000000000000000000000") then
         Fx.Li_Asymptotic (Xn, Lix);
         Sqx := Fx.Sqrt (Xn);
         return Truncated
           (Lix - Fl1 * Sqx / (Fx.Make (Fx.Round_Sig (Fx.Pi, Xn.Acc), Xn.Acc)
                               * Fx.Num (8)));
      end if;
      declare
         --  PP.pm prime_count_lower/upper multiply X by an unrounded
         --  polynomial in a 40-digit reciprocal. Preserve its integer
         --  digits even when X exceeds the default fixed-point scale.
         Scale : constant Positive := Positive'Max
           (Fx.Scale_Digits, Fx.Digit_Count (X) + Fx.Guard_Digits);
         Xw : constant Fx.Number := Fx.At_Scale (X, Scale);
      begin
         if Scale = Fx.Scale_Digits then
            declare
               R : constant Fx.Number := Fx.Num (1) / Fl1;
            begin
               return Truncated
                 (Axler_Count
                    (Xw, R,
                     Fx.Num ("719.26998") + Fx.Num ("5034.88986") * R,
                     [Fx.Num ("119.87833"), Fx.Num ("23.975666"),
                      Fx.Num ("5.975666"), Fx.Num (2), Fx.Num (1),
                      Fx.Num (1)]));
            end;
         end if;
         declare
            Lw : constant Fx.Number := Fx.Make
              (Fl1.Val * (BI.To_Big_Integer (10) **
                 (Scale - Fx.Scale_Digits)), Scale => Scale);
            R : constant Fx.Number := Fx.Num (1) / Lw;
            Lower_Inner : constant Fx.Number :=
              Fx.Num ("719.26998") + Fx.Num ("5034.88986") * R;
            Coeffs : constant Fx.Number_Array :=
              [Fx.Num ("119.87833"), Fx.Num ("23.975666"),
               Fx.Num ("5.975666"), Fx.Num (2), Fx.Num (1), Fx.Num (1)];
         begin
            return Truncated (Axler_Count (Xw, R, Lower_Inner, Coeffs));
         end;
      end;
   end Big_Count_Lower;
   function Big_Count_Upper (X : BI.Big_Integer) return BI.Big_Integer;
   function Big_Count_Upper (X : BI.Big_Integer) return BI.Big_Integer is
      Xn : Fx.Number := Fx.At_Scale (X, Fx.Scale_Digits);
      Fl1 : constant Fx.Number := Fx.Ln (Xn);
      Lix : Fx.Number;
      Sqx : Fx.Number;
   begin
      if X < Value ("100000000000000000000") then
         Fx.Li_Asymptotic (Xn, Lix);
         return Truncated (Lix);
      elsif X < Value ("110100000000000000000000000") then
         Fx.Li_Asymptotic (Xn, Lix);
         Sqx := Fx.Sqrt (Xn);
         return Truncated
           (Lix + Fl1 * Sqx / (Fx.Make (Fx.Round_Sig (Fx.Pi, Xn.Acc), Xn.Acc)
                               * Fx.Num (8)));
      end if;
      declare
         --  PP.pm prime_count_lower/upper multiply X by an unrounded
         --  polynomial in a 40-digit reciprocal. Preserve its integer
         --  digits even when X exceeds the default fixed-point scale.
         Scale : constant Positive := Positive'Max
           (Fx.Scale_Digits, Fx.Digit_Count (X) + Fx.Guard_Digits);
         Xw : constant Fx.Number := Fx.At_Scale (X, Scale);
         Lw : constant Fx.Number := Fx.Make
           (Fl1.Val * (BI.To_Big_Integer (10) ** (Scale - Fx.Scale_Digits)),
            Scale => Scale);
         R : constant Fx.Number := Fx.Num (1) / Lw;
      begin
         if Scale = Fx.Scale_Digits then
            return Truncated
              (Axler_Count
                 (Xw, R, Fx.Num ("720.73002") + Fx.Num (6098) * R,
                  [Fx.Num ("120.12167"), Fx.Num ("24.024334"),
                   Fx.Num ("6.024334"), Fx.Num (2), Fx.Num (1),
                   Fx.Num (1)]));
         end if;
         return Truncated
           (Axler_Count
              (Xw, R,
               Fx.Num ("720.73002") + Fx.Num (6098) * R,
               [Fx.Num ("120.12167"), Fx.Num ("24.024334"),
                Fx.Num ("6.024334"), Fx.Num (2), Fx.Num (1), Fx.Num (1)]));
      end;
   end Big_Count_Upper;
   function Prime_Count_Approx (X : BI.Big_Integer) return BI.Big_Integer is
     (if Fits_U64 (X) then To_Big (Nc.Prime_Count_Approx (To_U64 (X)))
      else Big_Count_Approx (X));
   function Prime_Count_Lower (X : BI.Big_Integer) return BI.Big_Integer is
     (if Fits_U64 (X) then To_Big (Nc.Prime_Count_Lower (To_U64 (X)))
      else Big_Count_Lower (X));
   function Prime_Count_Upper (X : BI.Big_Integer) return BI.Big_Integer is
     (if Fits_U64 (X) then To_Big (Nc.Prime_Count_Upper (To_U64 (X)))
      else Big_Count_Upper (X));
end Math_Prime_Util.Big.Counts;
