with Math_Prime_Util.Int.Wide;
with Math_Prime_Util.Primality;
package body Math_Prime_Util.Factor.Wide is
   package IW renames Math_Prime_Util.Int.Wide;
   --  insert_factor128: keep the slots sorted; callers keep the count within
   --  127 because the product of the primes divides the input.
   procedure Add (R : in out Wide_Factor_Result; P : U128);
   procedure Add (R : in out Wide_Factor_Result; P : U128) is
      I : Positive := R.Count + 1;
   begin
      R.Count := R.Count + 1;
      while I > 1 and then R.Value (I - 1) > P loop
         R.Value (I) := R.Value (I - 1);
         I := I - 1;
      end loop;
      R.Value (I) := P;
   end Add;
   --  brent128: a non-trivial factor of the odd composite N, or 0 when the
   --  step budget runs out or the walk collapses. The polynomial is
   --  x**2 + C and every step reduces with the wide modular product.
   function Brent (N, C : U128; Budget : Positive) return U128;
   function Brent (N, C : U128; Budget : Positive) return U128 is
      function Step (V : U128) return U128 is
        (IW.Addmod (IW.Mulmod (V, V, N), C mod N, N));
      function Diff (A, B : U128) return U128 is
        (if A > B then A - B else B - A);
      M : constant := 128;
      R : Natural := 1;
      Spent : Natural := 0;
      X, Y, Ys : U128 := 2;
      Q : U128 := 1;
      G : U128 := 1;
      K : Natural;
   begin
      loop
         X := Y;
         for I in 1 .. R loop
            Y := Step (Y);
         end loop;
         K := 0;
         loop
            Ys := Y;
            for I in 1 .. Natural'Min (M, R - K) loop
               Y := Step (Y);
               Q := IW.Mulmod (Q, Diff (X, Y), N);
            end loop;
            G := IW.Gcd (Q, N);
            K := K + M;
            exit when K >= R or else G /= 1;
         end loop;
         Spent := Spent + R;
         exit when G /= 1;
         if Spent >= Budget then
            return 0;
         end if;
         R := R * 2;
      end loop;
      if G = N then
         --  The batch collapsed: redo it one difference at a time.
         loop
            Ys := Step (Ys);
            G := IW.Gcd (Diff (X, Ys), N);
            exit when G /= 1;
         end loop;
      end if;
      return (if G = N then 0 else G);
   end Brent;
   function Factor
     (N : U128; Budget : Positive := Default_Budget)
      return Wide_Factor_Result
   is
      Result : Wide_Factor_Result;
      Stack : array (1 .. 256) of U128;
      Top : Natural := 0;
      T, F : U128;
      Unsplit : U128 := 1;
      Constants : constant array (1 .. 3) of U128 := [1, 3, 5];
      Small : constant array (1 .. 6) of U128 := [2, 3, 5, 7, 11, 13];
      procedure Add_Native (V : U64);
      procedure Add_Native (V : U64) is
         L : constant Math_Prime_Util.Factor.Factor_List :=
           Math_Prime_Util.Factor.Factor (V);
      begin
         for I in 1 .. L.Count loop
            Add (Result, U128 (L.Value (I)));
         end loop;
      end Add_Native;
   begin
      if N <= U128 (U64'Last) then
         Add_Native (U64 (N));
         return Result;
      end if;
      --  Trial division by 2 and the odd numbers through 2011.
      T := N;
      for D of Small loop
         while T mod D = 0 loop
            Add (Result, D);
            T := T / D;
         end loop;
      end loop;
      for D in 8 .. 1005 loop
         declare
            P : constant U128 := U128 (2 * D - 1);
         begin
            while T mod P = 0 loop
               Add (Result, P);
               T := T / P;
            end loop;
         end;
      end loop;
      Top := 1;
      Stack (1) := T;
      while Top > 0 loop
         T := Stack (Top);
         Top := Top - 1;
         if T = 1 then
            null;
         elsif T <= U128 (U64'Last) then
            Add_Native (U64 (T));
         elsif Primality.Is_Prime (T) then
            Add (Result, T);
         else
            F := 0;
            if IW.Is_Square (T) then
               F := U128 (IW.Sqrtint (T));
            else
               for C of Constants loop
                  F := Brent (T, C, Budget);
                  exit when F /= 0;
               end loop;
            end if;
            if F = 0 then
               Unsplit := Unsplit * T;
            else
               Stack (Top + 1) := F;
               Stack (Top + 2) := T / F;
               Top := Top + 2;
            end if;
         end if;
      end loop;
      Result.Cofactor := Unsplit;
      Result.Complete := Unsplit = 1;
      return Result;
   end Factor;
end Math_Prime_Util.Factor.Wide;
