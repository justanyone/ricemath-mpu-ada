with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Errors;
package body Math_Prime_Util.Big.Primality is
   package Ar renames Math_Prime_Util.Big.Arith;
   subtype Big is BI.Big_Integer;
   type Bit_Array is array (Positive range <>) of Boolean;
   function Powmod (A, K, N : Big) return Big;
   procedure Split (M : Big; S : out Natural; D : out Big);
   function Bits_Of (M : Big) return Bit_Array;
   procedure Lucas_UV (N, P, Q, K : Big; U, V : out Big);
   procedure Lucas_Residues (N, P, Q, K : Big; U, V : out Big);
   procedure Selfridge (N : Big; Q : out Big; Divisor : out Boolean);
   procedure Extra_Strong
     (N, Increment : Big; P : out Big; Divisor : out Boolean);
   function Effective (Bases : Int_Vector) return Int_Vector;
   --  Primes below 1000, found by trial division when the unit elaborates.
   Prime_Count : constant := 168;
   Trial_Count : constant := 25;
   type Prime_Table is array (1 .. Prime_Count) of Positive;
   function Make_Primes return Prime_Table;
   --  Candidates tested per screened window of Next_Prime and Prev_Prime.
   Window : constant := 2_048;
   type Flag_Table is array (1 .. Window) of Boolean;
   function Core (N : Big) return Prime_Result;
   procedure Screen (Base : Big; Up : Boolean; Composite : out Flag_Table);
   function Make_Primes return Prime_Table is
      Result : Prime_Table := [others => 2];
      Count : Natural := 0;
      Divisor : Positive;
   begin
      for C in 2 .. 997 loop
         Divisor := 2;
         while Divisor * Divisor <= C and then C mod Divisor /= 0 loop
            Divisor := Divisor + 1;
         end loop;
         if Divisor * Divisor > C then
            Count := Count + 1;
            Result (Count) := C;
         end if;
      end loop;
      return Result;
   end Make_Primes;
   Sieve_Primes : constant Prime_Table := Make_Primes;
   U64_Max : constant Big := 18_446_744_073_709_551_615;
   Window_Big : constant Big := BI.To_Big_Integer (Window);
   --  Below this the searches test every candidate; above it the window
   --  screen is safe because no candidate is one of the screening primes.
   Direct_Limit : constant Big := 10_000;
   --  PP.pm: Mpowmod for a positive modulus.
   function Powmod (A, K, N : Big) return Big is (Ar.Powmod (A, K, N).Value);
   --  PP.pm: write M = D * 2**S with D odd; M must be positive.
   procedure Split (M : Big; S : out Natural; D : out Big) is
   begin
      S := 0;
      D := M;
      while D mod 2 = 0 loop
         D := D / 2;
         S := S + 1;
      end loop;
   end Split;
   --  Bits of M > 0, least significant first.
   function Bits_Of (M : Big) return Bit_Array is
      Count : Natural := 0;
      Rest : Big := M;
   begin
      while Rest > 0 loop
         Rest := Rest / 2;
         Count := Count + 1;
      end loop;
      return Flags : Bit_Array (1 .. Count) do
         Rest := M;
         for Bit of Flags loop
            Bit := Rest mod 2 = 1;
            Rest := Rest / 2;
         end loop;
      end return;
   end Bits_Of;
   --  PP.pm: lucasuv, reduced modulo N at every step. N > 1, K > 0, and P
   --  and Q already in 0 .. N - 1. Ladder over the bits of K without its
   --  trailing zeros, then a doubling for each trailing zero.
   procedure Lucas_UV (N, P, Q, K : Big; U, V : out Big) is
      S : Natural;
      Odd : Big;
      Uh : Big := 1;
      Vl : Big := 2;
      Vh : Big := P;
      Ql : Big := 1;
      Qh : Big := 1;
   begin
      Split (K, S, Odd);
      declare
         Flags : constant Bit_Array := Bits_Of (Odd);
      begin
         for I in reverse 2 .. Flags'Last loop
            Ql := Ql * Qh mod N;
            if Flags (I) then
               Qh := Ql * Q mod N;
               Uh := Uh * Vh mod N;
               Vl := (Vh * Vl - P * Ql) mod N;
               Vh := (Vh * Vh - 2 * Qh) mod N;
            else
               Qh := Ql;
               Uh := (Uh * Vl - Ql) mod N;
               Vh := (Vh * Vl - P * Ql) mod N;
               Vl := (Vl * Vl - 2 * Ql) mod N;
            end if;
         end loop;
      end;
      Ql := Ql * Qh mod N;
      Qh := Ql * Q mod N;
      Uh := (Uh * Vl - Ql) mod N;
      Vl := (Vh * Vl - P * Ql) mod N;
      Ql := Ql * Qh mod N;
      for Unused in 1 .. S loop
         Uh := Uh * Vl mod N;
         Vl := (Vl * Vl - 2 * Ql) mod N;
         Ql := Ql * Ql mod N;
      end loop;
      U := Uh;
      V := Vl;
   end Lucas_UV;
   --  Lucas U and V for any P and Q modulo N > 1 and K > 0.
   procedure Lucas_Residues (N, P, Q, K : Big; U, V : out Big) is
   begin
      Lucas_UV (N, P mod N, Q mod N, K, U, V);
   end Lucas_Residues;
   --  lucas_seq.c: lucas_seq; PP.pm: lucas_sequence.
   function Lucas_Sequence (N, P, Q, K : BI.Big_Integer) return Sequence_Result
   is
      R : Sequence_Result;
   begin
      if N = 1 then
         return (U => 0, V => 0, Qk => 0);
      end if;
      if K = 0 then
         return (U => 0, V => 2 mod N, Qk => 1);
      end if;
      Lucas_Residues (N, P, Q, K, R.U, R.V);
      R.Qk := Powmod (Q, K, N);
      return R;
   end Lucas_Sequence;
   --  PP.pm: _lucas_selfridge_params. Divisor is set when the search finds
   --  a proper factor of N (then N is composite).
   procedure Selfridge (N : Big; Q : out Big; Divisor : out Boolean) is
      D : Big := 5;
      Sign : Big := 1;
   begin
      Divisor := False;
      Q := 0;
      loop
         declare
            G : constant Big := Ar.Gcd (D, N);
         begin
            if G > 1 and then G /= N then
               Divisor := True;
               return;
            end if;
         end;
         exit when Ar.Kronecker (Sign * D, N) = -1;
         D := D + 2;
         if D > 4_000_000_000 then
            raise Math_Prime_Util.Errors.Lucas_Parameter_Exceeded;
         end if;
         Sign := -Sign;
      end loop;
      Q := (1 - Sign * D) / 4;
   end Selfridge;
   --  PP.pm: _lucas_extrastrong_params. P is the found parameter, with
   --  Q = 1; Divisor as for Selfridge.
   procedure Extra_Strong
     (N, Increment : Big; P : out Big; Divisor : out Boolean)
   is
      D : Big := 5;
   begin
      Divisor := False;
      P := 3;
      loop
         declare
            G : constant Big := Ar.Gcd (D, N);
         begin
            if G > 1 and then G /= N then
               Divisor := True;
               return;
            end if;
         end;
         exit when Ar.Kronecker (D, N) = -1;
         P := P + Increment;
         if P > 65_535 then
            raise Math_Prime_Util.Errors.Lucas_Parameter_Exceeded;
         end if;
         D := P * P - 4;
      end loop;
   end Extra_Strong;
   --  PP.pm: is_lucas_pseudoprime.
   function Is_Lucas_Pseudoprime (N : BI.Big_Integer) return Boolean is
      Q, U, V : Big;
      Divisor : Boolean;
   begin
      if N < 4 then
         return N >= 2;
      elsif N mod 2 = 0 or else Ar.Is_Square (N) then
         return False;
      end if;
      Selfridge (N, Q, Divisor);
      if Divisor then
         return False;
      end if;
      Lucas_Residues (N, 1, Q, N + 1, U, V);
      return U = 0;
   end Is_Lucas_Pseudoprime;
   --  PP.pm: is_strong_lucas_pseudoprime.
   function Is_Strong_Lucas_Pseudoprime (N : BI.Big_Integer) return Boolean is
      Q, U, V, Qk, K : Big;
      S : Natural;
      Divisor : Boolean;
   begin
      if N < 4 then
         return N >= 2;
      elsif N mod 2 = 0 or else Ar.Is_Square (N) then
         return False;
      end if;
      Selfridge (N, Q, Divisor);
      if Divisor then
         return False;
      end if;
      Split (N + 1, S, K);
      Lucas_Residues (N, 1, Q, K, U, V);
      if U = 0 then
         return True;
      end if;
      Qk := Powmod (Q, K, N);
      for R in 0 .. S - 1 loop
         if V = 0 then
            return True;
         end if;
         if R < S - 1 then
            V := (V * V - 2 * Qk) mod N;
            Qk := Qk * Qk mod N;
         end if;
      end loop;
      return False;
   end Is_Strong_Lucas_Pseudoprime;
   --  PP.pm: is_extra_strong_lucas_pseudoprime.
   function Is_Extra_Strong_Lucas_Pseudoprime
     (N : BI.Big_Integer) return Boolean
   is
      P, U, V, K : Big;
      S : Natural;
      Divisor : Boolean;
   begin
      if N < 4 then
         return N >= 2;
      elsif N mod 2 = 0 or else Ar.Is_Square (N) then
         return False;
      end if;
      Extra_Strong (N, 1, P, Divisor);
      if Divisor then
         return False;
      end if;
      Split (N + 1, S, K);
      Lucas_Residues (N, P, 1, K, U, V);
      if U = 0 and then (V = 2 or else V = N - 2) then
         return True;
      end if;
      for Unused in 0 .. S - 2 loop
         if V = 0 then
            return True;
         end if;
         V := (V * V - 2) mod N;
      end loop;
      return False;
   end Is_Extra_Strong_Lucas_Pseudoprime;
   --  PP.pm: is_almost_extra_strong_lucas_pseudoprime.
   function Is_Almost_Extra_Strong_Lucas_Pseudoprime
     (N : BI.Big_Integer; Increment : BI.Big_Integer := 1) return Boolean
   is
      P, V, W, K : Big;
      S : Natural;
      Divisor : Boolean;
   begin
      if N < 13 then
         return N = 2 or else N = 3 or else N = 5 or else N = 7
           or else N = 11;
      elsif N mod 2 = 0 or else Ar.Is_Square (N) then
         return False;
      elsif ((Increment >= 16 and then N <= 331)
             or else (Increment > 148 and then N <= 631))
        and then Math_Prime_Util.Primality.Is_Prob_Prime (To_U64 (N)) = 2
      then
         return True;
      end if;
      Extra_Strong (N, Increment, P, Divisor);
      if Divisor then
         return False;
      end if;
      Split (N + 1, S, K);
      V := P;
      W := P * P - 2;
      declare
         Flags : constant Bit_Array := Bits_Of (K);
      begin
         for I in reverse 1 .. Flags'Last - 1 loop
            if Flags (I) then
               V := (V * W - P) mod N;
               W := (W * W - 2) mod N;
            else
               W := (W * V - P) mod N;
               V := (V * V - 2) mod N;
            end if;
         end loop;
      end;
      if V = 2 or else N - V = 2 then
         return True;
      end if;
      for Unused in 0 .. S - 2 loop
         if V = 0 then
            return True;
         end if;
         V := (V * V - 2) mod N;
      end loop;
      return False;
   end Is_Almost_Extra_Strong_Lucas_Pseudoprime;
   --  Base list with the MPU default: an empty list means base two.
   function Effective (Bases : Int_Vector) return Int_Vector is
      Result : Int_Vector := Bases;
   begin
      if Result.Is_Empty then
         Result.Append (2);
      end if;
      return Result;
   end Effective;
   --  PP.pm: is_pseudoprime.
   function Is_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
   is
   begin
      if N < 3 then
         return N >= 2;
      end if;
      for Base of Effective (Bases) loop
         declare
            A : constant Big := (if Base >= N then Base mod N else Base);
         begin
            if A /= 1 and then Powmod (A, N - 1, N) /= 1 then
               return False;
            end if;
         end;
      end loop;
      return True;
   end Is_Pseudoprime;
   --  PP.pm: is_strong_pseudoprime and _miller_rabin_2.
   function Is_Strong_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
   is
      Nm1 : constant Big := N - 1;
      S : Natural;
      D : Big;
   begin
      if N < 3 then
         return N >= 2;
      elsif N mod 2 = 0 then
         return False;
      end if;
      Split (Nm1, S, D);
      for Base of Effective (Bases) loop
         declare
            A : constant Big := (if Base >= N then Base mod N else Base);
            X : Big;
         begin
            if A > 1 and then A /= Nm1 then
               X := Powmod (A, D, N);
               if X /= 1 and then X /= Nm1 then
                  for Unused in 1 .. S - 1 loop
                     X := X * X mod N;
                     if X = 1 then
                        return False;
                     end if;
                     exit when X = Nm1;
                  end loop;
                  if X /= Nm1 then
                     return False;
                  end if;
               end if;
            end if;
         end;
      end loop;
      return True;
   end Is_Strong_Pseudoprime;
   --  PP.pm: is_euler_pseudoprime.
   function Is_Euler_Pseudoprime
     (N : BI.Big_Integer; Bases : Int_Vector := Default_Bases) return Boolean
   is
   begin
      if N < 3 then
         return N >= 2;
      elsif N mod 2 = 0 then
         return False;
      end if;
      for Base of Effective (Bases) loop
         declare
            A : constant Big := (if Base >= N then Base mod N else Base);
            J : constant Integer := Ar.Kronecker (A, N);
            Want : constant Big := (if J > 0 then 1 else N - 1);
         begin
            if J = 0 or else Powmod (A, (N - 1) / 2, N) /= Want then
               return False;
            end if;
         end;
      end loop;
      return True;
   end Is_Euler_Pseudoprime;
   --  PP.pm: is_euler_plumb_pseudoprime.
   function Is_Euler_Plumb_Pseudoprime (N : BI.Big_Integer) return Boolean is
   begin
      if N < 4 then
         return N >= 2;
      elsif N mod 2 = 0 then
         return False;
      end if;
      declare
         Mod8 : constant Big := N mod 8;
         Shift : constant Big := (if Mod8 = 1 then 4 else 2);
         Ap : constant Big := Powmod (2, (N - 1) / Shift, N);
      begin
         if Ap = 1 then
            return Mod8 = 1 or else Mod8 = 7;
         elsif Ap = N - 1 then
            return Mod8 = 1 or else Mod8 = 3 or else Mod8 = 5;
         end if;
         return False;
      end;
   end Is_Euler_Plumb_Pseudoprime;
   --  PP.pm: _is_bpsw_prime after the small cases: strong test to base two,
   --  then the Lucas test that the reference pairs with the size of N.
   function Core (N : Big) return Prime_Result is
   begin
      if not Is_Strong_Pseudoprime (N) then
         return 0;
      elsif N <= U64_Max then
         return
           (if Is_Almost_Extra_Strong_Lucas_Pseudoprime (N) then 2 else 0);
      end if;
      return (if Is_Extra_Strong_Lucas_Pseudoprime (N) then 1 else 0);
   end Core;
   --  PP.pm: is_bpsw_prime.
   function Is_BPSW_Prime (N : BI.Big_Integer) return Prime_Result is
   begin
      if N < 7 then
         return (if N = 2 or else N = 3 or else N = 5 then 2 else 0);
      elsif N mod 2 = 0 then
         return 0;
      end if;
      return Core (N);
   end Is_BPSW_Prime;
   --  PP.pm: is_prime; the primes below 100 first, then BPSW.
   function Is_Prime (N : BI.Big_Integer) return Prime_Result is
   begin
      if N < 2 then
         return 0;
      end if;
      for I in 1 .. Trial_Count loop
         declare
            P : constant Big := BI.To_Big_Integer (Sieve_Primes (I));
         begin
            if N mod P = 0 then
               return (if N = P then 2 else 0);
            end if;
         end;
      end loop;
      return (if N < 10_201 then 2 else Core (N));
   end Is_Prime;
   --  PP.pm: is_prob_prime is is_prime.
   function Is_Prob_Prime (N : BI.Big_Integer) return Prime_Result is
     (Is_Prime (N));
   --  PP.pm: is_mersenne_prime.
   function Is_Mersenne_Prime (P : BI.Big_Integer) return Boolean is
   begin
      if P < 2 then
         return False;
      elsif Fits_U64 (P) then
         declare
            Known : constant Math_Prime_Util.Primality.Mersenne_Result :=
              Math_Prime_Util.Primality.Is_Mersenne_Prime (To_U64 (P));
         begin
            if Known.Defined then
               return Known.Value;
            end if;
         end;
      end if;
      if Is_Prime (P) = 0 then
         return False;
      elsif P mod 4 = 3 and then P < 9_223_372_036_854_775_807
        and then Is_Prime (2 * P + 1) /= 0
      then
         return False;
      end if;
      declare
         Mp : constant Big := 2 ** BI.To_Integer (P) - 1;
      begin
         return Lucas_Sequence (Mp, 4, 1, Mp + 1).U = 0;
      end;
   end Is_Mersenne_Prime;
   --  Flags the offsets 1 .. Window whose candidate (Base + offset when Up,
   --  else Base - offset) has a factor among the primes below 1000.
   procedure Screen (Base : Big; Up : Boolean; Composite : out Flag_Table) is
   begin
      Composite := [others => False];
      for P of Sieve_Primes loop
         declare
            R : constant Natural :=
              BI.To_Integer (Base mod BI.To_Big_Integer (P));
            D : Integer := (if Up then P - R elsif R = 0 then P else R);
         begin
            while D <= Window loop
               Composite (D) := True;
               D := D + P;
            end loop;
         end;
      end loop;
   end Screen;
   --  PP.pm: next_prime, with the window screen in place of the mod 30 step.
   function Next_Prime (N : BI.Big_Integer) return BI.Big_Integer is
      Base : Big := N;
      Flags : Flag_Table;
      C : Big;
   begin
      if N < 2 then
         return 2;
      elsif N < Direct_Limit then
         C := N + 1;
         while Is_Prime (C) = 0 loop
            C := C + 1;
         end loop;
         return C;
      end if;
      loop
         Screen (Base, True, Flags);
         for D in Flags'Range loop
            if not Flags (D) then
               C := Base + BI.To_Big_Integer (D);
               if Core (C) /= 0 then
                  return C;
               end if;
            end if;
         end loop;
         Base := Base + Window_Big;
      end loop;
   end Next_Prime;
   --  PP.pm: prev_prime, searching downward the same way.
   function Prev_Prime (N : BI.Big_Integer) return Optional_Big is
      Base : Big := N;
      Flags : Flag_Table;
      C : Big;
   begin
      if N <= 2 then
         return Undefined;
      elsif N < Direct_Limit then
         C := N - 1;
         while Is_Prime (C) = 0 loop
            C := C - 1;
         end loop;
         return (Defined => True, Value => C);
      end if;
      loop
         Screen (Base, False, Flags);
         for D in Flags'Range loop
            if not Flags (D) then
               C := Base - BI.To_Big_Integer (D);
               if Core (C) /= 0 then
                  return (Defined => True, Value => C);
               end if;
            end if;
         end loop;
         Base := Base - Window_Big;
      end loop;
   end Prev_Prime;
end Math_Prime_Util.Big.Primality;
