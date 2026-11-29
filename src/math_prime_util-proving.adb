with Math_Prime_Util.Int;

package body Math_Prime_Util.Proving is
   use type U128;

   type Polynomial is array (Natural range <>) of U64;

   --  aks.c: poly_mod_mul. Cyclic convolution modulo X**R - 1 and N.
   function Multiply (Left, Right : Polynomial; N : U64)
     return Polynomial
     with Pre => N > 1 and then Left'First = 0
       and then Right'First = 0 and then Left'Length = Right'Length
       and then Left'Length > 1 and then Left'Last < Natural'Last / 2;

   function Multiply (Left, Right : Polynomial; N : U64)
     return Polynomial
   is
      Result : Polynomial (Left'Range) := (others => 0);
      K : Natural;
   begin
      for I in Left'Range loop
         if Left (I) /= 0 then
            for J in Right'Range loop
               K := (I + J) mod Left'Length;
               --  Reduce the product before adding: even a U128 sum of
               --  several unreduced U64 products could overflow.
               Result (K) := U64
                 ((U128 (Result (K)) +
                    (U128 (Left (I)) * U128 (Right (J))) mod U128 (N))
                    mod U128 (N));
            end loop;
         end if;
      end loop;
      return Result;
   end Multiply;

   --  aks.c: poly_mod_pow and test_anr.
   function Congruent (A, N : U64; R : Positive) return Boolean
     with Pre => N > 1 and then R > 1 and then R < Natural'Last / 2;

   function Congruent (A, N : U64; R : Positive) return Boolean is
      Base : Polynomial (0 .. R - 1) := (others => 0);
      Result : Polynomial (Base'Range) := (others => 0);
      Expected : Polynomial (Base'Range) := (others => 0);
      Power : U64 := N;
   begin
      Base (0) := A mod N;
      Base (1) := 1;
      Result (0) := 1;
      while Power > 0 loop
         if Power mod 2 = 1 then
            Result := Multiply (Result, Base, N);
         end if;
         Power := Power / 2;
         if Power > 0 then
            Base := Multiply (Base, Base, N);
         end if;
      end loop;
      Expected (0) := A mod N;
      Expected (Natural (N mod U64 (R))) :=
        Int.Addmod (Expected (Natural (N mod U64 (R))), 1, N).Value;
      return Result = Expected;
   end Congruent;

   function Is_Aks_Prime (N : U64) return Boolean is
      R : U64 := 2;
      Residue : U64;
      Large_Order : Boolean;
      Bits : U64;
      Limit : U64;
      Bound : U64;
   begin
      if N < 2 then
         return False;
      end if;
      --  A fixed trial prefix preserves polynomial asymptotic complexity
      --  and makes the small native fixture range inexpensive.
      for D in U64 range 2 .. 65_536 loop
         if D > N / D then
            return True;
         elsif N mod D = 0 then
            return False;
         end if;
      end loop;
      if Int.Is_Power_Exp (N) > 1 then
         return False;
      end if;
      --  Integer upper bounds replace floating log2 and sqrt in IMPL_V6.
      --  Requiring a larger order and more congruences is conservative.
      Bits := Int.Logint (N, 2) + 1;
      Limit := Bits * Bits;
      loop
         if N mod R = 0 then
            return False;
         elsif R > N / R then
            return True;
         end if;
         Residue := 1;
         Large_Order := True;
         for K in U64 range 1 .. Limit loop
            Residue := Int.Mulmod (Residue, N, R).Value;
            if Residue = 1 then
               Large_Order := False;
               exit;
            end if;
         end loop;
         exit when Large_Order;
         R := R + 1;
      end loop;
      Bound := (Int.Sqrtint (R - 1) + 1) * Bits;
      for A in U64 range 1 .. Bound loop
         if not Congruent (A, N, Positive (R)) then
            return False;
         end if;
      end loop;
      return True;
   end Is_Aks_Prime;

   function Is_Provable_Prime (N : U64) return Primality.Prime_Result is
     (Primality.Is_Prime (N));

   --  Parse decimal syntax separately from the native integer range.
   function Decimal (Text : String; Value : out U64) return Verify_Status;
   function Decimal (Text : String; Value : out U64) return Verify_Status is
      Digit : U64;
      Overflow : Boolean := False;
   begin
      Value := 0;
      if Text'Length = 0 then
         return Malformed;
      end if;
      for C of Text loop
         if C not in '0' .. '9' then
            return Malformed;
         end if;
         Digit := U64 (Character'Pos (C) - Character'Pos ('0'));
         if Value > (U64'Last - Digit) / 10 then
            Overflow := True;
         elsif not Overflow then
            Value := Value * 10 + Digit;
         end if;
      end loop;
      return (if Overflow then Unsupported else Proven);
   end Decimal;

   --  PrimalityProving.pm upper-cases the kind name of a Type line; the
   --  Small and BLS5 kinds already in use stay case-sensitive.
   function Same_Upper (Text, Upper : String) return Boolean;
   function Same_Upper (Text, Upper : String) return Boolean is
   begin
      if Text'Length /= Upper'Length then
         return False;
      end if;
      for I in 0 .. Text'Length - 1 loop
         if (if Text (Text'First + I) in 'a' .. 'z'
             then Character'Val (Character'Pos (Text (Text'First + I)) - 32)
             else Text (Text'First + I)) /= Upper (Upper'First + I)
         then
            return False;
         end if;
      end loop;
      return True;
   end Same_Upper;
   --  Parse an optionally negative decimal as PrimalityProving.pm
   --  _read_vars does (it accepts a leading minus). "-0" is zero.
   function Signed_Decimal
     (Text : String; Negative : out Boolean; Value : out U64)
      return Verify_Status;
   function Signed_Decimal
     (Text : String; Negative : out Boolean; Value : out U64)
      return Verify_Status
   is
      Status : Verify_Status;
   begin
      Negative := False;
      if Text'Length > 0 and then Text (Text'First) = '-' then
         Status := Decimal (Text (Text'First + 1 .. Text'Last), Value);
         Negative := Status = Proven and then Value /= 0;
         return Status;
      end if;
      return Decimal (Text, Value);
   end Signed_Decimal;
   function Prime_Certificate (N : U64) return String is
      Image : constant String := N'Image;
      Number : constant String := Image (Image'First + 1 .. Image'Last);
      LF : constant Character := ASCII.LF;
   begin
      if Is_Provable_Prime (N) = 0 then
         return "";
      end if;
      return "[MPU - Primality Certificate]" & LF & "Version 1.0" &
        LF & LF & "Proof for:" & LF & "N " & Number & LF & LF &
        "Type Small" & LF & "N " & Number & LF;
   end Prime_Certificate;

   function Is_Provable_Prime_With_Cert (N : U64) return Certified_Result is
      Certificate : constant String := Prime_Certificate (N);
   begin
      return (Certificate_Length => Certificate'Length,
              Result => Is_Provable_Prime (N), Certificate => Certificate);
   end Is_Provable_Prime_With_Cert;

   subtype Factor_Index is Natural range 0 .. 63;
   type Proof_Values is array (Factor_Index) of U64;

   --  PrimalityProving.pm: _verify_bls5, BLS75 theorem 5.
   function Check_Bls5 (N : U64; Q, A : Proof_Values;
                       Last : Factor_Index) return Boolean;

   function Check_Bls5 (N : U64; Q, A : Proof_Values;
                       Last : Factor_Index) return Boolean
   is
      use type Int.I128;
      R : U64;
      F : U64;
      S, Remain, Bound, Discriminant : Int.I128;
      Root : U64;
      Power : U64;
   begin
      if N < 5 or else N mod 2 = 0 then
         return False;
      end if;
      R := N - 1;
      for I in 0 .. Last loop
         if Q (I) < 2 or else Q (I) >= N - 1
           or else A (I) < 2 or else A (I) >= N
           or else (N - 1) mod Q (I) /= 0
           or else Primality.Is_Prime (Q (I)) = 0
         then
            return False;
         end if;
         for J in 0 .. I - 1 loop
            if Q (I) = Q (J) then
               return False;
            end if;
         end loop;
         while R mod Q (I) = 0 loop
            R := R / Q (I);
         end loop;
         if Int.Powmod (A (I), N - 1, N).Value /= 1 then
            return False;
         end if;
         Power := Int.Powmod (A (I), (N - 1) / Q (I), N).Value;
         --  The residue zero represents -1 after subtraction.
         if Int.Gcd ((if Power = 0 then N - 1 else Power - 1), N)
           /= 1
         then
            return False;
         end if;
      end loop;
      F := (N - 1) / R;
      if F mod 2 /= 0 or else Int.Gcd (F, R) /= 1 then
         return False;
      end if;
      --  When F > sqrt(N), R < F and the theorem's size condition
      --  holds immediately. Avoid forming a potentially 192-bit cube.
      if F > Int.Sqrtint (N) then
         return True;
      end if;
      S := Int.I128 (R) / (2 * Int.I128 (F));
      Remain := Int.I128 (R) mod (2 * Int.I128 (F));
      Bound := (Int.I128 (F) + 1) *
        (2 * Int.I128 (F) ** 2 + (Remain - 1) * Int.I128 (F) + 1);
      if Int.I128 (N) >= Bound then
         return False;
      end if;
      Discriminant := Remain ** 2 - 8 * S;
      if S = 0 or else Discriminant < 0 then
         return True;
      end if;
      --  F <= sqrt(N) and R = (N-1)/F imply Remain**2 < 2*N.
      --  Use an exact binary square root for this possibly 65-bit value.
      declare
         Low : U64 := 0;
         High : U64 := 2 ** 33;
      begin
         while Low + 1 < High loop
            Root := Low + (High - Low) / 2;
            if Int.I128 (Root) ** 2 <= Discriminant then
               Low := Root;
            else
               High := Root;
            end if;
         end loop;
         return Int.I128 (Low) ** 2 /= Discriminant;
      end;
   end Check_Bls5;

   --  PrimalityProving.pm: the header check that N passes BPSW and the
   --  chain check that the proof's Q is prime or has a proof of its own.
   --  A U64 Q needs no further block, and U64 primality is deterministic.
   function Is_Native_Prime (N : U64) return Boolean;
   function Is_Native_Prime (N : U64) return Boolean is
     (Primality.Is_Prime (N) = 2);
   --  PrimalityProving.pm: _verify_bls3 (BLS75 theorem 3). The Perl code
   --  tests 2Q+1 > floor(sqrt(N)) with N - 1 = M*Q. U128 holds 2Q+1.
   --  A negative A is the residue N - (|A| mod N), as Math::BigInt does.
   function Check_Bls3 (N, Q, A : U64; Negative_Q, Negative_A : Boolean)
     return Boolean;
   function Check_Bls3 (N, Q, A : U64; Negative_Q, Negative_A : Boolean)
     return Boolean
   is
      Residue : U64;
      M : U64;
   begin
      if not Is_Native_Prime (N) or else N < 3 or else Negative_Q
        or else Q mod 2 = 0 or else Q <= 2
        or else (N - 1) mod Q /= 0
      then
         return False;
      end if;
      M := (N - 1) / Q;
      if M = 0 or else 2 * U128 (Q) + 1 <= U128 (Int.Sqrtint (N)) then
         return False;
      end if;
      Residue := A mod N;
      if Negative_A and then Residue /= 0 then
         Residue := N - Residue;
      end if;
      return Int.Powmod (Residue, (N - 1) / 2, N).Value = N - 1
        and then Int.Powmod (Residue, M / 2, N).Value /= N - 1
        and then Is_Native_Prime (Q);
   end Check_Bls3;
   --  PrimalityProving.pm: _verify_pock (Pocklington's theorem with
   --  N - 1 = M*Q, M even, M < Q). A negative A or Q fails A > 1 or M > 0.
   function Check_Pock (N, Q, A : U64; Negative_Q, Negative_A : Boolean)
     return Boolean;
   function Check_Pock (N, Q, A : U64; Negative_Q, Negative_A : Boolean)
     return Boolean
   is
      M : U64;
      Power : U64;
   begin
      if not Is_Native_Prime (N) or else N < 3 or else Negative_Q
        or else Negative_A or else Q = 0 or else A <= 1
        or else (N - 1) mod Q /= 0
      then
         return False;
      end if;
      M := (N - 1) / Q;
      if M = 0 or else M mod 2 /= 0 or else M >= Q then
         return False;
      end if;
      if Int.Powmod (A mod N, N - 1, N).Value /= 1 then
         return False;
      end if;
      Power := Int.Powmod (A mod N, M, N).Value;
      --  The residue zero represents -1 after subtraction.
      return Int.Gcd ((if Power = 0 then N - 1 else Power - 1), N) = 1
        and then Is_Native_Prime (Q);
   end Check_Pock;
   function Verify_Prime_Status (Certificate : String) return Verify_Status is
      --  Count consumed characters, avoiding a sentinel past String'Last.
      Text : constant String (1 .. Certificate'Length) := Certificate;
      Position : Natural := 0;
      Status : Verify_Status;
      Candidate, N, Value, Index : U64 := 0;
      Q : Proof_Values := [0 => 2, others => 0];
      A : Proof_Values := [others => 2];
      Seen_A : array (Factor_Index) of Boolean := [others => False];
      Last : Factor_Index := 0;
      Stage : Natural := 0;
      Bls : Boolean := False;
      Ended : Boolean := False;
      --  0 for Small and BLS5, 1 for BLS3, 2 for Pocklington: the proof
      --  lines are N, Q and A in any order, each once.
      Simple : Natural := 0;
      Seen_N, Seen_Q, Seen_Simple_A : Boolean := False;
      Simple_Q, Simple_A : U64 := 0;
      Negative_Q, Negative_A, Negative_N : Boolean := False;
   begin
      while Position < Text'Length loop
         declare
            First : Natural := Position;
            Finish : Natural;
         begin
            while Position < Text'Length
              and then Text (Position + 1) /= ASCII.LF
            loop
               Position := Position + 1;
            end loop;
            Finish := Position;
            if Position < Text'Length then
               Position := Position + 1;
            end if;
            while First < Finish and then
              Text (First + 1) in ' ' | ASCII.HT | ASCII.CR
            loop
               First := First + 1;
            end loop;
            while Finish > First and then
              Text (Finish) in ' ' | ASCII.HT | ASCII.CR
            loop
               Finish := Finish - 1;
            end loop;
            declare
               Line : constant String :=
                 (if First = Finish then "" else Text (First + 1 .. Finish));
            begin
               if Line'Length = 0 or else Line (Line'First) = '#' then
                  null;
               elsif Stage = 0 then
                  if Line /= "[MPU - Primality Certificate]" then
                     return Malformed;
                  end if;
                  Stage := 1;
               elsif Stage = 1 then
                  if Line /= "Version 1.0" then
                     return Malformed;
                  end if;
                  Stage := 2;
               elsif Stage = 2 then
                  if Line /= "Proof for:" then
                     return Malformed;
                  end if;
                  Stage := 3;
               elsif Stage = 5 and then Simple /= 0 then
                  if Line'Length < 3
                    or else Line (Line'First) not in 'N' | 'Q' | 'A'
                      | 'n' | 'q' | 'a'
                    or else Line (Line'First + 1) not in ' ' | ASCII.HT
                  then
                     return Malformed;
                  end if;
                  declare
                     From : Positive := Line'First + 2;
                     Name : constant Character :=
                       Character'Val (Character'Pos (Line (Line'First))
                         - (if Line (Line'First) in 'a' .. 'z' then 32
                            else 0));
                  begin
                     while From < Line'Last
                       and then Line (From) in ' ' | ASCII.HT
                     loop
                        From := From + 1;
                     end loop;
                     if (Name = 'N' and then Seen_N)
                       or else (Name = 'Q' and then Seen_Q)
                       or else (Name = 'A' and then Seen_Simple_A)
                     then
                        return Malformed;
                     end if;
                     case Name is
                        when 'N' =>
                           Status := Signed_Decimal
                             (Line (From .. Finish), Negative_N, N);
                           Seen_N := True;
                        when 'Q' =>
                           Status := Signed_Decimal
                             (Line (From .. Finish), Negative_Q, Simple_Q);
                           Seen_Q := True;
                        when others =>
                           Status := Signed_Decimal
                             (Line (From .. Finish), Negative_A, Simple_A);
                           Seen_Simple_A := True;
                     end case;
                     if Status /= Proven then
                        return Status;
                     end if;
                  end;
                  if Seen_N and then Seen_Q and then Seen_Simple_A then
                     Stage := 6;
                  end if;
               elsif Stage = 3 or else Stage = 5 then
                  if Line'Length < 3 or else
                    Line (Line'First .. Line'First + 1) /= "N "
                  then
                     return Malformed;
                  end if;
                  Status := Decimal (Line (Line'First + 2 .. Finish), Value);
                  if Status /= Proven then
                     return Status;
                  end if;
                  if Stage = 3 then
                     Candidate := Value;
                     Stage := 4;
                  else
                     N := Value;
                     Stage := 6;
                  end if;
               elsif Stage = 4 then
                  if Line = "Type BLS5" then
                     Bls := True;
                  elsif Same_Upper (Line, "TYPE BLS3") then
                     Simple := 1;
                  elsif Same_Upper (Line, "TYPE POCKLINGTON") then
                     Simple := 2;
                  elsif Line /= "Type Small" then
                     return (if Line'Length > 5 and then
                       Line (Line'First .. Line'First + 4) = "Type "
                       then Unsupported else Malformed);
                  end if;
                  Stage := 5;
               elsif not Bls or else Ended then
                  return Malformed;
               elsif Line = "----" then
                  Ended := True;
               elsif Line'Length >= 6 and then
                 Line (Line'First) in 'Q' | 'A' and then
                   Line (Line'First + 1) = '['
               then
                  declare
                     Close : Integer := Line'First + 2;
                  begin
                     while Close < Finish and then Line (Close) /= ']' loop
                        Close := Close + 1;
                     end loop;
                     if Finish - Close < 2 or else Line (Close) /= ']'
                       or else Line (Close + 1) /= ' '
                     then
                        return Malformed;
                     end if;
                     Status := Decimal
                       (Line (Line'First + 2 .. Close - 1), Index);
                     if Status /= Proven then
                        return Status;
                     elsif Index > 63 then
                        return Malformed;
                     end if;
                     Status := Decimal (Line (Close + 2 .. Finish), Value);
                     if Status /= Proven then
                        return Status;
                     end if;
                     if Line (Line'First) = 'Q' then
                        if Index /= U64 (Last) + 1 then
                           return Malformed;
                        end if;
                        Last := Factor_Index (Index);
                        Q (Last) := Value;
                     else
                        if Index > U64 (Last)
                          or else Seen_A (Factor_Index (Index))
                        then
                           return Malformed;
                        end if;
                        A (Factor_Index (Index)) := Value;
                        Seen_A (Factor_Index (Index)) := True;
                     end if;
                  end;
               else
                  return Malformed;
               end if;
            end;
         end;
      end loop;
      if Stage /= 6 or else (Bls and then not Ended) then
         return Malformed;
      elsif Negative_N or else Candidate /= N then
         return Not_Proven;
      elsif Simple = 1 then
         return (if Check_Bls3 (N, Simple_Q, Simple_A, Negative_Q, Negative_A)
                 then Proven else Not_Proven);
      elsif Simple = 2 then
         return (if Check_Pock (N, Simple_Q, Simple_A, Negative_Q, Negative_A)
                 then Proven else Not_Proven);
      elsif Bls then
         return (if Check_Bls5 (N, Q, A, Last) then Proven else Not_Proven);
      else
         return (if Is_Provable_Prime (N) = 2 then Proven else Not_Proven);
      end if;
   end Verify_Prime_Status;

   function Verify_Prime (Certificate : String) return Boolean is
     (Verify_Prime_Status (Certificate) = Proven);
end Math_Prime_Util.Proving;
