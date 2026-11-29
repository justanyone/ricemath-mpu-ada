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

   function Sieve_Range (Start, Width, Depth : U64)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      High, N : U64;
      Keep : Boolean;
      Divisors : Prime_Vectors.Vector;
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
      if Depth >= Int.Sqrtint (High) then
         for P of Primes (Start, High) loop
            Result.Append (P - Start);
         end loop;
         return Result;
      end if;
      Divisors := Primes (Depth);
      N := U64'Max (Start, 2);
      loop
         Keep := True;
         for P of Divisors loop
            if N /= P and then N mod P = 0 then
               Keep := False;
               exit;
            end if;
         end loop;
         if Keep then
            Result.Append (N - Start);
         end if;
         exit when N = High;
         N := N + 1;
      end loop;
      return Result;
   end Sieve_Range;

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
      for P of Primes (Low, Last) loop
         Good := True;
         for C of Offsets loop
            if C > U64'Last - P or else not Native_Prime (P + C) then
               Good := False;
               exit;
            end if;
         end loop;
         if Good then
            Result.Append (P);
         end if;
      end loop;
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
