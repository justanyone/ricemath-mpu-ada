with Interfaces;

package body Math_Prime_Util.Sieve is
   use type Interfaces.Unsigned_8;
   subtype Byte is Interfaces.Unsigned_8;
   package Byte_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Byte);
   --  sieve.h: wheel30 and masktab30, one bit per coprime residue.
   Wheel : constant array (Natural range 0 .. 7) of U64 :=
     [1, 7, 11, 13, 17, 19, 23, 29];
   Masks : constant array (U64 range 0 .. 29) of Byte :=
     [0, 1, 0, 0, 0, 0, 0, 2, 0, 0, 0, 4, 0, 8, 0,
      0, 0, 16, 0, 32, 0, 0, 0, 64, 0, 0, 0, 0, 0, 128];
   Small_Primes : constant array (Positive range 1 .. 3) of U64 :=
     [2, 3, 5];
   Segment_Bytes : constant U64 := 32 * 1024 - 16;

   function Clear (Bits : Byte_Vectors.Vector; N : U64) return Boolean is
     (Masks (N mod 30) /= 0 and then
      (Bits (Natural (N / 30)) and Masks (N mod 30)) = 0);

   --  sieve.c: create_wheel / mark_primes. Start at max(p*p, first
   --  multiple in the segment). The quotient bound avoids wraparound.
   procedure Mark
     (Bits : in out Byte_Vectors.Vector; Base, Last, P : U64);

   procedure Mark
     (Bits : in out Byte_Vectors.Vector; Base, Last, P : U64)
   is
      First : U64 := Base / P;
      M : U64;
      I : Natural;
   begin
      if Base mod P /= 0 then
         First := First + 1;
      end if;
      First := U64'Max (First, P);
      if First > Last / P then
         return;
      end if;
      M := First * P;
      loop
         I := Natural ((M - Base) / 30);
         Bits.Replace_Element (I, Bits (I) or Masks (M mod 30));
         exit when Last - M < P;
         M := M + P;
      end loop;
   end Mark;

   --  The same marking for one fixed window of bytes, without the checks
   --  of the container: Bits (0) holds the residues of Base .. Base + 29.
   --  For each residue R of the wheel, the multiples P * K with K = R
   --  (mod 30) are 30 * P apart, so their bytes are P apart and carry the
   --  same bit. The quotient bound avoids wraparound.
   type Byte_Array is array (Natural range <>) of Byte;
   procedure Mark_Window
     (Bits : in out Byte_Array; Base, Last, P : U64);

   procedure Mark_Window
     (Bits : in out Byte_Array; Base, Last, P : U64)
   is
      Start : U64 := Base / P;
      First, M : U64;
      Mask : Byte;
      I : Natural;
   begin
      if Base mod P /= 0 then
         Start := Start + 1;
      end if;
      Start := U64'Max (Start, P);
      for R of Wheel loop
         First := Start + (R + 30 - Start mod 30) mod 30;
         if First <= Last / P then
            M := First * P;
            Mask := Masks (M mod 30);
            I := Natural ((M - Base) / 30);
            loop
               Bits (I) := Bits (I) or Mask;
               exit when Last - M < 30 * P;
               M := M + 30 * P;
               I := I + Natural (P);
            end loop;
         end if;
      end loop;
   end Mark_Window;

   --  sieve.c: sieve_erat30. The primary mod-30 Eratosthenes sieve.
   function Build (N : U64) return Byte_Vectors.Vector;

   function Build (N : U64) return Byte_Vectors.Vector is
      Bits : Byte_Vectors.Vector;
      P : U64;
      Limit : constant U64 := Int.Sqrtint (N);
   begin
      Bits.Set_Length (Ada.Containers.Count_Type (N / 30 + 1));
      for I in Bits.First_Index .. Bits.Last_Index loop
         Bits.Replace_Element (I, 0);
      end loop;
      Bits.Replace_Element (0, 1);
      for D in U64 range 0 .. Limit / 30 loop
         for R of Wheel loop
            P := D * 30 + R;
            if P >= 7 and then P <= Limit and then Clear (Bits, P) then
               Mark (Bits, 0, N, P);
            end if;
         end loop;
      end loop;
      return Bits;
   end Build;

   protected Cache is
      procedure Ensure (N : U64);
      procedure Snapshot (N : U64; Bits : out Byte_Vectors.Vector);
      procedure Release;
      function Retained_Bound return U64;
   private
      Bound : U64 := 0;
      Data : Byte_Vectors.Vector;
   end Cache;

   protected body Cache is
      procedure Ensure (N : U64) is
      begin
         if Data.Is_Empty or else N > Bound then
            --  Build before replacing so failed allocation keeps old data.
            Data := Build (N);
            Bound := N;
         end if;
      end Ensure;

      procedure Snapshot (N : U64; Bits : out Byte_Vectors.Vector) is
      begin
         Ensure (N);
         Bits := Data;
      end Snapshot;

      procedure Release is
         Empty : Byte_Vectors.Vector;
      begin
         Data.Move (Empty);
         Bound := 0;
      end Release;
      function Retained_Bound return U64 is (Bound);
   end Cache;

   procedure Prime_Precalc (N : U64) is
   begin
      Cache.Ensure (N);
   end Prime_Precalc;

   procedure Prime_Memfree is
   begin
      Cache.Release;
   end Prime_Memfree;
   function Prime_Precalc_To return U64 is (Cache.Retained_Bound);

   --  primality.c: is_strong_pseudoprime, non-Montgomery branch.
   --  Deterministic native bases provide a local dependency until BPSW lands.
   function Native_Prime (N : U64) return Boolean;
   function Native_Prime (N : U64) return Boolean is
      Bases : constant array (Positive range 1 .. 7) of U64 :=
        [2, 325, 9_375, 28_178, 450_775, 9_780_504, 1_795_265_022];
      D, X, A : U64;
      S : Natural := 0;
      Passed : Boolean;
   begin
      if N < 2 then
         return False;
      end if;
      for P of Small_Primes loop
         if N mod P = 0 then
            return N = P;
         end if;
      end loop;
      D := N - 1;
      while D mod 2 = 0 loop
         D := D / 2;
         S := S + 1;
      end loop;
      for B of Bases loop
         A := B mod N;
         if A > 1 and then A < N - 1 then
            X := Int.Powmod (A, D, N).Value;
            Passed := X = 1 or else X = N - 1;
            for R in 1 .. S - 1 loop
               exit when Passed;
               X := Int.Mulmod (X, X, N).Value;
               Passed := X = N - 1;
            end loop;
            if not Passed then
               return False;
            end if;
         end if;
      end loop;
      return True;
   end Native_Prime;

   function Next_Prime (N : U64) return Int.Optional_U64 is
      P : U64 := N;
   begin
      if N < 2 then
         return (Defined => True, Value => 2);
      elsif N = 2 then
         return (Defined => True, Value => 3);
      elsif N < 5 then
         return (Defined => True, Value => 5);
      elsif N >= 18_446_744_073_709_551_557 then
         return (Defined => False);
      end if;
      loop
         P := P + 1;
         exit when Masks (P mod 30) /= 0 and then Native_Prime (P);
      end loop;
      return (Defined => True, Value => P);
   end Next_Prime;

   function Prev_Prime (N : U64) return Int.Optional_U64 is
      P : U64 := N;
   begin
      if N <= 2 then
         return (Defined => False);
      elsif N = 3 then
         return (Defined => True, Value => 2);
      elsif N <= 5 then
         return (Defined => True, Value => 3);
      elsif N <= 7 then
         return (Defined => True, Value => 5);
      end if;
      loop
         P := P - 1;
         exit when Masks (P mod 30) /= 0 and then Native_Prime (P);
      end loop;
      return (Defined => True, Value => P);
   end Prev_Prime;

   function Primes (Low, High : U64) return Prime_Vectors.Vector is
      Result : Prime_Vectors.Vector;
      Primary : Byte_Vectors.Vector;
      Segment : Byte_Array (0 .. Natural (Segment_Bytes));
      Width : Natural;
      Base, Last, P, Candidate : U64;
      Bits_Byte : Byte;
      First_Wanted : constant U64 := U64'Max (Low, 7);
      Limit : constant U64 := Int.Sqrtint (High);
   begin
      if Low > High or else High < 2 then
         return Result;
      end if;
      for Small of Small_Primes loop
         if Small >= Low and then Small <= High then
            Result.Append (Small);
         end if;
      end loop;
      if High < 7 then
         return Result;
      end if;
      if Limit > 1_000_000 and then High - Low < 100_000 then
         Candidate := U64'Max (Low, 7);
         loop
            if Masks (Candidate mod 30) /= 0
              and then Native_Prime (Candidate)
            then
               Result.Append (Candidate);
            end if;
            exit when Candidate = High;
            Candidate := Candidate + 1;
         end loop;
         return Result;
      end if;
      Cache.Snapshot (Limit, Primary);
      Base := (Low / 30) * 30;
      loop
         Last := Base + U64'Min (High - Base, Segment_Bytes * 30 - 1);
         Width := Natural ((Last - Base) / 30);
         Segment (0 .. Width) := [others => 0];
         for D in U64 range 0 .. Limit / 30 loop
            for R of Wheel loop
               P := D * 30 + R;
               if P >= 7 and then P <= Limit and then Clear (Primary, P) then
                  Mark_Window (Segment (0 .. Width), Base, Last, P);
               end if;
            end loop;
         end loop;
         for I in 0 .. Width loop
            Bits_Byte := Segment (I);
            if Bits_Byte /= 255 then
               for J in Wheel'Range loop
                  if (Bits_Byte and Masks (Wheel (J))) = 0 then
                     Candidate := Base + U64 (I) * 30 + Wheel (J);
                     if Candidate <= Last and then Candidate >= First_Wanted
                     then
                        Result.Append (Candidate);
                     end if;
                  end if;
               end loop;
            end if;
         end loop;
         exit when Last = High;
         Base := Last + 1;
      end loop;
      return Result;
   end Primes;

   function Primes (High : U64) return Prime_Vectors.Vector is
     (Primes (2, High));

   --  Window flags of Sieve_Range; True marks a crossed-out number.
   package Flag_Vectors is new Ada.Containers.Vectors
     (Index_Type => Natural, Element_Type => Boolean);

   --  sieve.c: range_partial_sieve. Above this depth the divisor primes
   --  are made chunk by chunk for each window segment, not held.
   Held_Depth : constant U64 := 10_000_000;
   --  Window segment lengths for held and chunked divisor primes.
   Held_Span : constant U64 := 2 ** 20;
   Chunked_Span : constant U64 := 2 ** 24;

   --  One chunk of the divisor primes: odd values First + 2 * I.
   Chunk_Count : constant := 2 ** 16;
   type Chunk_Flags is array (Natural range 0 .. Chunk_Count - 1)
     of Boolean;

   --  sieve.c: _sieve_partial. Cross out the multiples of P in
   --  [Base, Last] from P * P on; a smaller multiple of P has a smaller
   --  prime factor, so P itself and the numbers below P * P stay.
   procedure Cross
     (Window : in out Flag_Vectors.Vector; Base, Last, P : U64);

   procedure Cross
     (Window : in out Flag_Vectors.Vector; Base, Last, P : U64)
   is
      M : U64;
   begin
      if Last / P < P then
         return;
      end if;
      M := P * P;
      if M < Base then
         if Base mod P = 0 then
            M := Base;
         elsif P - Base mod P > Last - Base then
            return;
         else
            M := Base + (P - Base mod P);
         end if;
      end if;
      loop
         Window.Replace_Element (Natural (M - Base), True);
         exit when Last - M < P;
         M := M + P;
      end loop;
   end Cross;

   --  sieve.c: sieve_segment. Replace Into by the primes in [Lo, Hi].
   --  Roots holds the primes through Sqrtint (Hi); Hi < 2**32 and
   --  Hi - Lo < 2 * Chunk_Count.
   procedure Chunk_Primes
     (Lo, Hi : U64; Roots : Prime_Vectors.Vector;
      Into : in out Prime_Vectors.Vector);

   procedure Chunk_Primes
     (Lo, Hi : U64; Roots : Prime_Vectors.Vector;
      Into : in out Prime_Vectors.Vector)
   is
      Odd : Chunk_Flags := [others => False];
      First : constant U64 := Lo + (if Lo mod 2 = 0 then 1 else 0);
      Q, M : U64;
   begin
      Into.Clear;
      if Lo <= 2 and then Hi >= 2 then
         Into.Append (2);
      end if;
      if First > Hi then
         return;
      end if;
      for I in Roots.First_Index .. Roots.Last_Index loop
         Q := Roots.Element (I);
         exit when Hi / Q < Q;
         if Q > 2 then
            M := Q * Q;
            if M < First then
               M := First + (Q - First mod Q) mod Q;
               if M mod 2 = 0 then
                  M := M + Q;
               end if;
            end if;
            while M <= Hi loop
               Odd (Natural ((M - First) / 2)) := True;
               M := M + 2 * Q;
            end loop;
         end if;
      end loop;
      M := First;
      loop
         if M > 1 and then not Odd (Natural ((M - First) / 2)) then
            Into.Append (M);
         end if;
         exit when Hi - M < 2;
         M := M + 2;
      end loop;
   end Chunk_Primes;

   function Sieve_Range (Start, Width, Depth : U64)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      High, Base, Last, Lo, Hi, Span : U64;
      Window : Flag_Vectors.Vector;
      Held, Roots, Chunk : Prime_Vectors.Vector;
   begin
      if Width = 0 then
         return Result;
      end if;
      if Start > U64'Last - (Width - 1) then
         raise Constraint_Error with "sieve interval exceeds U64";
      end if;
      High := Start + (Width - 1);
      if High < 2 then
         return Result;
      end if;
      --  range_partial_sieve: at this depth every survivor is prime.
      if Depth >= Int.Sqrtint (High) then
         for P of Primes (Start, High) loop
            Result.Append (P - Start);
         end loop;
         return Result;
      end if;
      --  Depth < Sqrtint (High) < 2**32. The numbers 0 and 1 never stay.
      if Depth <= Held_Depth then
         Held := Primes (Depth);
         Span := Held_Span;
      else
         Roots := Primes (Int.Sqrtint (Depth));
         Span := Chunked_Span;
      end if;
      Base := U64'Max (Start, 2);
      loop
         Last := Base + U64'Min (High - Base, Span - 1);
         Window.Clear;
         Window.Append (False, Ada.Containers.Count_Type (Last - Base + 1));
         if Depth <= Held_Depth then
            for I in Held.First_Index .. Held.Last_Index loop
               Cross (Window, Base, Last, Held.Element (I));
            end loop;
         else
            Lo := 0;
            loop
               Hi := Lo + U64'Min (Depth - Lo, 2 * Chunk_Count - 1);
               Chunk_Primes (Lo, Hi, Roots, Chunk);
               for I in Chunk.First_Index .. Chunk.Last_Index loop
                  Cross (Window, Base, Last, Chunk.Element (I));
               end loop;
               exit when Hi = Depth or else Hi >= Int.Sqrtint (Last);
               Lo := Hi + 1;
            end loop;
         end if;
         for I in Window.First_Index .. Window.Last_Index loop
            if not Window.Element (I) then
               Result.Append (Base + U64 (I) - Start);
            end if;
         end loop;
         exit when Last = High;
         Base := Last + 1;
      end loop;
      return Result;
   end Sieve_Range;

   --  sieve_cluster.c: sieve_cluster. Start values up to Cluster_Small
   --  are checked one by one; larger ones are sieved on a mod-210 wheel
   --  with the primes from 11 through at most Cluster_Small.
   Cluster_Small : constant U64 := 65_536;
   Wheel_Modulus : constant U64 := 210;
   Cluster_Flag_Count : constant := 2 ** 17;
   type Cluster_Flags is array (Natural range 0 .. Cluster_Flag_Count - 1)
     of Boolean;
   type Wheel_Classes is array (Positive range 1 .. 48) of U64;

   function Coprime_Wheel (N : U64) return Boolean is
     (N mod 2 /= 0 and then N mod 3 /= 0 and then N mod 5 /= 0
      and then N mod 7 /= 0);

   --  sieve_cluster.c: is_cluster after the start value is prime.
   --  Overflowing members cannot form a cluster.
   function Cluster_Tail (P : U64; Offsets : Cluster_Offsets)
      return Boolean;

   function Cluster_Tail (P : U64; Offsets : Cluster_Offsets)
      return Boolean is
   begin
      for C of Offsets loop
         if C > U64'Last - P or else not Native_Prime (P + C) then
            return False;
         end if;
      end loop;
      return True;
   end Cluster_Tail;

   --  Cross out row J of column Column for each J < Rows with
   --  Value + Wheel_Modulus * J = 0 mod Q. Inverse is the inverse of
   --  Wheel_Modulus mod Q; Value < Q.
   procedure Cross_Class
     (Flags : in out Cluster_Flags; Column, Columns, Rows : Natural;
      Q, Inverse, Value : U64);

   procedure Cross_Class
     (Flags : in out Cluster_Flags; Column, Columns, Rows : Natural;
      Q, Inverse, Value : U64)
   is
      J : U64 := ((Q - Value) mod Q) * Inverse mod Q;
   begin
      while J < U64 (Rows) loop
         Flags (Natural (J) * Columns + Column) := True;
         J := J + Q;
      end loop;
   end Cross_Class;

   --  sieve_cluster.c: sieve_cluster, the segment loop. Append the
   --  clusters with start values in [Max (Low, Cluster_Small + 1), Last]
   --  in increasing order. A survivor is tested with Native_Prime unless
   --  the sieve primes reach the square root of every member.
   procedure Sieve_Cluster_Window
     (Low, Last : U64; Offsets : Cluster_Offsets;
      Result : in out Prime_Vectors.Vector);

   procedure Sieve_Cluster_Window
     (Low, Last : U64; Offsets : Cluster_Offsets;
      Result : in out Prime_Vectors.Vector)
   is
      Classes : Wheel_Classes := [others => 0];
      Columns : Natural := 0;
      Widest : constant U64 :=
        (if Offsets'Length = 0 then 0 else Offsets (Offsets'Last));
      Full : constant Boolean :=
        Last <= U64'Last - Widest
        and then Int.Sqrtint (Last + Widest) <= Cluster_Small;
      Bound : constant U64 :=
        (if Full then Int.Sqrtint (Last + Widest) else Cluster_Small);
      Sieving : constant Prime_Vectors.Vector := Primes (11, Bound);
      Inverses : Prime_Vectors.Vector;
      Flags : Cluster_Flags;
      Rows : Natural;
      Base, Span, Off, P, Q, T : U64;
      Good : Boolean;
   begin
      for R in U64 range 0 .. Wheel_Modulus - 1 loop
         Good := Coprime_Wheel (R);
         for C of Offsets loop
            Good := Good and then Coprime_Wheel (R + C mod Wheel_Modulus);
         end loop;
         if Good then
            Columns := Columns + 1;
            Classes (Columns) := R;
         end if;
      end loop;
      if Columns = 0 then
         return;
      end if;
      Rows := Cluster_Flag_Count / Columns;
      Span := Wheel_Modulus * U64 (Rows);
      for I in Sieving.First_Index .. Sieving.Last_Index loop
         Q := Sieving.Element (I);
         Inverses.Append (Int.Invmod (Wheel_Modulus mod Q, Q).Value);
      end loop;
      Base := (U64'Max (Low, Cluster_Small + 1) / Wheel_Modulus)
        * Wheel_Modulus;
      loop
         Flags := [others => False];
         for I in Sieving.First_Index .. Sieving.Last_Index loop
            Q := Sieving.Element (I);
            T := Base mod Q;
            for Column in 1 .. Columns loop
               Cross_Class
                 (Flags, Column - 1, Columns, Rows, Q, Inverses.Element (I),
                  (T + Classes (Column)) mod Q);
               for C of Offsets loop
                  Cross_Class
                    (Flags, Column - 1, Columns, Rows, Q,
                     Inverses.Element (I),
                     (T + Classes (Column) + C mod Q) mod Q);
               end loop;
            end loop;
         end loop;
         for Index in 0 .. Rows * Columns - 1 loop
            Off := Wheel_Modulus * U64 (Index / Columns)
              + Classes (Index mod Columns + 1);
            exit when Off > Last - Base;
            P := Base + Off;
            if not Flags (Index) and then P >= Low
              and then P > Cluster_Small
              and then (Full or else
                          (Native_Prime (P)
                           and then Cluster_Tail (P, Offsets)))
            then
               Result.Append (P);
            end if;
         end loop;
         exit when Last - Base < Span;
         Base := Base + Span;
      end loop;
   end Sieve_Cluster_Window;

   function Sieve_Prime_Cluster
     (Low, High : U64; Offsets : Cluster_Offsets)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      Last : U64 := High;
      Good, Covered : Boolean;
      Count : constant U64 := U64 (Offsets'Length) + 1;
   begin
      if Offsets'Length > 98 then
         raise Constraint_Error with "too many cluster offsets";
      end if;
      for I in Offsets'Range loop
         if Offsets (I) > 2 ** 32 - 1 or else Offsets (I) mod 2 /= 0
           or else (I > Offsets'First
                    and then Offsets (I) <= Offsets (I - 1))
         then
            raise Constraint_Error with "invalid cluster offsets";
         end if;
      end loop;
      --  sieve_cluster.c: is_admissible. A covered residue class bounds
      --  all exceptional clusters by its small prime.
      for Q of Primes (Count) loop
         Covered := True;
         for R in U64 range 0 .. Q - 1 loop
            Good := R = 0;
            for C of Offsets loop
               Good := Good or else C mod Q = R;
            end loop;
            Covered := Covered and then Good;
         end loop;
         if Covered then
            Last := U64'Min (Last, Q);
         end if;
      end loop;
      for P of Primes (Low, U64'Min (Last, Cluster_Small)) loop
         if Cluster_Tail (P, Offsets) then
            Result.Append (P);
         end if;
      end loop;
      if Last > Cluster_Small and then Low <= Last then
         Sieve_Cluster_Window (Low, Last, Offsets, Result);
      end if;
      return Result;
   end Sieve_Prime_Cluster;

   function Sum_Primes (Low, High : U64) return Int.Optional_U64 is
      Sum : U64 := 0;
      First : U64 := Low;
      Last : U64;
      Values : Prime_Vectors.Vector;
   begin
      if Low > High then
         return (Defined => True, Value => 0);
      end if;
      loop
         Last := First + U64'Min (High - First, Segment_Bytes * 30 - 1);
         Values := Primes (First, Last);
         for I in Values.First_Index .. Values.Last_Index loop
            declare
               P : constant U64 := Values.Element (I);
            begin
               if P > U64'Last - Sum then
                  return (Defined => False);
               end if;
               Sum := Sum + P;
            end;
         end loop;
         exit when Last = High;
         First := Last + 1;
      end loop;
      return (Defined => True, Value => Sum);
   end Sum_Primes;
end Math_Prime_Util.Sieve;
