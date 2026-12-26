with Math_Prime_Util.Big.Arith;

package body Math_Prime_Util.Big.Proving.EC_Affine is
   package Ar renames Math_Prime_Util.Big.Arith;
   subtype Big is BI.Big_Integer;

   function Make_Curve (A, B, N : BI.Big_Integer) return Curve is
     ((A => A mod N, B => B mod N, N => N));

   --  ECAffinePoint.pm: bmodinv of a denominator D, reduced modulo N. On
   --  no inverse Inverse is False; Failed is set when D is not zero modulo N.
   procedure Invert
     (D, N : Big; Inverse : out Big; Found : out Boolean;
      Failed : in out Boolean)
     with Post => (if Failed'Old then Failed);
   procedure Invert
     (D, N : Big; Inverse : out Big; Found : out Boolean;
      Failed : in out Boolean)
   is
      R : constant Big := D mod N;
      Inv : constant Optional_Big := Ar.Invmod (R, N);
   begin
      Inverse := 0;
      Found := Inv.Defined;
      if Found then
         Inverse := Inv.Value;
      elsif R /= 0 then
         Failed := True;
      end if;
   end Invert;

   function Add (C : Curve; P1, P2 : Point; Failed : in out Boolean)
      return Point
   is
      N : constant Big := C.N;
      Inverse : Big;
      Found : Boolean;
   begin
      if P1.X = P2.X and then (P1.Y + P2.Y) mod N = 0 then
         return Infinity;
      end if;
      Invert (P2.X - P1.X, N, Inverse, Found, Failed);
      if not Found then
         return Infinity;
      end if;
      declare
         M : constant Big := (((P2.Y - P1.Y) mod N) * Inverse) mod N;
         X : constant Big := (M * M - P1.X - P2.X) mod N;
      begin
         return (X => X, Y => (M * (P1.X - X) - P1.Y) mod N);
      end;
   end Add;

   function Double (C : Curve; P : Point; Failed : in out Boolean)
      return Point
   is
      N : constant Big := C.N;
      Inverse : Big;
      Found : Boolean;
   begin
      Invert (2 * P.Y, N, Inverse, Found, Failed);
      if not Found then
         return Infinity;
      end if;
      declare
         M : constant Big := ((3 * P.X * P.X + C.A) * Inverse) mod N;
         X : constant Big := (M * M - 2 * P.X) mod N;
      begin
         return (X => X, Y => (M * (P.X - X) - P.Y) mod N);
      end;
   end Double;

   function Multiply
     (C : Curve; P : Point; K : BI.Big_Integer; Failed : in out Boolean)
      return Point
   is
      Running : Point := P;
      Sum : Point := Infinity;
      Rest : Big := K;
   begin
      while Rest > 0 and then not Failed loop
         if Rest mod 2 /= 0 then
            Rest := Rest - 1;
            if not Is_Infinity (Running) then
               if Is_Infinity (Sum) then
                  Sum := Running;
               else
                  Sum := Add (C, Running, Sum, Failed);
               end if;
            end if;
         else
            Rest := Rest / 2;
            Running := Double (C, Running, Failed);
         end if;
      end loop;
      return Sum;
   end Multiply;
end Math_Prime_Util.Big.Proving.EC_Affine;
