package body Math_Prime_Util.Big.Arith is
   use type U64;
   function Big_Power (X : BI.Big_Integer; Exponent : Natural)
      return BI.Big_Integer is
     (if Exponent = 1 then X else X ** Exponent);
   function Bit_Length (N : BI.Big_Integer) return Natural;
   function Product (Lo, Hi : U64) return BI.Big_Integer;
   function Choose (Top : BI.Big_Integer; Count : U64) return BI.Big_Integer;
   --  util.h: gcd_ui; standard bigint GCD with the zero case preserved.
   function Gcd (A, B : BI.Big_Integer) return BI.Big_Integer is
     (if A = 0 then abs B elsif B = 0 then abs A
      else BI.Greatest_Common_Divisor (abs A, abs B));
   --  util.c: lcmsafe; unbounded integers cannot overflow.
   function Lcm (A, B : BI.Big_Integer) return BI.Big_Integer is
     (if A = 0 or else B = 0 then BI.To_Big_Integer (0)
      else abs ((A / Gcd (A, B)) * B));
   --  util.c: gcdext; PP.pm signed, truncating extended Euclid recurrence.
   function Gcdext (A, B : BI.Big_Integer) return Bezout_Result is
   begin
      if B = 0 then
         return (abs A, BI.To_Big_Integer
                   ((if A > 0 then 1 elsif A < 0 then -1 else 0)),
                 BI.To_Big_Integer (0));
      end if;
      declare
         E : constant Bezout_Result := Gcdext (B, A rem B);
      begin
         return (E.D, E.Y, E.X - (A / B) * E.Y);
      end;
   end Gcdext;
   --  mulmod.h: addmod and mulmod, with PP.pm absolute modulus.
   function Addmod (A, B, N : BI.Big_Integer) return Optional_Big is
     (if N = 0 then Undefined else (True, (A + B) mod abs N));
   function Mulmod (A, B, N : BI.Big_Integer) return Optional_Big is
     (if N = 0 then Undefined else (True, (A * B) mod abs N));
   --  util.c: modinverse; PP.pm: invmod.
   function Invmod (A, N : BI.Big_Integer) return Optional_Big is
      E : constant Bezout_Result := Gcdext (A, N);
   begin
      return (if N = 0 or else E.D /= 1 then Undefined
              else (True, E.X mod abs N));
   end Invmod;
   --  mulmod.h: powmod, with PP.pm negative-exponent behavior.
   function Powmod (A, K, N : BI.Big_Integer) return Optional_Big is
      O : constant Optional_Big :=
        (if K < 0 then Invmod (A, N)
         else Mulmod (A, BI.To_Big_Integer (1), N));
      Base : BI.Big_Integer;
      Power : BI.Big_Integer := abs K;
      Result : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      if not O.Defined or else abs N = 1 then
         return O;
      end if;
      Base := O.Value;
      while Power > 0 loop
         if Power mod 2 = 1 then
            Result := (Result * Base) mod abs N;
         end if;
         Power := Power / 2;
         Base := (Base * Base) mod abs N;
      end loop;
      return (True, Result);
   end Powmod;
   --  PP.pm: divmod.
   function Divmod (A, B, N : BI.Big_Integer) return Optional_Big is
      Inverse : constant Optional_Big := Invmod (B, N);
   begin
      return (if Inverse.Defined then Mulmod (A, Inverse.Value, N)
              else Undefined);
   end Divmod;
   --  PP.pm: kronecker; strip powers of two and apply reciprocity.
   function Kronecker (A, B : BI.Big_Integer) return Integer is
      X : BI.Big_Integer := A;
      Y : BI.Big_Integer := B;
      Sign : Integer := 1;
   begin
      if Y = 0 then
         return (if abs X = 1 then 1 else 0);
      end if;
      if Y < 0 then
         Y := -Y;
         if X < 0 then
            Sign := -Sign;
         end if;
      end if;
      while Y mod 2 = 0 loop
         if X mod 2 = 0 then
            return 0;
         end if;
         Y := Y / 2;
         if X mod 8 = 3 or else X mod 8 = 5 then
            Sign := -Sign;
         end if;
      end loop;
      X := X mod Y;
      while X /= 0 loop
         while X mod 2 = 0 loop
            X := X / 2;
            if Y mod 8 = 3 or else Y mod 8 = 5 then
               Sign := -Sign;
            end if;
         end loop;
         if X mod 4 = 3 and then Y mod 4 = 3 then
            Sign := -Sign;
         end if;
         declare
            R : constant BI.Big_Integer := Y mod X;
         begin
            Y := X;
            X := R;
         end;
      end loop;
      return (if Y = 1 then Sign else 0);
   end Kronecker;
   function Jacobi (A, B : BI.Big_Integer) return Integer is
     (Kronecker (A, B));
   --  PP.pm: bit length helper for the Newton start values; zero gives zero.
   function Bit_Length (N : BI.Big_Integer) return Natural is
      Word : constant BI.Big_Integer := BI.To_Big_Integer (2) ** 64;
      T : BI.Big_Integer := N;
      L : Natural := 0;
   begin
      while T >= Word loop
         T := T / Word;
         L := L + 64;
      end loop;
      while T > 0 loop
         T := T / 2;
         L := L + 1;
      end loop;
      return L;
   end Bit_Length;
   --  PP.pm: sqrtint; Newton iteration from a power of two above the root.
   function Sqrtint (N : BI.Big_Integer) return BI.Big_Integer is
      X, Y : BI.Big_Integer;
   begin
      if N < 2 then
         return N;
      end if;
      X := BI.To_Big_Integer (2) ** ((Bit_Length (N) + 1) / 2);
      loop
         Y := (X + N / X) / 2;
         exit when Y >= X;
         X := Y;
      end loop;
      return X;
   end Sqrtint;
   --  PP.pm: is_square; the floor root squares back to N.
   function Is_Square (N : BI.Big_Integer) return Boolean is
     (N >= 0 and then Sqrtint (N) ** 2 = N);
   --  PP.pm: rootint; Newton iteration on the integer K-th root.
   function Rootint (N, K : BI.Big_Integer) return BI.Big_Integer is
      Bits : constant Natural := Bit_Length (N);
   begin
      if K = 1 or else N = 0 then
         return N;
      elsif K >= BI.To_Big_Integer (Bits) then
         return BI.To_Big_Integer (1);
      elsif K = 2 then
         return Sqrtint (N);
      end if;
      declare
         E : constant Natural := Natural (To_U64 (K));
         Big_E : constant BI.Big_Integer := BI.To_Big_Integer (E);
         X : BI.Big_Integer :=
           BI.To_Big_Integer (2) ** ((Bits + E - 1) / E);
         Y : BI.Big_Integer;
      begin
         loop
            Y := ((Big_E - 1) * X + N / X ** (E - 1)) / Big_E;
            exit when Y >= X;
            X := Y;
         end loop;
         return X;
      end;
   end Rootint;
   --  PP.pm: _logint; estimate from bit lengths and compare bounded powers.
   function Logint (N, B : BI.Big_Integer) return Natural is
      Estimate : Natural := 0;
      Power : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      if N < B then
         return 0;
      end if;
      Power := B;
      Estimate := 1;
      while Power <= N / B loop
         Power := Power * B;
         Estimate := Estimate + 1;
      end loop;
      return Estimate;
   end Logint;
   --  PP.pm: is_power with no exponent; test each exponent from the top.
   function Is_Power_Exp (N : BI.Big_Integer) return Natural is
      A : constant BI.Big_Integer := abs N;
   begin
      if A <= 3 then
         return 0;
      end if;
      for E in reverse 2 .. Bit_Length (A) - 1 loop
         if (N > 0 or else E mod 2 = 1)
           and then Rootint (A, BI.To_Big_Integer (E)) ** E = A
         then
            return E;
         end if;
      end loop;
      return 0;
   end Is_Power_Exp;
   --  PP.pm: is_power with an exponent; the root is checked by powering.
   function Is_Power (N : BI.Big_Integer; K : BI.Big_Integer) return Boolean is
      A : constant BI.Big_Integer := abs N;
   begin
      if K = 0 then
         return Is_Power_Exp (N) > 0;
      elsif K = 1 then
         return True;
      elsif N < 0 and then K mod 2 = 0 then
         return False;
      end if;
      declare
         R : constant BI.Big_Integer := Rootint (A, K);
      begin
         return (if R <= 1 then R = A else R ** Natural (To_U64 (K)) = A);
      end;
   end Is_Power;
   --  PP.pm: valuation; divide out K while it divides |N|.
   function Valuation (N, K : BI.Big_Integer) return Optional_Big is
      T : BI.Big_Integer := abs N;
      Count : Natural := 0;
   begin
      if N = 0 then
         return Undefined;
      end if;
      while T mod K = 0 loop
         T := T / K;
         Count := Count + 1;
      end loop;
      return (True, BI.To_Big_Integer (Count));
   end Valuation;
   --  util.c: factorial; balanced product tree of the integers Lo .. Hi.
   function Product (Lo, Hi : U64) return BI.Big_Integer is
      Mid : constant U64 := Lo + (Hi - Lo) / 2;
   begin
      if Lo = Hi then
         return To_Big (Lo);
      end if;
      return Product (Lo, Mid) * Product (Mid + 1, Hi);
   end Product;
   function Factorial (N : BI.Big_Integer) return BI.Big_Integer is
     (if N < 2 then BI.To_Big_Integer (1) else Product (2, To_U64 (N)));
   --  C(Top, Count) as a product of exact integer quotients.
   function Choose (Top : BI.Big_Integer; Count : U64) return BI.Big_Integer
   is
      R : BI.Big_Integer := BI.To_Big_Integer (1);
      Step : BI.Big_Integer := Top - To_Big (Count);
   begin
      for I in 1 .. Count loop
         Step := Step + 1;
         R := R * Step / To_Big (I);
      end loop;
      return R;
   end Choose;
   --  util.c: binomial; PP.pm sign and range rules, exact running product.
   function Binomial (N, K : BI.Big_Integer) return BI.Big_Integer is
      Index : constant BI.Big_Integer :=
        (if N < 0 and then K < 0 then N - K else K);
   begin
      if (N >= 0 and then (K < 0 or else K > N))
        or else (N < 0 and then K < 0 and then K > N)
      then
         return BI.To_Big_Integer (0);
      elsif N >= 0 and then K = N then
         return BI.To_Big_Integer (1);
      elsif N >= 0 and then K = N - 1 then
         return N;
      elsif not Fits_U64 (Index) then
         raise Constraint_Error with "binomial: index exceeds native range";
      elsif N < 0 then
         declare
            C : constant BI.Big_Integer :=
              Choose (To_Big (To_U64 (Index)) - N - 1, To_U64 (Index));
         begin
            return (if To_U64 (Index) mod 2 = 1 then -C else C);
         end;
      end if;
      return Choose (N, (if N - Index < Index and then Fits_U64 (N - Index)
                         then To_U64 (N - Index) else To_U64 (Index)));
   end Binomial;
   --  PP.pm: powint; square and multiply on the magnitude, then the sign.
   --  Each product is tested by a division before it is formed, so no step
   --  can pass the bit limit of the standard big integer package.
   function Powint (A : BI.Big_Integer; K : BI.Big_Integer) return Optional_Big
   is
      Limit : constant BI.Big_Integer :=
        BI.To_Big_Integer (2) ** Max_Power_Bits - 1;
      Base : BI.Big_Integer := abs A;
      Rest : BI.Big_Integer := K;
      Result : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      if K < 0 then
         raise Constraint_Error with "powint: exponent must be >= 0";
      elsif K > 0 and then Base <= 1 then
         Result := Base;
      else
         while Rest > 0 loop
            if Rest mod 2 = 1 then
               if Result > Limit / Base then
                  return Undefined;
               end if;
               Result := Result * Base;
            end if;
            Rest := Rest / 2;
            if Rest > 0 then
               if Base > Limit / Base then
                  return Undefined;
               end if;
               Base := Base * Base;
            end if;
         end loop;
      end if;
      if A < 0 and then K mod 2 = 1 then
         Result := -Result;
      end if;
      return (True, Result);
   end Powint;
end Math_Prime_Util.Big.Arith;
