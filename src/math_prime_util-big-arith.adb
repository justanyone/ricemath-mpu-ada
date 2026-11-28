package body Math_Prime_Util.Big.Arith is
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
   begin
      if N = 0 then
         return Undefined;
      elsif abs N = 1 then
         return (True, BI.To_Big_Integer (0));
      end if;
      declare
         E : constant Bezout_Result := Gcdext (A mod abs N, abs N);
      begin
         if E.D /= 1 then
            return Undefined;
         end if;
         return (True, E.X mod abs N);
      end;
   end Invmod;

   --  mulmod.h: powmod, with PP.pm negative-exponent behavior.
   function Powmod (A, K, N : BI.Big_Integer) return Optional_Big is
      Base : BI.Big_Integer;
      Power : BI.Big_Integer := abs K;
      Result : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      if N = 0 then
         return Undefined;
      elsif abs N = 1 then
         return (True, BI.To_Big_Integer (0));
      end if;
      declare
         O : constant Optional_Big :=
           (if K < 0 then Invmod (A, N) else Mulmod (A, Result, N));
      begin
         if not O.Defined then
            return Undefined;
         end if;
         Base := O.Value;
      end;
      while Power > 0 loop
         if Power mod 2 = 1 then
            Result := (Result * Base) mod abs N;
         end if;
         Power := Power / 2;
         if Power > 0 then
            Base := (Base * Base) mod abs N;
         end if;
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
end Math_Prime_Util.Big.Arith;
