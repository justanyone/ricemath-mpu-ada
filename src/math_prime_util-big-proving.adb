with Ada.Characters.Handling;
with Ada.Containers.Vectors;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Modular;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Big.Proving.EC_Affine;

package body Math_Prime_Util.Big.Proving is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Ec renames Math_Prime_Util.Big.Proving.EC_Affine;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Md renames Math_Prime_Util.Big.Modular;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nat renames Math_Prime_Util.Proving;
   package Us renames Ada.Strings.Unbounded;
   subtype Big is BI.Big_Integer;

   LF : constant Character := ASCII.LF;
   --  Up to this value trial division settles the native AKS test fast.
   Native_Aks_Limit : constant Big := To_Big (U64'(4_294_967_296));
   --  PrimalityProving.pm: $_smallval, the largest Small certificate.
   Small_Limit : constant Big := To_Big (U64'Last);

   --  True for a probable prime (PP.pm: is_prob_prime).
   function Is_Prob (N : Big) return Boolean is
     (Pr.Is_Prob_Prime (N) /= 0);

   --  A**K modulo N for a positive modulus; the result is always defined.
   function Pow (A, K, N : Big) return Big is
     (Ar.Powmod (A, K, N).Value);

   --  Decimal text of a count, without a blank.
   function Count_Image (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   --  PrimalityProving.pm: the header of a certificate for N.
   function Header (N : Big) return String is
     ("[MPU - Primality Certificate]" & LF & "Version 1.0" & LF & LF
      & "Proof for:" & LF & "N " & Image (N) & LF & LF);

   --  Build a result of the right length.
   function Make (Result : Prime_Result; Text : String)
      return Certified_Result is
     ((Certificate_Length => Text'Length, Result => Result,
       Certificate => Text));

   --  PrimalityProving.pm: _small_cert for a probable prime N.
   function Small_Cert (N : Big) return String is
     (Header (N) & "Type Small" & LF & "N " & Image (N) & LF);

   ---------------------------------------------------------------------
   --  AKS
   ---------------------------------------------------------------------

   function Is_Aks_Prime (N : BI.Big_Integer) return Boolean is
   begin
      if N < 2 or else Ar.Is_Power_Exp (N) /= 0 then
         return False;
      elsif N = 2 then
         return True;
      elsif N > 11
        and then (N mod 2 = 0 or else N mod 3 = 0 or else N mod 5 = 0
                  or else N mod 7 = 0 or else N mod 11 = 0)
      then
         return False;
      elsif N <= Native_Aks_Limit then
         return Nat.Is_Aks_Prime (To_U64 (N));
      elsif Fits_U64 (N) then
         --  The native AKS test needs minutes above 2**32; the answer of a
         --  deterministic test is the same, so the proven BPSW result is used.
         return Pr.Is_BPSW_Prime (N) /= 0;
      end if;
      raise Constraint_Error with "is_aks_prime: N above 64 bits";
   end Is_Aks_Prime;

   ---------------------------------------------------------------------
   --  BLS75 n-1 proof (PrimalityProving.pm: primality_proof_bls75)
   ---------------------------------------------------------------------

   --  PrimalityProving.pm: @_fsublist. One split attempt after another until
   --  one gives two or more factors; the last answer is returned otherwise.
   function Split (M : Big) return Int_Vector;
   function Split (M : Big) return Int_Vector is
      Found : Int_Vector;
   begin
      for Step in 1 .. 12 loop
         case Step is
            when 1 => Found := Fa.Pbrent_Factor (M, 32_768, 1);
            when 2 => Found := Fa.Pminus1_Factor (M, 1_000_000);
            when 3 => Found := Fa.Ecm_Factor (M, 1_000, 5_000, 15);
            when 4 => Found := Fa.Pbrent_Factor (M, 524_288, 7);
            when 5 => Found := Fa.Pminus1_Factor (M, 4_000_000);
            when 6 => Found := Fa.Ecm_Factor (M, 10_000, 50_000, 10);
            when 7 => Found := Fa.Pbrent_Factor (M, 524_288, 11);
            when 8 => Found := Fa.Pminus1_Factor (M, 20_000_000);
            when 9 => Found := Fa.Ecm_Factor (M, 100_000, 800_000, 10);
            when 10 => Found := Fa.Pbrent_Factor (M, 2_097_152, 13);
            when 11 => Found := Fa.Ecm_Factor (M, 1_000_000, 1_000_000, 20);
            when others =>
               Found := Fa.Pminus1_Factor (M, 100_000_000, 500_000_000);
         end case;
         exit when Natural (Found.Length) >= 2;
      end loop;
      return Found;
   end Split;

   --  Ascending list without repeats.
   function Sorted_Unique (Items : Int_Vector) return Int_Vector;
   function Sorted_Unique (Items : Int_Vector) return Int_Vector is
      Result : Int_Vector;
      Place : Natural;
   begin
      for I in 1 .. Natural (Items.Length) loop
         Place := 1;
         while Place <= Natural (Result.Length)
           and then Result.Element (Place) < Items.Element (I)
         loop
            Place := Place + 1;
         end loop;
         if Place > Natural (Result.Length)
           or else Result.Element (Place) /= Items.Element (I)
         then
            Result.Insert (Place, Items.Element (I));
         end if;
      end loop;
      return Result;
   end Sorted_Unique;

   --  The BLS75 size condition of theorem 5: true when N is below
   --  (A+1)(2A^2+(R-1)A+1) for the factored part A of N - 1 and the rest B.
   function Enough_Factored (N, A, B : Big) return Boolean;
   function Enough_Factored (N, A, B : Big) return Boolean is
      R : constant Big := B mod (2 * A);
   begin
      return N < (A + 1) * (2 * A * A + (R - 1) * A + 1);
   end Enough_Factored;

   function Prove (N : Big) return Certified_Result;
   function Bls75 (N : Big) return Certified_Result;

   --  PP.pm: is_provable_prime_with_cert.
   function Prove (N : Big) return Certified_Result is
   begin
      if N <= Small_Limit then
         if Pr.Is_BPSW_Prime (N) /= 0 then
            return Make (2, Small_Cert (N));
         end if;
         return Make (0, "");
      elsif not Is_Prob (N) then
         return Make (0, "");
      end if;
      return Bls75 (N);
   end Prove;

   --  Factor n-1 as far as theorem 5 needs; list the factors in Factors.
   procedure Factor_Nm1
     (N : Big; A, B : in out Big; Factors : out Int_Vector);
   procedure Factor_Nm1
     (N : Big; A, B : in out Big; Factors : out Int_Vector)
   is
      Stack : Int_Vector;
   begin
      Factors.Append (2);
      while B mod 2 = 0 loop
         B := B / 2;
         A := A * 2;
      end loop;
      declare
         Tf : constant Int_Vector := Fa.Trial_Factor (B, 5_000);
         Count : Natural := Natural (Tf.Length);
      begin
         --  A last element above the limit is the unfactored remainder.
         if Count > 0 and then Tf.Element (Count) > 5_000 then
            Count := Count - 1;
         end if;
         for I in 1 .. Count loop
            declare
               F : constant Big := Tf.Element (I);
            begin
               if F /= Factors.Last_Element then
                  Factors.Append (F);
                  while B mod F = 0 loop
                     B := B / F;
                     A := A * F;
                  end loop;
               end if;
            end;
         end loop;
      end;
      if B = 1 then
         null;
      elsif Is_Prob (B) then
         Factors.Append (B);
         A := A * B;
         B := 1;
      else
         Stack.Append (B);
      end if;
      while not Stack.Is_Empty and then not Enough_Factored (N, A, B) loop
         declare
            M : constant Big := Stack.Last_Element;
            Ftry : Int_Vector;
         begin
            Stack.Delete_Last;
            Ftry := Split (M);
            if Natural (Ftry.Length) > 1 then
               for I in 1 .. Natural (Ftry.Length) loop
                  declare
                     F : constant Big := Ftry.Element (I);
                  begin
                     --  A repeated prime was divided out at its first turn.
                     if F > 1 and then F < M and then B mod F = 0 then
                        if Is_Prob (F) then
                           Factors.Append (F);
                           loop
                              B := B / F;
                              A := A * F;
                              exit when B mod F /= 0;
                           end loop;
                        else
                           Stack.Append (F);
                        end if;
                     end if;
                  end;
               end loop;
            end if;
         end;
      end loop;
   end Factor_Nm1;

   function Bls75 (N : Big) return Certified_Result is
      Nm1 : constant Big := N - 1;
      A : Big := 1;
      B : Big := Nm1;
      Found : Int_Vector;
      Factors : Int_Vector;
      Bases : Int_Vector;
      Q_Text, A_Text, Proofs : Us.Unbounded_String;
   begin
      Bases.Append (2);
      Bases.Append (15);
      Bases.Append (325);
      if N mod 2 = 0 or else not Pr.Is_Strong_Pseudoprime (N, Bases) then
         return Make (0, "");
      end if;
      Factor_Nm1 (N, A, B, Found);
      Factors := Sorted_Unique (Found);
      for I in 1 .. Natural (Factors.Length) loop
         while B mod Factors.Element (I) = 0 loop
            B := B / Factors.Element (I);
            A := A * Factors.Element (I);
         end loop;
      end loop;
      --  Not enough of N - 1 is factored: the proof needs ECPP.
      if not Enough_Factored (N, A, B) then
         return Make (1, "");
      end if;
      declare
         S : constant Big := B / (2 * A);
         R : constant Big := B mod (2 * A);
      begin
         if S /= 0 and then Ar.Is_Square (R * R - 8 * S) then
            return Make (0, "");
         end if;
      end;
      for I in 1 .. Natural (Factors.Length) loop
         declare
            F : constant Big := Factors.Element (I);
            Witness : Boolean := False;
         begin
            if I > 1 then
               Us.Append
                 (Q_Text, "Q[" & Count_Image (I - 1) & "] " & Image (F) & LF);
            end if;
            for Base in 2 .. 10_000 loop
               declare
                  Ab : constant Big := BI.To_Big_Integer (Base);
               begin
                  if Pow (Ab, Nm1, N) = 1
                    and then Ar.Gcd (Pow (Ab, Nm1 / F, N) - 1, N) = 1
                  then
                     if Base /= 2 then
                        Us.Append
                          (A_Text, "A[" & Count_Image (I - 1) & "] "
                           & Count_Image (Base) & LF);
                     end if;
                     Witness := True;
                     exit;
                  end if;
               end;
            end loop;
            if not Witness then
               return Make (0, "");
            end if;
            if F > Small_Limit then
               declare
                  Sub : constant Certified_Result := Prove (F);
               begin
                  if Sub.Result /= 2 then
                     return Make (1, "");
                  end if;
                  Us.Append
                    (Proofs,
                     LF & Sub.Certificate (Header (F)'Length + 1
                                           .. Sub.Certificate_Length));
               end;
            end if;
         end;
      end loop;
      return Make
        (2, Header (N) & "Type BLS5" & LF & "N " & Image (N) & LF
         & Us.To_String (Q_Text) & Us.To_String (A_Text) & "----" & LF
         & Us.To_String (Proofs));
   end Bls75;

   function Is_Provable_Prime_With_Cert
     (N : BI.Big_Integer) return Certified_Result is
     (Prove (N));

   function Is_Provable_Prime (N : BI.Big_Integer) return Prime_Result is
     (Prove (N).Result);

   function Prime_Certificate (N : BI.Big_Integer) return String is
     (Prove (N).Certificate);

   ---------------------------------------------------------------------
   --  Certificate reading (PrimalityProving.pm: verify_cert)
   ---------------------------------------------------------------------

   function Is_Space (C : Character) return Boolean is
     (C in ' ' | ASCII.HT | ASCII.LF | ASCII.CR | ASCII.FF | ASCII.VT);

   function Is_Digit (C : Character) return Boolean is (C in '0' .. '9');

   function Starts_With (Line, Prefix : String) return Boolean is
     (Line'Length >= Prefix'Length
      and then Line (Line'First .. Line'First + Prefix'Length - 1) = Prefix);

   --  Perl: /^\s*#/ or /^\s*$/.
   function Blank_Or_Comment (Line : String) return Boolean;
   function Blank_Or_Comment (Line : String) return Boolean is
      I : Natural := Line'First;
   begin
      while I <= Line'Last and then Is_Space (Line (I)) loop
         I := I + 1;
      end loop;
      return I > Line'Last or else Line (I) = '#';
   end Blank_Or_Comment;

   --  Perl: shift @$lines. The next line without its LF, as a range of Text.
   procedure Next_Line
     (Text : String; Pos : in out Positive; First, Last : out Natural;
      Got : out Boolean);
   procedure Next_Line
     (Text : String; Pos : in out Positive; First, Last : out Natural;
      Got : out Boolean)
   is
      I : Natural := Pos;
   begin
      First := Pos;
      Last := Pos - 1;
      Got := Pos <= Text'Last;
      if Got then
         while I <= Text'Last and then Text (I) /= LF loop
            I := I + 1;
         end loop;
         Last := I - 1;
         Pos := I + 1;
      end if;
   end Next_Line;

   --  Perl: /^(\S+)\s+(-?\d+)/; the name is Line (Line'First .. Name_Last).
   procedure Parse_Var
     (Line : String; Matched : out Boolean; Name_Last : out Natural;
      Number : out Big);
   procedure Parse_Var
     (Line : String; Matched : out Boolean; Name_Last : out Natural;
      Number : out Big)
   is
      I : Natural := Line'First;
      J : Natural;
      Start : Natural;
      Digits_First : Natural;
   begin
      Matched := False;
      Number := 0;
      while I <= Line'Last and then not Is_Space (Line (I)) loop
         I := I + 1;
      end loop;
      Name_Last := I - 1;
      J := I;
      while J <= Line'Last and then Is_Space (Line (J)) loop
         J := J + 1;
      end loop;
      if I = Line'First or else J = I or else J > Line'Last then
         return;
      end if;
      Start := J;
      if Line (J) = '-' then
         J := J + 1;
      end if;
      Digits_First := J;
      while J <= Line'Last and then Is_Digit (Line (J)) loop
         J := J + 1;
      end loop;
      if J > Digits_First then
         Number := Value (Line (Start .. J - 1));
         Matched := True;
      end if;
   end Parse_Var;

   --  Perl: /^L\s+(\d+)/ for the letter L.
   procedure Match_Plain
     (Line : String; Letter : Character; Matched : out Boolean;
      Number : out Big);
   procedure Match_Plain
     (Line : String; Letter : Character; Matched : out Boolean;
      Number : out Big)
   is
      I : Natural := Line'First + 1;
      First : Natural;
   begin
      Matched := False;
      Number := 0;
      if Line'Length < 3 or else Line (Line'First) /= Letter
        or else not Is_Space (Line (I))
      then
         return;
      end if;
      while I <= Line'Last and then Is_Space (Line (I)) loop
         I := I + 1;
      end loop;
      First := I;
      while I <= Line'Last and then Is_Digit (Line (I)) loop
         I := I + 1;
      end loop;
      if I > First then
         Number := Value (Line (First .. I - 1));
         Matched := True;
      end if;
   end Match_Plain;

   --  Perl: /^L\[(\d+)\]\s+(\d+)/ for the letter L.
   procedure Match_Indexed
     (Line : String; Letter : Character; Matched : out Boolean;
      Index, Number : out Big);
   procedure Match_Indexed
     (Line : String; Letter : Character; Matched : out Boolean;
      Index, Number : out Big)
   is
      I : Natural := Line'First + 2;
      First : Natural := I;
   begin
      Matched := False;
      Index := 0;
      Number := 0;
      if Line'Length < 6 or else Line (Line'First) /= Letter
        or else Line (Line'First + 1) /= '['
      then
         return;
      end if;
      while I <= Line'Last and then Is_Digit (Line (I)) loop
         I := I + 1;
      end loop;
      if I = First or else I > Line'Last or else Line (I) /= ']' then
         return;
      end if;
      Index := Value (Line (First .. I - 1));
      I := I + 1;
      if I > Line'Last or else not Is_Space (Line (I)) then
         return;
      end if;
      while I <= Line'Last and then Is_Space (Line (I)) loop
         I := I + 1;
      end loop;
      First := I;
      while I <= Line'Last and then Is_Digit (Line (I)) loop
         I := I + 1;
      end loop;
      if I > First then
         Number := Value (Line (First .. I - 1));
         Matched := True;
      end if;
   end Match_Indexed;

   type Value_Array is array (Positive range <>) of Big;

   --  Which value of a block a variable name fills: the place of Name in
   --  Names, a list of names with one blank between two names (for example
   --  "N Q A"); zero when the name is not one of the block.
   function Var_Index (Names, Name : String) return Natural;
   function Var_Index (Names, Name : String) return Natural is
      Place : Positive := 1;
      First : Positive := Names'First;
   begin
      for I in Names'First .. Names'Last + 1 loop
         if I > Names'Last or else Names (I) = ' ' then
            if Names (First .. I - 1) = Name then
               return Place;
            end if;
            Place := Place + 1;
            First := I + 1;
         end if;
      end loop;
      return 0;
   end Var_Index;

   --  Perl: _read_vars. Each name of Names once, in any order; False for a
   --  fault. Values has one element for each name of Names.
   function Read_Vars
     (Text : String; Pos : in out Positive; Names : String;
      Values : out Value_Array) return Boolean;
   function Read_Vars
     (Text : String; Pos : in out Positive; Names : String;
      Values : out Value_Array) return Boolean
   is
      Count : constant Positive := Values'Length;
      Got : array (1 .. Count) of Boolean := [others => False];
      Remaining : Natural := Count;
      First, Last, Name_Last : Natural;
      Line_Got, Matched : Boolean;
      Value : Big;
   begin
      Values := [others => 0];
      while Remaining > 0 loop
         Next_Line (Text, Pos, First, Last, Line_Got);
         if not Line_Got then
            return False;
         end if;
         declare
            Line : constant String := Text (First .. Last);
         begin
            if not Blank_Or_Comment (Line) then
               if Starts_With (Line, "Type ") then
                  return False;
               end if;
               Parse_Var (Line, Matched, Name_Last, Value);
               if not Matched then
                  return False;
               end if;
               declare
                  Index : constant Natural :=
                    Var_Index
                      (Names, Ada.Characters.Handling.To_Upper
                                (Line (Line'First .. Name_Last)));
               begin
                  if Index = 0 or else Got (Index) then
                     return False;
                  end if;
                  Values (Index) := Value;
                  Got (Index) := True;
                  Remaining := Remaining - 1;
               end;
            end if;
         end;
      end loop;
      return True;
   end Read_Vars;

   ---------------------------------------------------------------------
   --  Proof checks (PrimalityProving.pm: _verify_*)
   ---------------------------------------------------------------------

   --  Perl: _jacobi; zero unless N is positive and odd.
   function Jacobi (D, N : Big) return Integer is
     (if N <= 0 or else N mod 2 = 0 then 0 else Ar.Jacobi (D mod N, N));

   --  _verify_bls3, theorem 3 of BLS75.
   function Check_Bls3 (N, Q, A : Big) return Boolean;
   function Check_Bls3 (N, Q, A : Big) return Boolean is
   begin
      if Q mod 2 = 0 or else Q <= 2 or else (N - 1) mod Q /= 0 then
         return False;
      end if;
      declare
         M : constant Big := (N - 1) / Q;
      begin
         return M > 0 and then 2 * Q + 1 > Ar.Sqrtint (N)
           and then Pow (A mod N, (N - 1) / 2, N) = N - 1
           and then Pow (A mod N, M / 2, N) /= N - 1;
      end;
   end Check_Bls3;

   --  _verify_pock, Pocklington's theorem with N - 1 = M*Q and M < Q.
   function Check_Pock (N, Q, A : Big) return Boolean;
   function Check_Pock (N, Q, A : Big) return Boolean is
   begin
      if Q <= 0 or else (N - 1) mod Q /= 0 then
         return False;
      end if;
      declare
         M : constant Big := (N - 1) / Q;
      begin
         return M mod 2 = 0 and then M > 0 and then M < Q and then A > 1
           and then Pow (A mod N, N - 1, N) = 1
           and then Ar.Gcd (Pow (A mod N, M, N) - 1, N) = 1;
      end;
   end Check_Pock;

   --  _verify_bls15, theorem 15 of BLS75 (the n+1 test).
   function Check_Bls15 (N, Q, LP, LQ : Big) return Boolean;
   function Check_Bls15 (N, Q, LP, LQ : Big) return Boolean is
   begin
      if Q mod 2 = 0 or else Q <= 2 or else (N + 1) mod Q /= 0 then
         return False;
      end if;
      declare
         M : constant Big := (N + 1) / Q;
         D : constant Big := LP * LP - 4 * LQ;
      begin
         return M > 0 and then 2 * Q - 1 > Ar.Sqrtint (N) and then D /= 0
           and then Jacobi (D, N) = -1
           and then Md.Lucasvmod (LP, LQ, M / 2, N).Value /= 0
           and then Md.Lucasvmod (LP, LQ, (N + 1) / 2, N).Value = 0;
      end;
   end Check_Bls15;

   --  _verify_bls5, theorem 5. Qs and As hold Q[0] = 2 first, then Q[1]...
   function Check_Bls5 (N : Big; Qs, As : Int_Vector) return Boolean;
   function Check_Bls5 (N : Big; Qs, As : Int_Vector) return Boolean is
      Nm1 : constant Big := N - 1;
      F : Big := 1;
      R : Big := Nm1;
   begin
      for I in 1 .. Natural (Qs.Length) loop
         declare
            Q : constant Big := Qs.Element (I);
            A : constant Big := As.Element (I);
         begin
            if Q <= 1 or else Q >= Nm1 or else A <= 1 or else A >= N
              or else Nm1 mod Q /= 0
            then
               return False;
            end if;
            while R mod Q = 0 loop
               F := F * Q;
               R := R / Q;
            end loop;
         end;
      end loop;
      if F mod 2 /= 0 or else Ar.Gcd (F, R) /= 1 then
         return False;
      end if;
      declare
         S : constant Big := R / (2 * F);
         Rest : constant Big := R mod (2 * F);
         P : constant Big := (F + 1) * (2 * F * F + (Rest - 1) * F + 1);
      begin
         if N >= P
           or else (S /= 0 and then Ar.Is_Square (Rest * Rest - 8 * S))
         then
            return False;
         end if;
      end;
      for I in 1 .. Natural (Qs.Length) loop
         if Pow (As.Element (I), Nm1, N) /= 1
           or else Ar.Gcd (Pow (As.Element (I), Nm1 / Qs.Element (I), N) - 1,
                           N) /= 1
         then
            return False;
         end if;
      end loop;
      return True;
   end Check_Bls5;

   --  _verify_lucas, the Lucas test with the complete factoring of N - 1.
   --  Qs holds the factors Q[1]... only.
   function Check_Lucas (N : Big; Qs : Int_Vector; A : Big) return Boolean;
   function Check_Lucas (N : Big; Qs : Int_Vector; A : Big) return Boolean is
      Nm1 : constant Big := N - 1;
      F : Big := 1;
      R : Big := Nm1;
   begin
      if A <= 1 or else A >= N or else Pow (A, Nm1, N) /= 1 then
         return False;
      end if;
      for I in 1 .. Natural (Qs.Length) loop
         declare
            Q : constant Big := Qs.Element (I);
         begin
            if Q <= 1 or else Q >= Nm1 or else Nm1 mod Q /= 0
              or else Pow (A, Nm1 / Q, N) = 1
            then
               return False;
            end if;
            while R mod Q = 0 loop
               F := F * Q;
               R := R / Q;
            end loop;
         end;
      end loop;
      return R = 1 and then F = Nm1;
   end Check_Lucas;

   --  _verify_ecpp: N is prime if Q is prime, by the curve
   --  Y**2 = X**3 + A*X + B modulo N, the order bound M and the point
   --  (X, Y). The checks run in the order of _verify_ecpp; the curve part
   --  follows the pure-Perl path with ECAffinePoint.pm: U = (M/Q)P is not
   --  the point at infinity and V = QU is. A denominator without an inverse
   --  that is not zero modulo N (a proper factor of N) fails the proof.
   function Check_Ecpp (N, A, B, M, Q, X, Y : Big) return Boolean;
   function Check_Ecpp (N, A, B, M, Q, X, Y : Big) return Boolean is
      Ra, Rb : Big;
   begin
      --  Perl reduces a negative A or B before the test N > 0; modulo a
      --  modulus that is not positive the test N > 0 fails anyway.
      if N <= 0 then
         return False;
      end if;
      Ra := (if A < 0 then A mod N else A);
      Rb := (if B < 0 then B mod N else B);
      if Ar.Gcd (N, 6) /= 1
        or else Ar.Gcd (4 * Ra * Ra * Ra + 27 * Rb * Rb, N) /= 1
        or else (Y * Y) mod N /= (X * X * X + Ra * X + Rb) mod N
        or else M < N + 1 - Ar.Sqrtint (4 * N)
        or else M > N + 1 + Ar.Sqrtint (4 * N)
        or else Q <= (Ar.Rootint (N, 4) + 1) ** 2
        or else Q >= N
        or else M = Q
        or else M mod Q /= 0
      then
         return False;
      end if;
      declare
         C : constant Ec.Curve := Ec.Make_Curve (Ra, Rb, N);
         Failed : Boolean := False;
         U, V : Ec.Point;
      begin
         U := Ec.Multiply (C, (X => X, Y => Y), M / Q, Failed);
         if Failed or else Ec.Is_Infinity (U) then
            return False;
         end if;
         V := Ec.Multiply (C, U, Q, Failed);
         return not Failed and then Ec.Is_Infinity (V);
      end;
   end Check_Ecpp;

   --  _verify_ecpp3 and _verify_ecpp4 after their own range checks: the
   --  curve A, B with the point of abscissa T, as the ECPP check of N with
   --  the order R*S and the prime R.
   function Check_Ecpp_Transform (N, S, R, A, B, T : Big) return Boolean;
   function Check_Ecpp_Transform (N, S, R, A, B, T : Big) return Boolean is
      L : constant Big := (T * T * T + A * T + B) mod N;
   begin
      return Check_Ecpp
        (N, (A * L * L) mod N, (B * L * L * L) mod N, R * S, R,
         (T * L) mod N, (L * L) mod N);
   end Check_Ecpp_Transform;

   --  _verify_ecpp3, Primo type 3: N, S, R, A, B and T.
   function Check_Ecpp3 (N, S, R, A, B, T : Big) return Boolean is
     (abs A <= N / 2 and then abs B <= N / 2 and then T >= 0
      and then T < N and then Check_Ecpp_Transform (N, S, R, A, B, T));

   --  _verify_ecpp4, Primo type 4: N, S, R, J and T, with the curve
   --  A = 3J(1728 - J), B = 2J(1728 - J)**2.
   function Check_Ecpp4 (N, S, R, J, T : Big) return Boolean is
     (abs J <= N / 2 and then T >= 0 and then T < N
      and then Check_Ecpp_Transform
        (N, S, R, 3 * J * (1728 - J), 2 * J * (1728 - J) * (1728 - J), T));

   ---------------------------------------------------------------------
   --  Blocks and the chain of proved numbers
   ---------------------------------------------------------------------

   --  N is prime if every number of Qs is prime.
   type Part is record
      N : Big;
      Qs : Int_Vector;
   end record;
   package Part_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Part);

   --  Perl: $parts{$n} = [@q]; a later proof of the same N replaces it.
   procedure Add_Part
     (Parts : in out Part_Vectors.Vector; N : Big; Qs : Int_Vector);
   procedure Add_Part
     (Parts : in out Part_Vectors.Vector; N : Big; Qs : Int_Vector) is
   begin
      for I in 1 .. Natural (Parts.Length) loop
         if Parts.Element (I).N = N then
            Parts.Replace_Element (I, Part'(N => N, Qs => Qs));
            return;
         end if;
      end loop;
      Parts.Append (Part'(N => N, Qs => Qs));
   end Add_Part;

   --  A block that is read and checked gives Proven, a fault of the text
   --  Malformed, and a failed condition Not_Proven.
   function Block_Small
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status;
   function Block_Small
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status
   is
      V : Value_Array (1 .. 1);
      No_Factors : Int_Vector;
   begin
      if not Read_Vars (Text, Pos, "N", V) then
         return Nat.Malformed;
      elsif V (1) > Small_Limit or else not Is_Prob (V (1)) then
         return Nat.Not_Proven;
      end if;
      Add_Part (Parts, V (1), No_Factors);
      return Nat.Proven;
   end Block_Small;

   --  BLS3 and Pocklington: N, Q and A. BLS15: N, Q, LP and LQ.
   function Block_Simple
     (Text : String; Pos : in out Positive; Kind : String;
      Parts : in out Part_Vectors.Vector) return Nat.Verify_Status;
   function Block_Simple
     (Text : String; Pos : in out Positive; Kind : String;
      Parts : in out Part_Vectors.Vector) return Nat.Verify_Status
   is
      V : Value_Array (1 .. (if Kind = "BLS15" then 4 else 3));
      Names : constant String :=
        (if Kind = "BLS15" then "N Q LP LQ" else "N Q A");
      Passed : Boolean;
      Qs : Int_Vector;
   begin
      if not Read_Vars (Text, Pos, Names, V) then
         return Nat.Malformed;
      end if;
      if Kind = "BLS3" then
         Passed := Check_Bls3 (V (1), V (2), V (3));
      elsif Kind = "BLS15" then
         Passed := Check_Bls15 (V (1), V (2), V (3), V (4));
      else
         Passed := Check_Pock (V (1), V (2), V (3));
      end if;
      if not Passed then
         return Nat.Not_Proven;
      end if;
      Qs.Append (V (2));
      Add_Part (Parts, V (1), Qs);
      return Nat.Proven;
   end Block_Simple;

   --  Perl: _prove_bls5. Lines N, Q[i] and A[i] up to a line that starts
   --  with a minus sign.
   function Block_Bls5
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status;
   function Block_Bls5
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status
   is
      N : Big := 0;
      Have_N : Boolean := False;
      Qs, As : Int_Vector;
      Index : Natural := 0;
      First, Last : Natural;
      Got, Matched : Boolean;
      Slot, Value : Big;
   begin
      Qs.Append (2);
      As.Append (2);
      loop
         Next_Line (Text, Pos, First, Last, Got);
         if not Got then
            return Nat.Malformed;
         end if;
         declare
            Line : constant String := Text (First .. Last);
         begin
            if Blank_Or_Comment (Line) then
               null;
            elsif Line (Line'First) = '-' then
               exit;
            else
               Match_Plain (Line, 'N', Matched, Value);
               if Matched then
                  if Have_N then
                     return Nat.Malformed;
                  end if;
                  N := Value;
                  Have_N := True;
               else
                  Match_Indexed (Line, 'Q', Matched, Slot, Value);
                  if Matched then
                     Index := Index + 1;
                     if Slot /= BI.To_Big_Integer (Index) then
                        return Nat.Malformed;
                     end if;
                     Qs.Append (Value);
                     As.Append (2);
                  else
                     Match_Indexed (Line, 'A', Matched, Slot, Value);
                     if not Matched or else Slot > BI.To_Big_Integer (Index)
                     then
                        return Nat.Malformed;
                     end if;
                     As.Replace_Element (BI.To_Integer (Slot) + 1, Value);
                  end if;
               end if;
            end if;
         end;
      end loop;
      if not Have_N then
         return Nat.Malformed;
      elsif not Check_Bls5 (N, Qs, As) then
         return Nat.Not_Proven;
      end if;
      Add_Part (Parts, N, Qs);
      return Nat.Proven;
   end Block_Bls5;

   --  Perl: _prove_lucas. Lines N and Q[i] up to the line A.
   function Block_Lucas
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status;
   function Block_Lucas
     (Text : String; Pos : in out Positive; Parts : in out Part_Vectors.Vector)
      return Nat.Verify_Status
   is
      N, A : Big := 0;
      Have_N : Boolean := False;
      Qs : Int_Vector;
      First, Last : Natural;
      Got, Matched : Boolean;
      Slot, Value : Big;
   begin
      loop
         Next_Line (Text, Pos, First, Last, Got);
         if not Got then
            return Nat.Malformed;
         end if;
         declare
            Line : constant String := Text (First .. Last);
         begin
            if Blank_Or_Comment (Line) then
               null;
            else
               Match_Plain (Line, 'N', Matched, Value);
               if Matched then
                  if Have_N then
                     return Nat.Malformed;
                  end if;
                  N := Value;
                  Have_N := True;
               else
                  Match_Indexed (Line, 'Q', Matched, Slot, Value);
                  if Matched then
                     if Slot /= BI.To_Big_Integer (Natural (Qs.Length) + 1)
                     then
                        return Nat.Malformed;
                     end if;
                     Qs.Append (Value);
                  else
                     Match_Plain (Line, 'A', Matched, Value);
                     if not Matched then
                        return Nat.Malformed;
                     end if;
                     A := Value;
                     exit;
                  end if;
               end if;
            end if;
         end;
      end loop;
      if not Have_N then
         return Nat.Malformed;
      elsif not Check_Lucas (N, Qs, A) then
         return Nat.Not_Proven;
      end if;
      Add_Part (Parts, N, Qs);
      return Nat.Proven;
   end Block_Lucas;

   --  Perl: _prove_ecpp, _prove_ecpp3 and _prove_ecpp4. ECPP: N, A, B, M, Q,
   --  X and Y; ECPP3: N, S, R, A, B and T; ECPP4: N, S, R, J and T. N is
   --  proved if Q (ECPP) or R (ECPP3, ECPP4) is prime.
   function Block_Ecpp
     (Text : String; Pos : in out Positive; Kind : String;
      Parts : in out Part_Vectors.Vector) return Nat.Verify_Status;
   function Block_Ecpp
     (Text : String; Pos : in out Positive; Kind : String;
      Parts : in out Part_Vectors.Vector) return Nat.Verify_Status
   is
      Names : constant String :=
        (if Kind = "ECPP" then "N A B M Q X Y"
         elsif Kind = "ECPP3" then "N S R A B T"
         else "N S R J T");
      V : Value_Array
        (1 .. (if Kind = "ECPP" then 7 elsif Kind = "ECPP3" then 6 else 5));
      Passed : Boolean;
      Qs : Int_Vector;
   begin
      if not Read_Vars (Text, Pos, Names, V) then
         return Nat.Malformed;
      end if;
      if Kind = "ECPP" then
         Passed :=
           Check_Ecpp (V (1), V (2), V (3), V (4), V (5), V (6), V (7));
         Qs.Append (V (5));
      elsif Kind = "ECPP3" then
         Passed := Check_Ecpp3 (V (1), V (2), V (3), V (4), V (5), V (6));
         Qs.Append (V (3));
      else
         Passed := Check_Ecpp4 (V (1), V (2), V (3), V (4), V (5));
         Qs.Append (V (3));
      end if;
      if not Passed then
         return Nat.Not_Proven;
      end if;
      Add_Part (Parts, V (1), Qs);
      return Nat.Proven;
   end Block_Ecpp;

   --  Perl: the end of verify_cert. N is proved when each number of its
   --  chain has a proof or is a probable prime up to the Small limit.
   function Chain_Proven (N : Big; Parts : Part_Vectors.Vector) return Boolean;
   function Chain_Proven (N : Big; Parts : Part_Vectors.Vector) return Boolean
   is
      Queue : Int_Vector;
      Next : Positive := 1;
   begin
      Queue.Append (N);
      while Next <= Natural (Queue.Length) loop
         declare
            Q : constant Big := Queue.Element (Next);
            Known : Boolean := False;
         begin
            Next := Next + 1;
            for I in 1 .. Natural (Parts.Length) loop
               if Parts.Element (I).N = Q then
                  Known := True;
                  for J in 1 .. Natural (Parts.Element (I).Qs.Length) loop
                     Queue.Append (Parts.Element (I).Qs.Element (J));
                  end loop;
                  exit;
               end if;
            end loop;
            if not Known and then (Q > Small_Limit or else not Is_Prob (Q))
            then
               return False;
            end if;
         end;
      end loop;
      return True;
   end Chain_Proven;

   --  Perl: /^\[(\S+) - Primality Certificate\]/.
   procedure Match_Header
     (Line : String; Matched, Is_Mpu : out Boolean);
   procedure Match_Header
     (Line : String; Matched, Is_Mpu : out Boolean)
   is
      Tail : constant String := " - Primality Certificate]";
      I : Natural := Line'First + 1;
   begin
      Matched := False;
      Is_Mpu := False;
      if Line'Length < 2 or else Line (Line'First) /= '[' then
         return;
      end if;
      while I <= Line'Last and then not Is_Space (Line (I)) loop
         I := I + 1;
      end loop;
      if I > Line'First + 1 and then I + Tail'Length - 1 <= Line'Last
        and then Line (I .. I + Tail'Length - 1) = Tail
      then
         Matched := True;
         Is_Mpu := Line (Line'First + 1 .. I - 1) = "MPU";
      end if;
   end Match_Header;

   --  Perl: the kind name of a Type line, without trailing white space.
   function Kind_Name (Line : String) return String;
   function Kind_Name (Line : String) return String is
      Last : Natural := Line'Last;
   begin
      while Last >= Line'First + 5 and then Is_Space (Line (Last)) loop
         Last := Last - 1;
      end loop;
      return Ada.Characters.Handling.To_Upper (Line (Line'First + 5 .. Last));
   end Kind_Name;

   function Verify_Prime_Status (Certificate : String) return Verify_Status is
      Text : constant String (1 .. Certificate'Length) := Certificate;
      Pos : Positive := 1;
      Parts : Part_Vectors.Vector;
      Is_Mpu, Have_N, Matched, Got : Boolean := False;
      N, Base : Big := 0;
      First, Last : Natural;
      Status : Nat.Verify_Status;
      V : Value_Array (1 .. 1);
   begin
      loop
         Next_Line (Text, Pos, First, Last, Got);
         exit when not Got;
         declare
            Line : constant String := Text (First .. Last);
            Header_Is_Mpu : Boolean;
         begin
            if Blank_Or_Comment (Line) then
               null;
            else
               Match_Header (Line, Matched, Header_Is_Mpu);
               if Matched then
                  if not Header_Is_Mpu then
                     return Nat.Malformed;
                  end if;
                  Is_Mpu := True;
               elsif Is_Mpu and then Starts_With (Line, "Proof for:") then
                  if Have_N or else not Read_Vars (Text, Pos, "N", V) then
                     return Nat.Malformed;
                  end if;
                  N := V (1);
                  if not Is_Prob (N) then
                     return Nat.Not_Proven;
                  end if;
                  Have_N := True;
               elsif Starts_With (Line, "Base ") then
                  --  Perl: /^Base (\d+)/; only base 10 is read.
                  Match_Plain (Line (Line'First + 3 .. Line'Last), 'e',
                               Matched, Base);
                  if Matched and then Base /= 10 then
                     return Nat.Malformed;
                  end if;
               elsif Starts_With (Line, "Type ") then
                  if not Have_N then
                     return Nat.Malformed;
                  end if;
                  declare
                     Kind : constant String := Kind_Name (Line);
                  begin
                     if Kind = "SMALL" then
                        Status := Block_Small (Text, Pos, Parts);
                     elsif Kind = "BLS5" then
                        Status := Block_Bls5 (Text, Pos, Parts);
                     elsif Kind = "LUCAS" then
                        Status := Block_Lucas (Text, Pos, Parts);
                     elsif Kind in "BLS3" | "POCKLINGTON" | "BLS15" then
                        Status := Block_Simple (Text, Pos, Kind, Parts);
                     elsif Kind in "ECPP" | "ECPP3" | "ECPP4" then
                        Status := Block_Ecpp (Text, Pos, Kind, Parts);
                     else
                        return Nat.Unsupported;
                     end if;
                  end;
                  if Status /= Nat.Proven then
                     return Status;
                  end if;
               end if;
            end if;
         end;
      end loop;
      if not Have_N then
         return Nat.Malformed;
      end if;
      return (if Chain_Proven (N, Parts) then Nat.Proven
              else Nat.Not_Proven);
   end Verify_Prime_Status;

   function Verify_Prime (Certificate : String) return Boolean is
     (Verify_Prime_Status (Certificate) = Nat.Proven);

end Math_Prime_Util.Big.Proving;
