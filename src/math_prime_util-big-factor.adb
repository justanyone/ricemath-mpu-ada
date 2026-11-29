with Interfaces;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;
package body Math_Prime_Util.Big.Factor is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Native renames Math_Prime_Util.Factor;
   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting
     (BI."<");
   subtype Big is BI.Big_Integer;
   use type Math_Prime_Util.U64;
   use type Math_Prime_Util.U128;
   use type Pr.Prime_Result;
   U64_Max : constant Big := 18_446_744_073_709_551_615;
   --  Largest modulus the native Montgomery form takes (odd and below).
   Native_Limit : constant Big := 2 ** 127;
   --  Trial division bound of Factor and its square (cofactors below the
   --  square have no prime factor left to find).
   Trial_Bound : constant := 4_999;
   Trial_Square : constant Big := 24_990_001;
   --  Plan of the full factorization: one short Brent rho run, Pollard p-1
   --  to Pm1_Bound, then an ECM ladder that grows without end (the QS-free
   --  fallback; every step finds a factor of a composite sooner or later).
   Rho_Rounds : constant := 4_096;
   Pm1_Bound : constant := 65_536;
   Ecm_Start : constant := 500;
   Ecm_Ratio : constant := 50;

   function To_Count (X : Big) return Natural is
     (if X > BI.To_Big_Integer (Natural'Last) then Natural'Last
      else BI.To_Integer (X));
   function To_Bound (X : Big) return U64 is
     (if X > U64_Max then U64'Last else To_U64 (X));
   function Small_Big (P : U64) return Big is
     (if P <= U64 (Integer'Last) then BI.To_Big_Integer (Integer (P))
      else To_Big (P));

   function Product (Values : Int_Vector) return BI.Big_Integer is
      Result : Big := 1;
   begin
      for V of Values loop
         Result := Result * V;
      end loop;
      return Result;
   end Product;

   --  One modular engine, instantiated for Big_Integers and for a native
   --  Montgomery form below 2**127. Every routine returns a proper factor
   --  of the (odd) modulus, or the modulus itself when nothing was found.
   generic
      type Ctx is private;
      type Num is private;
      with function Make (N : Big) return Ctx;
      with function Encode (C : Ctx; V : Big) return Num;
      with function Add (C : Ctx; A, B : Num) return Num;
      with function Sub (C : Ctx; A, B : Num) return Num;
      with function Mul (C : Ctx; A, B : Num) return Num;
      with function Gcd_N (C : Ctx; A : Num) return Big;
   package Engine is
      --  PP.pm: _factor_pbrent (batched Brent rho).
      function Brent (N, Pa : Big; Rounds : Natural) return Big;
      --  PP.pm: _factor_prho (Floyd cycle, 32 steps per gcd).
      function Floyd (N, Pa : Big; Rounds : Natural) return Big;
      --  PP.pm: _factor_pminus1 (stage one by chunks, stage two by gaps).
      function Pminus1 (N : Big; B1, B2 : U64) return Big;
      --  ECM.pm: _factor_tiny (Suyama curves, two stages).
      function Ecm
        (N : Big; B1, B2 : U64; Curves, Offset : Natural) return Big;
      --  factor.c: pplus1_factor and pp1_pow (Williams p+1, one stage
      --  through B1, start values 7 and 11). Returns the last gcd.
      function Pplus1 (N : Big; B1 : U64) return Big;
   end Engine;

   package body Engine is
      type Point is record
         X, Z : Num;
      end record;
      function Pow (C : Ctx; Base : Num; E : U64) return Num;
      function Dbl (C : Ctx; A24 : Num; P : Point) return Point;
      function Dadd (C : Ctx; P, Q, D : Point) return Point;
      function Ladder (C : Ctx; A24 : Num; P : Point; K : U64) return Point;
      function Largest_Power (Q, Bound : U64) return U64;

      --  Left-to-right square and multiply; E is at least one.
      function Pow (C : Ctx; Base : Num; E : U64) return Num is
         R : Num := Base;
         Top : Natural := 63;
      begin
         while Top > 0 and then (E and 2 ** Top) = 0 loop
            Top := Top - 1;
         end loop;
         for Bit in reverse 0 .. Top - 1 loop
            R := Mul (C, R, R);
            if (E and 2 ** Bit) /= 0 then
               R := Mul (C, R, Base);
            end if;
         end loop;
         return R;
      end Pow;

      --  Largest power of the prime Q that does not exceed Bound.
      function Largest_Power (Q, Bound : U64) return U64 is
         K : U64 := Q;
      begin
         while K <= Bound / Q loop
            K := K * Q;
         end loop;
         return K;
      end Largest_Power;

      function Brent (N, Pa : Big; Rounds : Natural) return Big is
         C : constant Ctx := Make (N);
         One : constant Num := Encode (C, 1);
         Eleven : constant Num := Encode (C, 11);
         Step : Num := Encode (C, Pa);
         Xi : Num := Encode (C, 2);
         Xm : Num := Xi;
         Save : Num := Xi;
         M : Num := Xi;
         Left : Natural := Rounds;
         R : Natural := 1;
         Rleft, Count : Natural;
         Fails : Integer := 6;
         F : Big := 1;
         Inner : constant := 64;
      begin
         while Left > 0 loop
            Rleft := Natural'Min (R, Left);
            while Rleft > 0 loop
               Count := Natural'Min (Rleft, Inner);
               Save := Xi;
               Rleft := Rleft - Count;
               Left := Left - Count;
               Xi := Add (C, Mul (C, Xi, Xi), Step);
               M := Sub (C, Xm, Xi);
               for K in 2 .. Count loop
                  Xi := Add (C, Mul (C, Xi, Xi), Step);
                  M := Mul (C, M, Sub (C, Xm, Xi));
               end loop;
               F := Gcd_N (C, M);
               exit when F /= 1;
            end loop;
            if F = 1 then
               R := (if R > Natural'Last / 2 then Natural'Last else 2 * R);
               Xm := Xi;
            else
               if F = N then
                  --  Back up to the batch start to find the factor.
                  Xi := Save;
                  loop
                     Xi := Add (C, Mul (C, Xi, Xi), Step);
                     F := Gcd_N (C, Sub (C, Xi, Xm));
                     exit when F /= 1 or else R = 0;
                     R := R - 1;
                  end loop;
               end if;
               if F /= 1 and then F /= N then
                  return F;
               end if;
               exit when Fails <= 0;
               Fails := Fails - 1;
               Xm := Add (C, Xm, Eleven);
               Xi := Xm;
               Step := Add (C, Step, One);
               R := 1;
               F := 1;
            end if;
         end loop;
         return N;
      end Brent;

      function Floyd (N, Pa : Big; Rounds : Natural) return Big is
         C : constant Ctx := Make (N);
         One : constant Num := Encode (C, 1);
         Step : constant Num := Encode (C, Pa);
         U : Num := Encode (C, 7);
         V : Num := U;
         Old_U, Old_V, M : Num;
         F : Big;
         Outer : constant Natural :=
           Rounds / 32 + (if Rounds mod 32 /= 0 then 1 else 0);
      begin
         for Iteration in 1 .. Outer loop
            Old_U := U;
            Old_V := V;
            M := One;
            for K in 1 .. 32 loop
               U := Add (C, Mul (C, U, U), Step);
               V := Add (C, Mul (C, V, V), Step);
               V := Add (C, Mul (C, V, V), Step);
               M := Mul (C, M, Sub (C, U, V));
            end loop;
            F := Gcd_N (C, M);
            if F = N then
               U := Old_U;
               V := Old_V;
               for K in 1 .. 32 loop
                  U := Add (C, Mul (C, U, U), Step);
                  V := Add (C, Mul (C, V, V), Step);
                  V := Add (C, Mul (C, V, V), Step);
                  F := Gcd_N (C, Sub (C, U, V));
                  exit when F /= 1;
               end loop;
               return (if F = 1 then N else F);
            elsif F /= 1 then
               return F;
            end if;
         end loop;
         return N;
      end Floyd;

      function Pminus1 (N : Big; B1, B2 : U64) return Big is
         C : constant Ctx := Make (N);
         One : constant Num := Encode (C, 1);
         Bound : constant U64 := B1;
         Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
           Math_Prime_Util.Sieve.Primes (Bound);
         Pa : Num := Encode (C, 2);
         Saved : Num := Pa;
         Chunk : U64 := 1;
         Chunk_First : Natural := 0;
         Gap_Max : constant := 127;
         F : Big := 1;
         procedure Redo (First, Last : Natural);
         procedure Redo (First, Last : Natural) is
         begin
            Pa := Saved;
            for I in First .. Last loop
               Pa := Pow (C, Pa, Largest_Power (Primes (I), Bound));
               F := Gcd_N (C, Sub (C, Pa, One));
               exit when F /= 1;
            end loop;
         end Redo;
         procedure Flush (Last : Natural; Done : out Boolean);
         procedure Flush (Last : Natural; Done : out Boolean) is
         begin
            Done := False;
            if Chunk = 1 then
               return;
            end if;
            Pa := Pow (C, Pa, Chunk);
            F := Gcd_N (C, Sub (C, Pa, One));
            if F = N then
               Redo (Chunk_First, Last);
               Done := True;
            elsif F /= 1 then
               Done := True;
            else
               Saved := Pa;
            end if;
            Chunk := 1;
            Chunk_First := Last + 1;
         end Flush;
         Done : Boolean := False;
      begin
         if B1 < 7 then
            return N;
         end if;
         for I in Primes.First_Index .. Primes.Last_Index loop
            declare
               K : constant U64 := Largest_Power (Primes (I), Bound);
            begin
               if Chunk > 2 ** 62 / K then
                  Flush (I - 1, Done);
                  exit when Done;
               end if;
               Chunk := Chunk * K;
            end;
         end loop;
         if not Done then
            Flush (Primes.Last_Index, Done);
         end if;
         if Done then
            return (if F = N then N else F);
         end if;
         if B2 <= B1 then
            return N;
         end if;
         declare
            Later : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
              Math_Prime_Util.Sieve.Primes (B1 + 1, B2);
            Bm : constant Num := Pa;
            Bm2 : constant Num := Mul (C, Bm, Bm);
            type Gap_Table is array (1 .. Gap_Max) of Num;
            Table : Gap_Table;
            Prev, Gap : U64;
            Cur, Acc : Num;
            Count : Natural := 0;
         begin
            if Later.Is_Empty then
               return N;
            end if;
            Table (1) := Bm2;
            for G in 2 .. Gap_Max loop
               Table (G) := Mul (C, Table (G - 1), Bm2);
            end loop;
            Prev := Later (Later.First_Index);
            Cur := Pow (C, Bm, Prev);
            Acc := Sub (C, Cur, One);
            for I in Later.First_Index + 1 .. Later.Last_Index loop
               Gap := Later (I) - Prev;
               Cur := Mul
                 (C, Cur,
                  (if Gap / 2 <= Gap_Max then Table (Natural (Gap / 2))
                   else Pow (C, Bm, Gap)));
               Acc := Mul (C, Acc, Sub (C, Cur, One));
               Prev := Later (I);
               Count := Count + 1;
               if Count mod 128 = 0 then
                  F := Gcd_N (C, Acc);
                  exit when F /= 1;
               end if;
            end loop;
            if F = 1 then
               F := Gcd_N (C, Acc);
            end if;
            return (if F = 1 then N else F);
         end;
      end Pminus1;

      --  x-only doubling on a Montgomery curve with A24 = (A + 2) / 4.
      function Dbl (C : Ctx; A24 : Num; P : Point) return Point is
         U : constant Num := Sub (C, P.X, P.Z);
         V : constant Num := Add (C, P.X, P.Z);
         U2 : constant Num := Mul (C, U, U);
         V2 : constant Num := Mul (C, V, V);
         W : constant Num := Sub (C, V2, U2);
      begin
         return (X => Mul (C, U2, V2),
                 Z => Mul (C, W, Add (C, U2, Mul (C, A24, W))));
      end Dbl;

      --  x-only differential addition P + Q, given D = P - Q.
      function Dadd (C : Ctx; P, Q, D : Point) return Point is
         U : constant Num :=
           Mul (C, Sub (C, P.X, P.Z), Add (C, Q.X, Q.Z));
         V : constant Num :=
           Mul (C, Add (C, P.X, P.Z), Sub (C, Q.X, Q.Z));
         S : constant Num := Add (C, U, V);
         T : constant Num := Sub (C, U, V);
      begin
         return (X => Mul (C, Mul (C, S, S), D.Z),
                 Z => Mul (C, Mul (C, T, T), D.X));
      end Dadd;

      --  Montgomery ladder; K is at least one.
      function Ladder (C : Ctx; A24 : Num; P : Point; K : U64) return Point
      is
         P0 : Point := P;
         P1 : Point;
         Top : Natural := 63;
      begin
         if K = 1 then
            return P;
         end if;
         P1 := Dbl (C, A24, P);
         if K = 2 then
            return P1;
         end if;
         while (K and 2 ** Top) = 0 loop
            Top := Top - 1;
         end loop;
         for Bit in reverse 0 .. Top - 1 loop
            if (K and 2 ** Bit) /= 0 then
               P0 := Dadd (C, P0, P1, P);
               P1 := Dbl (C, A24, P1);
            else
               P1 := Dadd (C, P0, P1, P);
               P0 := Dbl (C, A24, P0);
            end if;
         end loop;
         return P0;
      end Ladder;

      function Ecm
        (N : Big; B1, B2 : U64; Curves, Offset : Natural) return Big
      is
         C : constant Ctx := Make (N);
         Primes : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
           Math_Prime_Util.Sieve.Primes (B1);
         Later : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
           (if B2 > B1 and then B1 >= 105
            then Math_Prime_Util.Sieve.Primes (B1 + 1, B2)
            else Math_Prime_Util.Sieve.Prime_Vectors.Empty_Vector);
         Sigmas : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
           Math_Prime_Util.Sieve.Primes
             (11, 12 * U64 (Offset + Curves) + 200);
         Giant : constant := 210;
         Half : constant := 105;
         type Baby_Table is array (1 .. Half) of Point;
         F : Big;

         --  Stage two of one curve; returns a factor or the modulus.
         function Stage_Two (A24 : Num; Q : Point) return Big;
         function Stage_Two (A24 : Num; Q : Point) return Big is
            Baby : Baby_Table;
            Q2 : constant Point := Dbl (C, A24, Q);
            Step : constant Point := Ladder (C, A24, Q, Giant);
            Prev, Cur, Next : Point;
            Cur_M : U64;
            Acc : Num := Encode (C, 1);
            Count : Natural := 0;
            G : Big;
         begin
            Baby (1) := Q;
            Baby (3) := Dadd (C, Q2, Q, Q);
            for J in 2 .. Half / 2 loop
               Baby (2 * J + 1) :=
                 Dadd (C, Baby (2 * J - 1), Q2, Baby (2 * J - 3));
            end loop;
            Cur_M := (Later (Later.First_Index) + Half) / Giant;
            Cur := Ladder (C, A24, Q, Giant * Cur_M);
            if Cur_M > 1 then
               Prev := Ladder (C, A24, Q, Giant * (Cur_M - 1));
            end if;
            for P of Later loop
               declare
                  M : constant U64 := (P + Half) / Giant;
                  J : constant U64 :=
                    (if P > Giant * M then P - Giant * M else Giant * M - P);
               begin
                  while Cur_M < M loop
                     Next := (if Cur_M = 1 then Dbl (C, A24, Cur)
                              else Dadd (C, Cur, Step, Prev));
                     Prev := Cur;
                     Cur := Next;
                     Cur_M := Cur_M + 1;
                  end loop;
                  Acc := Mul
                    (C, Acc,
                     Sub (C, Mul (C, Cur.X, Baby (Natural (J)).Z),
                          Mul (C, Baby (Natural (J)).X, Cur.Z)));
               end;
               Count := Count + 1;
               if Count mod 64 = 0 then
                  G := Gcd_N (C, Acc);
                  if G /= 1 then
                     return G;
                  end if;
               end if;
            end loop;
            return Gcd_N (C, Acc);
         end Stage_Two;
      begin
         for Curve in 0 .. Curves - 1 loop
            declare
               Sg : constant Big :=
                 To_Big (Sigmas (Sigmas.First_Index
                                 + (Offset + Curve) mod
                                   Natural (Sigmas.Length)));
               U : constant Big := Sg * Sg - 5;
               V : constant Big := 4 * Sg;
               U3 : constant Big := U * U mod N * U mod N;
               V3 : constant Big := V * V mod N * V mod N;
               Umv : constant Big := (U - V) mod N;
               Umv3 : constant Big := Umv * Umv mod N * Umv mod N;
               Den : constant Big := U3 * V * 16 mod N;
               Num_A : constant Big :=
                 (-(Umv3 * ((3 * U + V) mod N) mod N)) mod N;
               G : constant Big := Math_Prime_Util.Big.Arith.Gcd (Den, N);
               Inv : Optional_Big;
               A24 : Num;
               Q : Point;
               Count : Natural := 0;
               Dead : Boolean := False;
               Z : Big;
            begin
               if G = N then
                  Dead := True;
               elsif G /= 1 then
                  return G;
               else
                  Inv := Math_Prime_Util.Big.Arith.Invmod (Den, N);
                  Dead := not Inv.Defined;
               end if;
               if not Dead then
                  A24 := Encode (C, Num_A * Inv.Value mod N);
                  Q := (X => Encode (C, U3), Z => Encode (C, V3));
                  for P of Primes loop
                     Q := Ladder (C, A24, Q, Largest_Power (P, B1));
                     Count := Count + 1;
                     if Count mod 64 = 0 then
                        Z := Gcd_N (C, Q.Z);
                        if Z = N then
                           Dead := True;
                           exit;
                        elsif Z /= 1 then
                           return Z;
                        end if;
                     end if;
                  end loop;
               end if;
               if not Dead then
                  Z := Gcd_N (C, Q.Z);
                  if Z = N then
                     Dead := True;
                  elsif Z /= 1 then
                     return Z;
                  end if;
               end if;
               if not Dead and then not Later.Is_Empty then
                  F := Stage_Two (A24, Q);
                  if F /= 1 and then F /= N then
                     return F;
                  end if;
               end if;
            end;
         end loop;
         return N;
      end Ecm;

      function Pplus1 (N : Big; B1 : U64) return Big is
         C : constant Ctx := Make (N);
         Two : constant Num := Encode (C, 2);
         X1 : Num := Encode (C, 7);
         X2 : Num := Encode (C, 11);
         Sqrt_B1 : constant U64 := Math_Prime_Util.Int.Sqrtint (B1);
         F : Big := 1;
         Low : U64 := 2;
         High : U64;
         Found : Boolean := False;
         --  pp1_pow: X becomes V_E (X, 1) by the Lucas ladder; E >= 2.
         procedure Lucas_Pow (X : in out Num; E : U64);
         procedure Lucas_Pow (X : in out Num; E : U64) is
            X0 : constant Num := X;
            Y : Num := Sub (C, Mul (C, X, X), Two);
            T : Num;
            Top : Natural := 63;
         begin
            while (E and 2 ** Top) = 0 loop
               Top := Top - 1;
            end loop;
            for Bit in reverse 0 .. Top - 1 loop
               T := Sub (C, Mul (C, X, Y), X0);
               if (E and 2 ** Bit) /= 0 then
                  X := T;
                  Y := Sub (C, Mul (C, Y, Y), Two);
               else
                  Y := T;
                  X := Sub (C, Mul (C, X, X), Two);
               end if;
            end loop;
         end Lucas_Pow;
         --  One start value: the ladder, then the gcd when X is not two.
         procedure Step (X : in out Num; E : U64);
         procedure Step (X : in out Num; E : U64) is
         begin
            Lucas_Pow (X, E);
            if X /= Two then
               F := Gcd_N (C, Sub (C, X, Two));
               Found := F /= 1 and then F /= N;
            end if;
         end Step;
      begin
         --  The primes through B1 in segments, as START_DO_FOR_EACH_PRIME.
         while not Found and then Low <= B1 loop
            High := (if B1 - Low > 65_535 then Low + 65_535 else B1);
            for P of Math_Prime_Util.Sieve.Primes (Low, High) loop
               declare
                  K : U64 := P;
               begin
                  if P < Sqrt_B1 then
                     while K <= B1 / P loop
                        K := K * P;
                     end loop;
                  end if;
                  Step (X1, K);
                  exit when Found;
                  Step (X2, K);
                  exit when Found;
               end;
            end loop;
            exit when High = B1;
            Low := High + 1;
         end loop;
         return F;
      end Pplus1;
   end Engine;

   --  Big_Integer arithmetic for the engine.
   type Big_Ctx is record
      N : Big;
   end record;
   function Big_Make (N : Big) return Big_Ctx is ((N => N));
   function Big_Enc (C : Big_Ctx; V : Big) return Big is (V mod C.N);
   function Big_Add (C : Big_Ctx; A, B : Big) return Big;
   function Big_Sub (C : Big_Ctx; A, B : Big) return Big;
   function Big_Mul (C : Big_Ctx; A, B : Big) return Big is (A * B mod C.N);
   function Big_Gcd (C : Big_Ctx; A : Big) return Big is (Ar.Gcd (A, C.N));
   function Big_Add (C : Big_Ctx; A, B : Big) return Big is
      S : constant Big := A + B;
   begin
      return (if S >= C.N then S - C.N else S);
   end Big_Add;
   function Big_Sub (C : Big_Ctx; A, B : Big) return Big is
   begin
      return (if A >= B then A - B else A + C.N - B);
   end Big_Sub;
   package Big_Engine is new Engine
     (Ctx => Big_Ctx, Num => Big, Make => Big_Make, Encode => Big_Enc,
      Add => Big_Add, Sub => Big_Sub, Mul => Big_Mul, Gcd_N => Big_Gcd);

   --  Montgomery form (R = 2**128) for odd moduli below 2**127.
   type Mont_Ctx is record
      N, Ninv, R2 : U128;
   end record;
   type Wide_Product is record
      Hi, Lo : U128;
   end record;
   Low_Mask : constant U128 := 16#FFFF_FFFF_FFFF_FFFF#;
   function Mul_Wide (A, B : U128) return Wide_Product;
   function Mont_Make (N : Big) return Mont_Ctx;
   function Mont_Mul (C : Mont_Ctx; A, B : U128) return U128;
   function Mont_Enc (C : Mont_Ctx; V : Big) return U128 is
     (Mont_Mul (C, To_U128 (V mod To_Big (C.N)), C.R2));
   function Mont_Add (C : Mont_Ctx; A, B : U128) return U128;
   function Mont_Sub (C : Mont_Ctx; A, B : U128) return U128;
   function Mont_Gcd (C : Mont_Ctx; A : U128) return Big;
   --  Full 256-bit product of two 128-bit values.
   function Mul_Wide (A, B : U128) return Wide_Product is
      A0 : constant U128 := A and Low_Mask;
      A1 : constant U128 := Interfaces.Shift_Right (A, 64);
      B0 : constant U128 := B and Low_Mask;
      B1 : constant U128 := Interfaces.Shift_Right (B, 64);
      P00 : constant U128 := A0 * B0;
      P01 : constant U128 := A0 * B1;
      P10 : constant U128 := A1 * B0;
      P11 : constant U128 := A1 * B1;
      Mid : constant U128 :=
        Interfaces.Shift_Right (P00, 64) + (P01 and Low_Mask)
        + (P10 and Low_Mask);
   begin
      return (Hi => P11 + Interfaces.Shift_Right (P01, 64)
                    + Interfaces.Shift_Right (P10, 64)
                    + Interfaces.Shift_Right (Mid, 64),
              Lo => (P00 and Low_Mask) or Interfaces.Shift_Left (Mid, 64));
   end Mul_Wide;
   --  Set up the constants for an odd N below 2**127: -1/N and R*R mod N,
   --  both modulo 2**128 (the modular type wraps by definition).
   function Mont_Make (N : Big) return Mont_Ctx is
      Nv : constant U128 := To_U128 (N);
      Inv : U128 := Nv;
      R : U128 := (0 - Nv) mod Nv;
   begin
      for Step in 1 .. 7 loop
         Inv := Inv * (2 - Nv * Inv);
      end loop;
      for Step in 1 .. 128 loop
         R := R + R;
         if R >= Nv then
            R := R - Nv;
         end if;
      end loop;
      return (N => Nv, Ninv => 0 - Inv, R2 => R);
   end Mont_Make;
   --  Montgomery product A * B / R mod N (REDC; N below 2**127 keeps the
   --  sum inside 128 bits).
   function Mont_Mul (C : Mont_Ctx; A, B : U128) return U128 is
      T : constant Wide_Product := Mul_Wide (A, B);
      H : constant U128 := Mul_Wide (T.Lo * C.Ninv, C.N).Hi;
      R : U128 := T.Hi + H;
   begin
      if T.Lo /= 0 then
         R := R + 1;
      end if;
      return (if R >= C.N then R - C.N else R);
   end Mont_Mul;
   function Mont_Add (C : Mont_Ctx; A, B : U128) return U128 is
      S : constant U128 := A + B;
   begin
      return (if S >= C.N then S - C.N else S);
   end Mont_Add;
   function Mont_Sub (C : Mont_Ctx; A, B : U128) return U128 is
   begin
      return (if A >= B then A - B else A + (C.N - B));
   end Mont_Sub;
   function Mont_Gcd (C : Mont_Ctx; A : U128) return Big is
      X : U128 := A;
      Y : U128 := C.N;
      T : U128;
   begin
      while Y /= 0 loop
         T := X mod Y;
         X := Y;
         Y := T;
      end loop;
      return To_Big (X);
   end Mont_Gcd;
   package Native_Engine is new Engine
     (Ctx => Mont_Ctx, Num => U128, Make => Mont_Make, Encode => Mont_Enc,
      Add => Mont_Add, Sub => Mont_Sub, Mul => Mont_Mul, Gcd_N => Mont_Gcd);

   function Native_Ok (N : Big) return Boolean is
     (N < Native_Limit and then N > 3 and then N mod 2 = 1);
   --  Engine calls: the native form when the modulus allows it.
   function Run_Brent (N, Pa : Big; Rounds : Natural) return Big is
     (if Native_Ok (N) then Native_Engine.Brent (N, Pa, Rounds)
      else Big_Engine.Brent (N, Pa, Rounds));
   function Run_Floyd (N, Pa : Big; Rounds : Natural) return Big is
     (if Native_Ok (N) then Native_Engine.Floyd (N, Pa, Rounds)
      else Big_Engine.Floyd (N, Pa, Rounds));
   function Run_Pminus1 (N : Big; B1, B2 : U64) return Big is
     (if Native_Ok (N) then Native_Engine.Pminus1 (N, B1, B2)
      else Big_Engine.Pminus1 (N, B1, B2));
   function Run_Ecm
     (N : Big; B1, B2 : U64; Curves, Offset : Natural) return Big is
     (if Native_Ok (N) then Native_Engine.Ecm (N, B1, B2, Curves, Offset)
      else Big_Engine.Ecm (N, B1, B2, Curves, Offset));
   function Run_Pplus1 (N : Big; B1 : U64) return Big is
     (if Native_Ok (N) then Native_Engine.Pplus1 (N, B1)
      else Big_Engine.Pplus1 (N, B1));

   --  PP.pm: _basic_factor and the prime test the split functions share.
   --  Done is True when Found already holds the whole answer; otherwise
   --  Rest is a composite with no factor 2, 3 or 5.
   procedure Prologue
     (N : Big; Found : in out Int_Vector; Rest : out Big; Done : out Boolean)
  ;
   procedure Prologue
     (N : Big; Found : in out Int_Vector; Rest : out Big; Done : out Boolean)
   is
      type Small_List is array (1 .. 3) of Positive;
      Basic : constant Small_List := [2, 3, 5];
   begin
      Rest := N;
      Done := True;
      if N < 4 then
         if N /= 1 then
            Found.Append (N);
         end if;
         return;
      end if;
      for P of Basic loop
         declare
            Divisor : constant Big := BI.To_Big_Integer (P);
         begin
            while Rest mod Divisor = 0 loop
               Found.Append (Divisor);
               Rest := Rest / Divisor;
            end loop;
         end;
      end loop;
      if Rest < 4 then
         return;
      elsif Pr.Is_Prime (Rest) /= 0 then
         Found.Append (Rest);
         return;
      end if;
      Done := False;
   end Prologue;
   --  PP.pm: _found_factor. A factor of one or N means no split.
   procedure Found_Split (F, N : Big; Found : in out Int_Vector);
   procedure Found_Split (F, N : Big; Found : in out Int_Vector) is
   begin
      if F = 1 or else F = N then
         Found.Append (N);
      else
         declare
            Q : constant Big := N / F;
         begin
            Found.Append (if F < Q then F else Q);
            Found.Append (if F < Q then Q else F);
         end;
      end if;
   end Found_Split;
   --  Append a native factor list.
   procedure Append_List (L : Native.Factor_List; Found : in out Int_Vector);
   procedure Append_List (L : Native.Factor_List; Found : in out Int_Vector)
   is
   begin
      for I in 1 .. L.Count loop
         Found.Append (To_Big (L.Value (I)));
      end loop;
   end Append_List;

   --  True when R is a square modulo M.
   function Is_Residue (R, M : Natural) return Boolean is
     (for some Y in 0 .. M - 1 => Y * Y mod M = R);
   --  True when X is a perfect square; Root is then its square root. The
   --  native test below 2**64, residue filters and the root above it.
   function Square_Root (X : Big; Root : out Big) return Boolean;
   function Square_Root (X : Big; Root : out Big) return Boolean is
   begin
      Root := 0;
      if X < 0 then
         return False;
      elsif Fits_U64 (X) then
         if not Math_Prime_Util.Int.Is_Square (To_U64 (X)) then
            return False;
         end if;
         Root := To_Big (Math_Prime_Util.Int.Sqrtint (To_U64 (X)));
         return True;
      elsif not Is_Residue (BI.To_Integer (X mod 64), 64)
        or else not Is_Residue (BI.To_Integer (X mod 63), 63)
        or else not Is_Residue (BI.To_Integer (X mod 65), 65)
        or else not Is_Residue (BI.To_Integer (X mod 11), 11)
      then
         return False;
      end if;
      Root := Ar.Sqrtint (X);
      return Root * Root = X;
   end Square_Root;

   --  factor.c: squfof_multipliers (Gower and Wagstaff, sorted by F()).
   type Multiplier_List is array (1 .. 38) of Positive;
   Squfof_Multipliers : constant Multiplier_List :=
     [3 * 5 * 7 * 11, 3 * 5 * 7, 3 * 5 * 7 * 11 * 13, 3 * 5 * 7 * 13,
      3 * 5 * 7 * 11 * 17, 3 * 5 * 11, 3 * 5 * 7 * 17, 3 * 5,
      3 * 5 * 7 * 11 * 19, 3 * 5 * 11 * 13, 3 * 5 * 7 * 19,
      3 * 5 * 7 * 13 * 17, 3 * 5 * 13, 3 * 7 * 11, 3 * 7, 5 * 7 * 11,
      3 * 7 * 13, 5 * 7, 3 * 5 * 17, 5 * 7 * 13, 3 * 5 * 19, 3 * 11,
      3 * 7 * 17, 3, 3 * 11 * 13, 5 * 11, 3 * 7 * 19, 3 * 13, 5,
      5 * 11 * 13, 5 * 7 * 19, 5 * 13, 7 * 11, 7, 3 * 17, 7 * 13, 11, 1];
   --  factor.c: mult_t, the saved state of one racing multiplier. State
   --  is -1 before the first run, 0 when the multiplier is out, else 1.
   type Square_Form is record
      State : Integer range -1 .. 1 := -1;
      P, Bn, Qn, Q0, B0 : Big := 0;
      It, Imax : U64 := 0;
   end record;
   --  factor.c: squfof_unit. Runs the form of Nn = N * multiplier from its
   --  saved state for Imax more steps; a factor of Nn, or zero.
   function Squfof_Unit (Nn : Big; F : in out Square_Form) return Big;
   function Squfof_Unit (Nn : Big; F : in out Square_Form) return Big is
      P : Big := F.P;
      Bn : Big := F.Bn;
      Qn : Big := F.Qn;
      Q0 : Big := F.Q0;
      B0 : constant Big := F.B0;
      I : U64 := F.It;
      Imax : constant U64 := F.It + F.Imax;
      T1, T2, Root, S, Ro, So, Bbn : Big;
      J : Natural;
      Same : Boolean;
      --  SQUARE_SEARCH_ITERATION.
      procedure Iterate;
      procedure Iterate is
      begin
         T1 := P;
         P := Bn * Qn - P;
         T2 := Qn;
         Qn := Q0 + Bn * (T1 - P);
         Q0 := T2;
         Bn := (B0 + P) / Qn;
         I := I + 1;
      end Iterate;
      --  SYMMETRY_POINT_ITERATION; Repeated is True when Ro repeats.
      procedure Mirror (Repeated : out Boolean);
      procedure Mirror (Repeated : out Boolean) is
      begin
         T1 := Ro;
         Ro := Bbn * So - Ro;
         T2 := So;
         So := S + Bbn * (T1 - Ro);
         S := T2;
         Bbn := (B0 + Ro) / So;
         Repeated := Ro = T1;
      end Mirror;
   begin
      loop
         if I mod 2 = 1 then
            Iterate;
         end if;
         loop
            if I >= Imax then
               F.P := P;
               F.Bn := Bn;
               F.Qn := Qn;
               F.Q0 := Q0;
               F.It := I;
               return 0;
            end if;
            Iterate;
            exit when Square_Root (Qn, Root);
            Iterate;
         end loop;
         S := Root;
         F.It := I;
         --  Reduce to G0, then search for the symmetry point.
         Ro := P + S * ((B0 - P) / S);
         So := (Nn - Ro * Ro) / S;
         Bbn := (B0 + Ro) / So;
         J := 0;
         Symmetry :
         loop
            for Repeat in 1 .. 4 loop
               Mirror (Same);
               exit Symmetry when Same;
            end loop;
            if J > 2_000_000 then
               F.State := 0;
               return 0;
            end if;
            J := J + 1;
         end loop Symmetry;
         T1 := Ar.Gcd (Ro, Nn);
         if T1 > 1 then
            return T1;
         end if;
      end loop;
   end Squfof_Unit;
   --  factor.c: squfof_factor on an odd composite N, without the 62-bit
   --  limit. A factor of N, or one when the rounds run out.
   function Squfof_Big (N : Big; Rounds : U64) return Big;
   function Squfof_Big (N : Big; Rounds : U64) return Big is
      type Form_Array is array (Multiplier_List'Range) of Square_Form;
      Forms : Form_Array;
      Racing : Natural := Multiplier_List'Length;
      Done_Rounds : U64 := 0;
      Mult, Nn, Root, F, Reduced : Big;
   begin
      while Racing > 0 and then Done_Rounds < Rounds loop
         for I in Forms'Range loop
            exit when Done_Rounds >= Rounds;
            if Forms (I).State /= 0 then
               Mult := BI.To_Big_Integer (Squfof_Multipliers (I));
               Nn := N * Mult;
               if Forms (I).State = -1 then
                  Root := Ar.Sqrtint (Nn);
                  Forms (I).State := 1;
                  Forms (I).Q0 := 1;
                  Forms (I).B0 := Root;
                  Forms (I).P := Root;
                  Forms (I).Qn := Nn - Root * Root;
                  if Forms (I).Qn = 0 then
                     return Root;
                  end if;
                  Forms (I).Bn := 2 * Root / Forms (I).Qn;
                  Forms (I).It := 0;
                  Forms (I).Imax :=
                    U64'Min (Rounds,
                             U64'Max (20, To_Bound (Ar.Sqrtint (Root) / 16)));
               end if;
               if Racing = 1 then
                  Forms (I).Imax := Rounds - Done_Rounds;
               end if;
               F := Squfof_Unit (Nn, Forms (I));
               if F > 1 then
                  Reduced := F / Ar.Gcd (F, Mult);
                  if Reduced > 1 then
                     return Reduced;
                  end if;
                  Forms (I).State := 0;
               end if;
               if Forms (I).State = 0 then
                  Racing := Racing - 1;
               end if;
               Done_Rounds := Done_Rounds + Forms (I).Imax;
            end if;
         end loop;
      end loop;
      return 1;
   end Squfof_Big;

   --  factor.c: lehman_factor (Warren D. Smith's core) on an odd composite
   --  N above U64, in exact integers: Tune is 3.5 at this size, trial
   --  division below the cut, then the core for at most Rounds steps (a
   --  step is one multiplier K or one square test). A factor or one.
   function Lehman_Big (N : Big; Rounds : U64) return Big;
   function Lehman_Big (N : Big; Rounds : U64) return Big is
      B : constant Big := 7 * (1 + Ar.Rootint (N, 3)) / 2;
      Cut : constant U64 :=
        (if B / 10 > 65_535 then 65_535
         elsif B / 10 < 84 then 84 else To_U64 (B / 10));
      Bred : constant Big := 8 * B / 343;
      B2 : constant Big := B * B;
      Left : U64 := Rounds;
      Kn : Big := 0;
      K : Big := 1;
      Inc, R, A, Bb, C, U, Kn4, Root4, Root : Big;
   begin
      for P of Math_Prime_Util.Sieve.Primes (3, Cut - 1) loop
         if N mod Small_Big (P) = 0 then
            return Small_Big (P);
         end if;
      end loop;
      Core :
      while K <= Bred and then Left > 0 loop
         Left := Left - 1;
         if K mod 2 = 1 then
            Inc := 4;
            R := (K + N) mod 4;
         else
            Inc := 2;
            R := 1;
         end if;
         Kn := Kn + N;
         Kn4 := 4 * Kn;
         A := Ar.Sqrtint (Kn);
         if A * A = Kn then
            return Ar.Gcd (A, N);
         end if;
         Root4 := Ar.Sqrtint (Kn4);
         A := (if Root4 * Root4 = Kn4 then Root4 else Root4 + 1);
         Bb := A + (Inc + R - A mod Inc) mod Inc;
         C := Bb * Bb - Kn4;
         U := Root4 + B2 / (2 * Root4);
         A := Bb;
         while A <= U loop
            exit Core when Left = 0;
            Left := Left - 1;
            if Square_Root (C, Root) then
               return Ar.Gcd (A + Root, N);
            end if;
            C := C + Inc * (A + A + Inc);
            A := A + Inc;
         end loop;
         K := K + 1;
      end loop Core;
      return 1;
   end Lehman_Big;

   --  PP.pm: trial_factor.
   function Trial_Factor
     (N : BI.Big_Integer; Limit : BI.Big_Integer := 0) return Int_Vector
   is
      Result : Int_Vector;
      Rest : Big := N;
      Lim : Big := Limit;
      Low : U64 := 3;
      High : U64;
   begin
      if N < 4 then
         if N /= 1 then
            Result.Append (N);
         end if;
         return Result;
      end if;
      while Rest mod 2 = 0 loop
         Result.Append (2);
         Rest := Rest / 2;
      end loop;
      if Limit /= 0 and then Limit < 5 then
         Lim := 5;
      end if;
      if Limit = 0 or else Lim * Lim > Rest then
         Lim := Ar.Sqrtint (Rest);
      end if;
      while Rest > 1 and then Lim >= Small_Big (Low) loop
         High := Low + 65_535;
         if Lim < U64_Max and then To_U64 (Lim) < High then
            High := To_U64 (Lim);
         end if;
         for P of Math_Prime_Util.Sieve.Primes (Low, High) loop
            declare
               Divisor : constant Big := Small_Big (P);
            begin
               exit when Divisor > Lim;
               if Rest mod Divisor = 0 then
                  loop
                     Result.Append (Divisor);
                     Rest := Rest / Divisor;
                     exit when Rest mod Divisor /= 0;
                  end loop;
                  exit when Rest = 1;
                  if Lim * Lim >= Rest then
                     Lim := BI.Min (Lim, Ar.Sqrtint (Rest));
                  end if;
               end if;
            end;
         end loop;
         exit when High = U64'Last;
         Low := High + 1;
      end loop;
      if Rest > 1 then
         Result.Append (Rest);
      end if;
      return Result;
   end Trial_Factor;

   --  One factor of the odd composite C, which has no prime factor below
   --  5000 and is not a perfect power: rho, p-1, then the ECM ladder.
   function Find_Factor (C : Big) return Big;
   function Find_Factor (C : Big) return Big is
      F : Big := Run_Brent (C, 1, Rho_Rounds);
      B1 : U64 := Ecm_Start;
      Curves : Natural := 16;
      Offset : Natural := 0;
   begin
      if F /= C then
         return F;
      end if;
      F := Run_Pminus1 (C, Pm1_Bound, 0);
      if F /= C then
         return F;
      end if;
      loop
         F := Run_Ecm (C, B1, Ecm_Ratio * B1, Curves, Offset);
         if F /= C then
            return F;
         end if;
         Offset := Offset + Curves;
         if B1 < 2 ** 40 then
            B1 := B1 * 4;
            Curves := Curves + 8;
         end if;
      end loop;
   end Find_Factor;
   --  Push the parts of a composite C of the work list: a perfect power
   --  gives its root K times, anything else a found factor and cofactor.
   procedure Split_Composite (C : Big; Work : in out Int_Vector);
   procedure Split_Composite (C : Big; Work : in out Int_Vector) is
      K : constant Natural := Ar.Is_Power_Exp (C);
   begin
      if K >= 2 then
         declare
            Root : constant Big := Ar.Rootint (C, BI.To_Big_Integer (K));
         begin
            for Copy in 1 .. K loop
               Work.Append (Root);
            end loop;
         end;
      else
         declare
            F : constant Big := Find_Factor (C);
         begin
            Work.Append (F);
            Work.Append (C / F);
         end;
      end if;
   end Split_Composite;
   --  Append the native factorization of an unsigned value.
   procedure Add_Native (V : U64; Result : in out Int_Vector);
   procedure Add_Native (V : U64; Result : in out Int_Vector) is
      L : constant Native.Factor_List := Native.Factor (V);
   begin
      for I in 1 .. L.Count loop
         Result.Append (To_Big (L.Value (I)));
      end loop;
   end Add_Native;

   function Factor (N : BI.Big_Integer) return Int_Vector is
      Result : Int_Vector;
      Work : Int_Vector;
   begin
      if N < 4 then
         if N /= 1 then
            Result.Append (N);
         end if;
         return Result;
      elsif Fits_U64 (N) then
         Add_Native (To_U64 (N), Result);
         return Result;
      end if;
      Result := Trial_Factor (N, Trial_Bound);
      if Result.Last_Element >= Trial_Square then
         Work.Append (Result.Last_Element);
         Result.Delete_Last;
      end if;
      while not Work.Is_Empty loop
         declare
            C : constant Big := Work.Last_Element;
         begin
            Work.Delete_Last;
            if C < Trial_Square then
               Result.Append (C);
            elsif Fits_U64 (C) then
               Add_Native (To_U64 (C), Result);
            elsif Pr.Is_Prime (C) /= 0 then
               Result.Append (C);
            else
               Split_Composite (C, Work);
            end if;
         end;
      end loop;
      Sorting.Sort (Result);
      return Result;
   end Factor;

   function Factor_Exp (N : BI.Big_Integer) return Prime_Power_Vector is
      Result : Prime_Power_Vector;
   begin
      if N = 0 then
         Result.Append (Prime_Power'(Prime => 0, Exponent => 1));
         return Result;
      end if;
      for P of Factor (N) loop
         if not Result.Is_Empty and then Result.Last_Element.Prime = P then
            Result.Reference (Result.Last_Index).Exponent :=
              Result.Last_Element.Exponent + 1;
         else
            Result.Append (Prime_Power'(Prime => P, Exponent => 1));
         end if;
      end loop;
      return Result;
   end Factor_Exp;

   function Ecm_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 0;
      B2 : BI.Big_Integer := 0; Curves : BI.Big_Integer := 10)
      return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
      F : Big;
      Level_B1 : U64 := Ecm_Start;
      Offset : Natural := 0;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      end if;
      F := Rest;
      if B1 = 0 then
         --  ECM.pm: the ramp of seven levels, 40 curves each.
         for Level in 1 .. 7 loop
            F := Run_Ecm
              (Rest, Level_B1, 20 * Level_B1, 40, Offset);
            exit when F /= Rest;
            Offset := Offset + 40;
            Level_B1 := Level_B1 * 4;
         end loop;
      else
         F := Run_Ecm
           (Rest, To_Bound (B1),
            To_Bound (if B2 > 0 then B2 else 20 * B1), To_Count (Curves), 0);
      end if;
      Found_Split (F, Rest, Found);
      return Found;
   end Ecm_Factor;

   function Holf_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 8_000_000;
      Startpos : BI.Big_Integer := 1) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
      First : constant U64 :=
        (if Startpos < 1 then 1 else To_Bound (Startpos));
      Last : constant U64 := First + To_Bound (Rounds) - 1;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      elsif Rounds = 0 then
         Found.Append (Rest);
         return Found;
      end if;
      for I in First .. Last loop
         declare
            Ni : constant Big := Rest * To_Big (I);
            S : Big := Ar.Sqrtint (Ni);
         begin
            if S * S = Ni then
               Found.Append (Rest);
               return Found;
            end if;
            S := S + 1;
            declare
               M : constant Big := S * S - Ni;
            begin
               if Ar.Is_Square (M) then
                  Found_Split
                    (Ar.Gcd (Rest, abs (S - Ar.Sqrtint (M))), Rest, Found);
                  return Found;
               end if;
            end;
         end;
      end loop;
      Found.Append (Rest);
      return Found;
   end Holf_Factor;

   function Pbrent_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000;
      A : BI.Big_Integer := 1) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if not Done then
         Found_Split
           (Run_Brent (Rest, A, To_Count (Rounds)), Rest, Found);
      end if;
      return Found;
   end Pbrent_Factor;

   function Pminus1_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 1_000_000;
      B2 : BI.Big_Integer := 0) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if not Done then
         Found_Split
           ((if B1 < 7 then Rest
             else Run_Pminus1
                    (Rest, To_Bound (B1),
                     To_Bound (if B2 > 0 then B2 else 10 * B1))),
            Rest, Found);
      end if;
      return Found;
   end Pminus1_Factor;

   function Pplus1_Factor
     (N : BI.Big_Integer; B1 : BI.Big_Integer := 200) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      elsif Fits_U64 (Rest) then
         Append_List
           (Native.Pplus1_Factor (To_U64 (Rest), To_Bound (B1)), Found);
      else
         Found_Split (Run_Pplus1 (Rest, To_Bound (B1)), Rest, Found);
      end if;
      return Found;
   end Pplus1_Factor;

   function Prho_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000;
      A : BI.Big_Integer := 3) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if not Done then
         Found_Split (Run_Floyd (Rest, A, To_Count (Rounds)), Rest, Found);
      end if;
      return Found;
   end Prho_Factor;

   function Squfof_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000)
      return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      elsif Fits_U64 (Rest) then
         Append_List
           (Native.Squfof_Factor (To_U64 (Rest), To_Bound (Rounds)), Found);
      else
         Found_Split (Squfof_Big (Rest, To_Bound (Rounds)), Rest, Found);
      end if;
      return Found;
   end Squfof_Factor;

   function Lehman_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 4_000_000)
      return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      elsif Fits_U64 (Rest) then
         Append_List (Native.Lehman_Factor (To_U64 (Rest)), Found);
      else
         Found_Split (Lehman_Big (Rest, To_Bound (Rounds)), Rest, Found);
      end if;
      return Found;
   end Lehman_Factor;

   --  Lucas V_K (P, 1) modulo N by the doubling ladder.
   function Lucas_V (P, K, N : Big) return Big;
   function Lucas_V (P, K, N : Big) return Big is
      Vk : Big := 2;
      Vk1 : Big := P mod N;
      Bits : Natural := 0;
      Rest : Big := K;
   begin
      while Rest > 0 loop
         Bits := Bits + 1;
         Rest := Rest / 2;
      end loop;
      for Bit in reverse 0 .. Bits - 1 loop
         declare
            Mixed : constant Big := (Vk * Vk1 - P) mod N;
         begin
            if (K / 2 ** Bit) mod 2 = 1 then
               Vk := Mixed;
               Vk1 := (Vk1 * Vk1 - 2) mod N;
            else
               Vk1 := Mixed;
               Vk := (Vk * Vk - 2) mod N;
            end if;
         end;
      end loop;
      return Vk;
   end Lucas_V;

   function Cheb_Factor
     (N : BI.Big_Integer; B : BI.Big_Integer := 0;
      Initx : BI.Big_Integer := 0) return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      end if;
      declare
         Root : constant Big := Ar.Sqrtint (Rest);
         Bound : constant Big :=
           BI.Min ((if B > 0 then B
                    else 8 * BI.To_Big_Integer (Ar.Logint (Rest, 2)) ** 2),
                   Root);
         Sqrt_B : constant Big := Ar.Sqrtint (Bound);
         Inv : constant Big := Ar.Invmod (2, Rest).Value;
         X : Big := (if Initx > 0 then Initx else 72);
         F : Big := 1;
      begin
         for P of Math_Prime_Util.Sieve.Primes (To_Bound (Bound)) loop
            declare
               Xx : constant Big := (X + X) mod Rest;
               Prime : constant Big := Small_Big (P);
               Power : constant Big :=
                 (if Prime <= Sqrt_B
                  then Prime ** Ar.Logint (Bound, Prime) else Prime);
            begin
               X := Lucas_V (Xx, Power, Rest) * Inv mod Rest;
               F := Ar.Gcd (X - 1, Rest);
               exit when F /= 1;
            end;
         end loop;
         Found_Split (F, Rest, Found);
      end;
      return Found;
   end Cheb_Factor;

   function Fermat_Factor
     (N : BI.Big_Integer; Rounds : BI.Big_Integer := 64_000_000)
      return Int_Vector
   is
      Found : Int_Vector;
      Rest : Big;
      Done : Boolean;
   begin
      Prologue (N, Found, Rest, Done);
      if Done then
         return Found;
      end if;
      declare
         Root : Big := Ar.Sqrtint (Rest);
         Last : Big;
         B2 : Big;
      begin
         if Root * Root = Rest then
            Found_Split (Root, Rest, Found);
            return Found;
         end if;
         Root := Root + 1;
         B2 := Root * Root - Rest;
         Last := Root + Rounds;
         while Root <= Last loop
            if Ar.Is_Square (B2) then
               Found_Split (Root - Ar.Sqrtint (B2), Rest, Found);
               return Found;
            end if;
            Root := Root + 1;
            B2 := Root * Root - Rest;
         end loop;
         Found.Append (Rest);
      end;
      return Found;
   end Fermat_Factor;

   function Divisors
     (N : BI.Big_Integer; Limit : BI.Big_Integer) return Int_Vector
   is
      K : constant Big := BI.Min (Limit, N);
      Result : Int_Vector;
   begin
      if N = 0 or else K = 0 then
         return Result;
      end if;
      Result.Append (1);
      if N = 1 or else K = 1 then
         return Result;
      end if;
      for Item of Factor_Exp (N) loop
         exit when Item.Prime > K;
         declare
            Count : constant Natural := Natural (Result.Length);
            Power : Big := 1;
         begin
            for E in 1 .. Item.Exponent loop
               Power := Power * Item.Prime;
               for I in 1 .. Count loop
                  declare
                     D : constant Big := Result (I) * Power;
                  begin
                     if D <= K then
                        Result.Append (D);
                     end if;
                  end;
               end loop;
            end loop;
         end;
      end loop;
      Sorting.Sort (Result);
      return Result;
   end Divisors;

   function Divisors (N : BI.Big_Integer) return Int_Vector is
     (Divisors (N, N));

   function Divisor_Sum
     (N : BI.Big_Integer; K : BI.Big_Integer := 1) return BI.Big_Integer
   is
      Result : Big := 1;
      Power : constant Natural := BI.To_Integer (K);
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Factor_Exp (N) loop
         if Power = 0 then
            Result := Result * BI.To_Big_Integer (Item.Exponent + 1);
         else
            declare
               Step : constant Big := Item.Prime ** Power;
               Term : Big := 1;
               Total : Big := 1;
            begin
               for E in 1 .. Item.Exponent loop
                  Term := Term * Step;
                  Total := Total + Term;
               end loop;
               Result := Result * Total;
            end;
         end if;
      end loop;
      return Result;
   end Divisor_Sum;

   function Euler_Phi (N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 1;
   begin
      if N <= 0 then
         return 0;
      end if;
      for Item of Factor_Exp (N) loop
         Result :=
           Result * (Item.Prime - 1) * Item.Prime ** (Item.Exponent - 1);
      end loop;
      return Result;
   end Euler_Phi;

   function Carmichael_Lambda (N : BI.Big_Integer) return BI.Big_Integer is
      Result : Big := 1;
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Factor_Exp (N) loop
         declare
            P : constant Big := Item.Prime;
            E : constant Natural := Item.Exponent;
            Part : constant Big :=
              (if P = 2 then
                 (if E = 1 then 1 elsif E = 2 then 2 else 2 ** (E - 2))
               else (P - 1) * P ** (E - 1));
         begin
            Result := Ar.Lcm (Result, Part);
         end;
      end loop;
      return Result;
   end Carmichael_Lambda;

   function Moebius (N : BI.Big_Integer) return Sign_Value is
      Sign : Sign_Value := 1;
   begin
      if N = 0 then
         return 0;
      end if;
      for Item of Factor_Exp (abs N) loop
         if Item.Exponent > 1 then
            return 0;
         end if;
         Sign := -Sign;
      end loop;
      return Sign;
   end Moebius;

   function Is_Square_Free (N : BI.Big_Integer) return Boolean is
   begin
      if N = 0 then
         return False;
      end if;
      for Item of Factor_Exp (N) loop
         if Item.Exponent > 1 then
            return False;
         end if;
      end loop;
      return True;
   end Is_Square_Free;

   function Prime_Omega (N : BI.Big_Integer) return Natural is
     (Natural (Factor_Exp (N).Length));

   function Prime_Bigomega (N : BI.Big_Integer) return Natural is
      Count : Natural := 0;
   begin
      if N = 0 then
         return 1;
      end if;
      for Item of Factor_Exp (N) loop
         Count := Count + Item.Exponent;
      end loop;
      return Count;
   end Prime_Bigomega;
end Math_Prime_Util.Big.Factor;
