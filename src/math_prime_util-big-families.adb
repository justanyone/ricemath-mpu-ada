with Ada.Characters.Latin_1;
with Ada.Strings.Unbounded;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Sieve;
with Math_Prime_Util.Vec;
package body Math_Prime_Util.Big.Families is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Pr renames Math_Prime_Util.Big.Primality;
   subtype Big is BI.Big_Integer;
   use type Pr.Prime_Result;
   use type U64;

   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting;

   --  Values per sieved segment.
   Segment_Size : constant := 32_768;
   --  Cluster and prime sieves cross out multiples of the primes below
   --  1000, as the reference C code does (primes 2 to 997).
   Small_Limit : constant := 997;

   type Mark_Array is array (Natural range <>) of Boolean;
   type Prime_List is array (Positive range <>) of Positive;

   function Is_Prime (X : Big) return Boolean is (Pr.Is_Prime (X) /= 0);

   function To_Nat (X : Big) return Natural is
     (Natural (BI.To_Integer (X)))
   with Pre => X >= 0 and then X <= BI.To_Big_Integer (Natural'Last);

   function Pow (Base : Big; Exponent : Natural) return Big is
     (Base ** Exponent);

   function Max (A, B : Big) return Big is (if A >= B then A else B);

   function Min (A, B : Big) return Big is (if A <= B then A else B);

   --  Primes up to Limit by the sieve of Eratosthenes.
   function Small_Primes (Limit : Positive) return Prime_List;

   function Small_Primes (Limit : Positive) return Prime_List is
      Composite : array (2 .. Limit) of Boolean := (others => False);
      Count : Natural := 0;
   begin
      for I in 2 .. Limit loop
         if not Composite (I) then
            Count := Count + 1;
            if I <= Limit / I then
               for J in I .. Limit / I loop
                  Composite (I * J) := True;
               end loop;
            end if;
         end if;
      end loop;
      declare
         Result : Prime_List (1 .. Count);
         Next : Natural := 0;
      begin
         for I in 2 .. Limit loop
            if not Composite (I) then
               Next := Next + 1;
               Result (Next) := I;
            end if;
         end loop;
         return Result;
      end;
   end Small_Primes;

   --  Cross out each index I with Seg_Lo + I + C divisible by P, except
   --  where that number is P itself.
   procedure Mark_Multiples
     (Marks : in out Mark_Array; Seg_Lo, C : Big; P : Positive);

   procedure Mark_Multiples
     (Marks : in out Mark_Array; Seg_Lo, C : Big; P : Positive)
   is
      Base : constant Big := Seg_Lo + C;
      Prime : constant Big := BI.To_Big_Integer (P);
      R : constant Natural := To_Nat (Base mod Prime);
      Skip : constant Integer :=
        (if Base <= Prime then To_Nat (Prime - Base) else -1);
      I : Integer := (P - R) mod P;
   begin
      while I <= Marks'Last loop
         if I /= Skip then
            Marks (I) := True;
         end if;
         I := I + P;
      end loop;
   end Mark_Multiples;

   --  Primes per chunk of the native sieve that Sieve_Range crosses out.
   Prime_Chunk : constant := 2 ** 20;
   --  Cross out each index I with Seg_Lo + I divisible by the prime P,
   --  except where that number is P itself. P is any 64-bit prime.
   procedure Mark_Prime (Marks : in out Mark_Array; Seg_Lo : Big; P : U64);
   procedure Mark_Prime (Marks : in out Mark_Array; Seg_Lo : Big; P : U64) is
      Prime : constant Big := To_Big (P);
      R : constant U64 := To_U64 (Seg_Lo mod Prime);
      Last : constant U64 := U64 (Marks'Last);
      Skip : constant Integer :=
        (if Seg_Lo <= Prime and then Prime - Seg_Lo <= To_Big (Last)
         then Integer (To_U64 (Prime - Seg_Lo)) else -1);
      I : U64 := (if R = 0 then 0 else P - R);
   begin
      while I <= Last loop
         if Integer (I) /= Skip then
            Marks (Integer (I)) := True;
         end if;
         exit when P > Last - I;
         I := I + P;
      end loop;
   end Mark_Prime;
   --  Cross out the multiples of every prime up to Bound (at least two),
   --  taking the primes from the native sieve one chunk at a time.
   procedure Mark_Primes_Up_To
     (Marks : in out Mark_Array; Seg_Lo : Big; Bound : U64);
   procedure Mark_Primes_Up_To
     (Marks : in out Mark_Array; Seg_Lo : Big; Bound : U64)
   is
      Low : U64 := 2;
      High : U64;
   begin
      loop
         High := (if Bound - Low >= Prime_Chunk - 1
                  then Low + (Prime_Chunk - 1) else Bound);
         declare
            Found : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
              Math_Prime_Util.Sieve.Primes (Low, High);
         begin
            for I in Found.First_Index .. Found.Last_Index loop
               Mark_Prime (Marks, Seg_Lo, Found.Element (I));
            end loop;
         end;
         exit when High = Bound;
         Low := High + 1;
      end loop;
   end Mark_Primes_Up_To;
   --  Length of the segment that starts at Seg_Lo and stops at Last.
   function Segment_Length (Seg_Lo, Last : Big) return Positive
     with Pre => Seg_Lo <= Last;

   function Segment_Length (Seg_Lo, Last : Big) return Positive is
      Left : constant Big := Last - Seg_Lo + 1;
   begin
      return (if Left > BI.To_Big_Integer (Segment_Size) then Segment_Size
              else To_Nat (Left));
   end Segment_Length;

   --  Numbers N in Low .. High with N and N + C prime for each C of the
   --  cluster, found by sieving with the small primes and testing the
   --  survivors with Big.Primality.
   function Cluster_Primes
     (Low, High : Big; Cluster : Int_Vector) return Int_Vector;

   function Cluster_Primes
     (Low, High : Big; Cluster : Int_Vector) return Int_Vector
   is
      Small : constant Prime_List := Small_Primes (Small_Limit);
      Offsets : Int_Vector;
      Result : Int_Vector;
      Seg_Lo : Big := Low;
   begin
      Offsets.Append (0);
      for C of Cluster loop
         if C > 0 then
            Offsets.Append (C);
         end if;
      end loop;
      while Seg_Lo <= High loop
         declare
            Len : constant Positive := Segment_Length (Seg_Lo, High);
            Marks : Mark_Array (0 .. Len - 1) := (others => False);
         begin
            for P of Small loop
               for C of Offsets loop
                  Mark_Multiples (Marks, Seg_Lo, C, P);
               end loop;
            end loop;
            for I in Marks'Range loop
               if not Marks (I) then
                  declare
                     N : constant Big := Seg_Lo + BI.To_Big_Integer (I);
                     Good : Boolean := True;
                  begin
                     for C of Offsets loop
                        if not Is_Prime (N + C) then
                           Good := False;
                           exit;
                        end if;
                     end loop;
                     if Good then
                        Result.Append (N);
                     end if;
                  end;
               end if;
            end loop;
            Seg_Lo := Seg_Lo + BI.To_Big_Integer (Len);
         end;
      end loop;
      return Result;
   end Cluster_Primes;

   function Primes (Low, High : BI.Big_Integer) return Int_Vector is
      Empty : Int_Vector;
   begin
      return Cluster_Primes (Max (Low, 2), High, Empty);
   end Primes;

   function Primes (High : BI.Big_Integer) return Int_Vector is
     (Primes (2, High));

   function Twin_Primes (Low, High : BI.Big_Integer) return Int_Vector is
      Pair : Int_Vector;
   begin
      Pair.Append (2);
      return Cluster_Primes (Max (Low, 2), High, Pair);
   end Twin_Primes;

   function Twin_Primes (High : BI.Big_Integer) return Int_Vector is
     (Twin_Primes (2, High));

   function Sieve_Prime_Cluster
     (Low, High : BI.Big_Integer; Cluster : Int_Vector) return Int_Vector is
     (Cluster_Primes (Max (Low, 2), High, Cluster));

   function Prime_Powers (Low, High : BI.Big_Integer) return Int_Vector is
      Lo : constant Big := Max (Low, 2);
      Result : Int_Vector;
   begin
      if Lo > High then
         return Result;
      end if;
      if High > 10 ** 18 or else High - Lo < 10 then
         declare
            V : Big := Lo;
         begin
            while V <= High loop
               if Pd.Is_Prime_Power (V) > 0 then
                  Result.Append (V);
               end if;
               V := V + 1;
            end loop;
         end;
         return Result;
      end if;
      --  Powers of two and three, then the powers of the larger primes,
      --  then the primes themselves, sorted at the end.
      for K in 2 .. Ar.Logint (High, 2) loop
         if Pow (2, K) >= Lo then
            Result.Append (Pow (2, K));
         end if;
      end loop;
      for K in 2 .. Ar.Logint (High, 3) loop
         if Pow (3, K) >= Lo then
            Result.Append (Pow (3, K));
         end if;
      end loop;
      for K in 2 .. Ar.Logint (High, 5) loop
         declare
            Root : constant Big := Ar.Rootint (High, BI.To_Big_Integer (K));
         begin
            if Root >= 5 then
               for P of Primes (5, Root) loop
                  if Pow (P, K) >= Lo then
                     Result.Append (Pow (P, K));
                  end if;
               end loop;
            end if;
         end;
      end loop;
      for P of Primes (Lo, High) loop
         Result.Append (P);
      end loop;
      Sorting.Sort (Result);
      return Result;
   end Prime_Powers;

   function Prime_Powers (High : BI.Big_Integer) return Int_Vector is
     (Prime_Powers (2, High));

   function Semi_Primes (Low, High : BI.Big_Integer) return Int_Vector is
      Result : Int_Vector;
      V : Big := Max (Low, 4);
   begin
      while V <= High loop
         if Pd.Is_Semiprime (V) then
            Result.Append (V);
         end if;
         V := V + 1;
      end loop;
      return Result;
   end Semi_Primes;

   function Semi_Primes (High : BI.Big_Integer) return Int_Vector is
     (Semi_Primes (4, High));

   function Almost_Primes (K, Low, High : BI.Big_Integer) return Int_Vector is
      Lo : Big := Max (Low, 1);
      Result : Int_Vector;
   begin
      if Lo > High then
         return Result;
      elsif K = 0 then
         if Lo <= 1 then
            Result.Append (1);
         end if;
         return Result;
      elsif K = 1 then
         return Primes (Lo, High);
      end if;
      --  A number with K prime factors is at least two to the K.
      if K > BI.To_Big_Integer (Ar.Logint (High, 2)) then
         return Result;
      end if;
      Lo := Max (Lo, Pow (2, To_Nat (K)));
      while Lo <= High loop
         if Pd.Is_Almost_Prime (K, Lo) then
            Result.Append (Lo);
         end if;
         Lo := Lo + 1;
      end loop;
      return Result;
   end Almost_Primes;

   function Almost_Primes (K, High : BI.Big_Integer) return Int_Vector is
     (Almost_Primes (K, 1, High));

   function Omega_Primes (K, Low, High : BI.Big_Integer) return Int_Vector is
      Lo : Big := Max (Low, 1);
      Result : Int_Vector;
      Primorial : Big := 1;
      Q : Big := 1;
      Used : Natural;
   begin
      if Lo > High then
         return Result;
      elsif K = 0 then
         if Lo <= 1 then
            Result.Append (1);
         end if;
         return Result;
      elsif K = 1 then
         return Prime_Powers (Lo, High);
      end if;
      --  The smallest number with K distinct prime factors is a primorial.
      Used := 0;
      while BI.To_Big_Integer (Used) < K loop
         Q := Pr.Next_Prime (Q);
         Primorial := Primorial * Q;
         if Primorial > High then
            return Result;
         end if;
         Used := Used + 1;
      end loop;
      Lo := Max (Lo, Primorial);
      if Lo > High then
         return Result;
      end if;
      --  PP.pm walks a wide interval with a recursion over prime powers;
      --  every number of the interval is tested here, whatever its width.
      declare
         V : Big := Lo;
      begin
         while V <= High loop
            if BI.To_Big_Integer (Fa.Prime_Omega (V)) = K then
               Result.Append (V);
            end if;
            V := V + 1;
         end loop;
      end;
      return Result;
   end Omega_Primes;

   function Omega_Primes (K, High : BI.Big_Integer) return Int_Vector is
     (Omega_Primes (K, 1, High));

   function Sieve_Range (N, Width, Depth : BI.Big_Integer) return Int_Vector is
      Result : Int_Vector;
      Start : Big := N;
      Left : Big := Width;
   begin
      if Width = 0 then
         return Result;
      end if;
      if N < 5 then
         if N <= 2 and then N + Width - 1 >= 2 then
            Result.Append (2 - N);
         end if;
         if N <= 3 and then N + Width - 1 >= 3 then
            Result.Append (3 - N);
         end if;
         if N <= 4 and then N + Width - 1 >= 4 and then Depth < 2 then
            Result.Append (4 - N);
         end if;
         Left := Width - (5 - N);
         Start := 5;
      end if;
      if Left <= 0 then
         return Result;
      end if;
      declare
         Last : constant Big := Start + Left - 1;
         Bound : constant U64 :=
           To_U64 (Max (5, Min (Depth, Ar.Sqrtint (Last))));
         Seg_Lo : Big := Start;
      begin
         while Seg_Lo <= Last loop
            declare
               Len : constant Positive := Segment_Length (Seg_Lo, Last);
               Marks : Mark_Array (0 .. Len - 1) := (others => False);
            begin
               if Depth >= 5 then
                  Mark_Primes_Up_To (Marks, Seg_Lo, Bound);
               elsif Depth >= 2 then
                  Mark_Multiples (Marks, Seg_Lo, 0, 2);
                  if Depth >= 3 then
                     Mark_Multiples (Marks, Seg_Lo, 0, 3);
                  end if;
               end if;
               for I in Marks'Range loop
                  if not Marks (I) then
                     Result.Append (Seg_Lo + BI.To_Big_Integer (I) - N);
                  end if;
               end loop;
               Seg_Lo := Seg_Lo + BI.To_Big_Integer (Len);
            end;
         end loop;
      end;
      return Result;
   end Sieve_Range;

   --  PP.pm: _next_perfect_power. N is not negative; with Odd_Only only the
   --  odd powers count.
   function Next_Power (N : Big; Odd_Only : Boolean) return Big;

   function Next_Power (N : Big; Odd_Only : Boolean) return Big is
      K_Init : constant Positive := (if Odd_Only then 3 else 2);
      K_Inc : constant Positive := (if Odd_Only then 2 else 1);
      Best : Big;
      K : Natural;
   begin
      if N = 0 then
         return 1;
      elsif N = 1 then
         return (if Odd_Only then 8 else 4);
      end if;
      Best := Pow (Ar.Rootint (N, BI.To_Big_Integer (K_Init)) + 1, K_Init);
      K := K_Init + K_Inc;
      while K <= 1 + Ar.Logint (N, 2) loop
         declare
            C : constant Big :=
              Pow (Ar.Rootint (N, BI.To_Big_Integer (K)) + 1, K);
         begin
            if C < Best and then C > N then
               Best := C;
            end if;
         end;
         K := K + K_Inc;
      end loop;
      return Best;
   end Next_Power;

   --  PP.pm: _prev_perfect_power for N not negative.
   function Prev_Power (N : Big; Odd_Only : Boolean) return Big;

   function Prev_Power (N : Big; Odd_Only : Boolean) return Big is
      K_Init : constant Positive := (if Odd_Only then 3 else 2);
      K_Inc : constant Positive := (if Odd_Only then 2 else 1);
      Best : Big := 8;
      K : Natural := K_Init;
   begin
      if N <= 4 then
         return (if N > 1 then 1 elsif N = 1 then 0 else -1);
      elsif N <= 8 then
         return (if Odd_Only then 1 else 4);
      end if;
      while K <= Ar.Logint (N, 2) loop
         declare
            R : constant Big := Ar.Rootint (N, BI.To_Big_Integer (K));
         begin
            if R > 1 then
               declare
                  C : Big := Pow (R, K);
               begin
                  if C >= N then
                     C := Pow (R - 1, K);
                  end if;
                  if C > Best and then C < N then
                     Best := C;
                  end if;
               end;
            end if;
         end;
         K := K + K_Inc;
      end loop;
      return Best;
   end Prev_Power;

   function Next_Perfect_Power (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if N < 1 and then N >= -4 then
         --  Zero gives one, minus one gives zero, the others minus one.
         return (if N >= 0 then BI.To_Big_Integer (1)
                 elsif N = -1 then BI.To_Big_Integer (0)
                 else BI.To_Big_Integer (-1));
      elsif N < 0 then
         return -Prev_Power (-N, True);
      end if;
      return Next_Power (N, False);
   end Next_Perfect_Power;

   function Prev_Perfect_Power (N : BI.Big_Integer) return BI.Big_Integer is
   begin
      if N >= 0 and then N <= 4 then
         return Prev_Power (N, False);
      elsif N < 0 then
         return -Next_Power (-N, True);
      end if;
      return Prev_Power (N, False);
   end Prev_Perfect_Power;

   function Next_Prime_Power (N : BI.Big_Integer) return BI.Big_Integer is
      A : constant Big := abs N;
      V : Big := A + 1;
   begin
      if A <= 8 then
         declare
            Table : constant array (0 .. 8) of Natural :=
              [2, 2, 3, 4, 5, 7, 7, 8, 9];
         begin
            return BI.To_Big_Integer (Table (To_Nat (A)));
         end;
      end if;
      while Pd.Is_Prime_Power (V) = 0 loop
         V := V + 1;
      end loop;
      return V;
   end Next_Prime_Power;

   function Prev_Prime_Power (N : BI.Big_Integer) return Optional_Big is
      A : constant Big := abs N;
      V : Big := A - 1;
   begin
      if A <= 8 then
         declare
            Table : constant array (3 .. 8) of Natural :=
              [2, 3, 4, 5, 5, 7];
         begin
            if A <= 2 then
               return Undefined;
            end if;
            return (Defined => True,
                    Value => BI.To_Big_Integer (Table (To_Nat (A))));
         end;
      end if;
      while Pd.Is_Prime_Power (V) = 0 loop
         V := V - 1;
      end loop;
      return (Defined => True, Value => V);
   end Prev_Prime_Power;

   function Next_Chen_Prime (N : BI.Big_Integer) return BI.Big_Integer is
      P : Big := Pr.Next_Prime (N);
   begin
      loop
         exit when Is_Prime (P + 2) or else Pd.Is_Semiprime (P + 2);
         P := Pr.Next_Prime (P + 2);
      end loop;
      return P;
   end Next_Chen_Prime;

   function Minimal_Goldbach_Pair (N : BI.Big_Integer) return Optional_Big is
      P : Big := 3;
   begin
      if N < 4 then
         return Undefined;
      elsif N = 4 or else N mod 2 = 1 then
         return (if Is_Prime (N - 2) then (Defined => True, Value => 2)
                 else Undefined);
      end if;
      while P <= N / 2 loop
         if Is_Prime (N - P) then
            return (Defined => True, Value => P);
         end if;
         P := Pr.Next_Prime (P);
      end loop;
      return Undefined;
   end Minimal_Goldbach_Pair;

   procedure Print_Primes
     (Low, High : BI.Big_Integer;
      File : Ada.Text_IO.File_Type := Ada.Text_IO.Standard_Output) is
   begin
      for P of Primes (Low, High) loop
         Ada.Text_IO.Put_Line (File, Image (P));
      end loop;
   end Print_Primes;

   procedure Print_Primes
     (High : BI.Big_Integer;
      File : Ada.Text_IO.File_Type := Ada.Text_IO.Standard_Output) is
   begin
      Print_Primes (2, High, File);
   end Print_Primes;

   function Print_Primes_Text (Low, High : BI.Big_Integer) return String is
      use Ada.Strings.Unbounded;
      Text : Unbounded_String;
   begin
      for P of Primes (Low, High) loop
         Append (Text, Image (P));
         Append (Text, Ada.Characters.Latin_1.LF);
      end loop;
      return To_String (Text);
   end Print_Primes_Text;
end Math_Prime_Util.Big.Families;
