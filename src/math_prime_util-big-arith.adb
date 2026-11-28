package body Math_Prime_Util.Big.Arith is
   --  util.h: gcd_ui, extended to signed unbounded inputs.
   function Gcd (A, B : BI.Big_Integer) return BI.Big_Integer is
      X : BI.Big_Integer := abs A;
      Y : BI.Big_Integer := abs B;
   begin
      while Y /= 0 loop
         declare
            R : constant BI.Big_Integer := X mod Y;
         begin
            X := Y;
            Y := R;
         end;
      end loop;
      return X;
   end Gcd;

   --  util.c: lcmsafe; unbounded integers cannot overflow.
   function Lcm (A, B : BI.Big_Integer) return BI.Big_Integer is
   begin
      if A = 0 or else B = 0 then
         return BI.To_Big_Integer (0);
      end if;
      return abs ((A / Gcd (A, B)) * B);
   end Lcm;

   --  util.c: gcdext; PP.pm: gcdext (signed truncating division).
   function Gcdext (A, B : BI.Big_Integer) return Bezout_Result is
      G : BI.Big_Integer := A;
      W : BI.Big_Integer := B;
      X : BI.Big_Integer := BI.To_Big_Integer (1);
      Y : BI.Big_Integer := BI.To_Big_Integer (0);
      U : BI.Big_Integer := BI.To_Big_Integer (0);
      V : BI.Big_Integer := BI.To_Big_Integer (1);
   begin
      if A = 0 and then B = 0 then
         return (G, Y, U);
      end if;
      while W /= 0 loop
         declare
            Q : constant BI.Big_Integer := G / W;
            R : constant BI.Big_Integer := G rem W;
            Next_X : constant BI.Big_Integer := X - Q * U;
            Next_Y : constant BI.Big_Integer := Y - Q * V;
         begin
            G := W;
            W := R;
            X := U;
            Y := V;
            U := Next_X;
            V := Next_Y;
         end;
      end loop;
      if G < 0 then
         return (-G, -X, -Y);
      end if;
      return (G, X, Y);
   end Gcdext;

   --  mulmod.h: addmod and mulmod, with PP.pm absolute modulus.
   function Addmod (A, B, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      end if;
      return (True, (A + B) mod abs N);
   end Addmod;

   function Mulmod (A, B, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      end if;
      return (True, (A * B) mod abs N);
   end Mulmod;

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
      if K < 0 then
         declare
            Inverse : constant Optional_Big := Invmod (A, N);
         begin
            if not Inverse.Defined then
               return Undefined;
            end if;
            Base := Inverse.Value;
         end;
      else
         Base := A mod abs N;
      end if;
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
      if not Inverse.Defined then
         return Undefined;
      end if;
      return Mulmod (A, Inverse.Value, N);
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
