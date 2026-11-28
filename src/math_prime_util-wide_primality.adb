with Math_Prime_Util.Int.Wide;
with Math_Prime_Util.Errors;

package body Math_Prime_Util.Wide_Primality with SPARK_Mode => On is
   use Int.Wide;

   function Strong_Test (N, Base : U128) return Boolean is
      D, X, A : U128;
      S : Natural range 0 .. 128 := 0;
   begin
      if N < 3 then
         return N = 2;
      elsif N mod 2 = 0 then
         return False;
      end if;
      A := Base mod N;
      if A <= 1 or else A = N - 1 then
         return True;
      end if;
      D := N - 1;
      while D mod 2 = 0 loop
         D := D / 2;
         S := S + 1;
      end loop;
      X := Powmod (A, D, N);
      if X = 1 or else X = N - 1 then
         return True;
      end if;
      for I in 1 .. S - 1 loop
         X := Mulmod (X, X, N);
         if X = N - 1 then
            return True;
         end if;
      end loop;
      return False;
   end Strong_Test;

   --  jacobi128 for the positive discriminants used by Baillie's search.
   function Jacobi (Input, Modulus : U128) return Integer;
   function Jacobi (Input, Modulus : U128) return Integer is
      A : U128 := Input mod Modulus;
      N : U128 := Modulus;
      Temp : U128;
      J : Integer range -1 .. 1 := 1;
   begin
      while A /= 0 loop
         while A mod 2 = 0 loop
            A := A / 2;
            if N mod 8 in 3 | 5 then
               J := -J;
            end if;
         end loop;
         if A mod 4 = 3 and then N mod 4 = 3 then
            J := -J;
         end if;
         Temp := A;
         A := N mod A;
         N := Temp;
      end loop;
      return (if N = 1 then J else 0);
   end Jacobi;

   --  half_mod128 avoids overflow in (A + N) / 2 for odd N.
   function Half (A, N : U128) return U128;
   function Half (A, N : U128) return U128 is
     (A / 2 + (if A mod 2 = 1 then N / 2 + 1 else 0));

   function Is_Bpsw (N : U128) return Boolean is
      P : U128 := 3;
      Disc, D, Bit, U, V, T, Next_U, Next_V : U128;
      S : Natural range 0 .. 128 := 0;
      J : Integer;
   begin
      if N mod 2 = 0 or else N = U128'Last then
         return False;
      elsif not Strong_Test (N, 2) then
         return False;
      end if;
      --  select_extra_strong_parameters128: Q=1, D=P**2-4.
      loop
         Disc := P * P - 4;
         J := Jacobi (Disc, N);
         if J = 0 and then Gcd (Disc, N) /= N then
            return False;
         end if;
         exit when J = -1;
         if P = 23 and then Is_Square (N) then
            return False;
         elsif P = 65_535 then
            raise Errors.Lucas_Parameter_Exceeded with
              "lucas_extrastrong_params: P exceeded 65535";
         end if;
         P := P + 1;
      end loop;
      D := N + 1;
      while D mod 2 = 0 loop
         D := D / 2;
         S := S + 1;
      end loop;
      U := 1;
      V := P;
      Bit := 2 ** 126;
      while Bit > D loop
         Bit := Bit / 2;
      end loop;
      Bit := Bit / 2;
      --  is_extra_strong_lucas128 in ordinary reduced residues.
      while Bit > 0 loop
         U := Mulmod (U, V, N);
         V := Submod (Mulmod (V, V, N), 2, N);
         if (D / Bit) mod 2 = 1 then
            T := Mulmod (U, Disc, N);
            Next_U := Addmod (Mulmod (U, P, N), V, N);
            Next_V := Addmod (Mulmod (V, P, N), T, N);
            U := Half (Next_U, N);
            V := Half (Next_V, N);
         end if;
         Bit := Bit / 2;
      end loop;
      if U = 0 and then (V = 2 or else V = N - 2) then
         return True;
      end if;
      for I in 1 .. S - 1 loop
         if V = 0 then
            return True;
         end if;
         if I < S - 1 then
            V := Submod (Mulmod (V, V, N), 2, N);
         end if;
      end loop;
      return False;
   end Is_Bpsw;
end Math_Prime_Util.Wide_Primality;
