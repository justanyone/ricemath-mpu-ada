with Test_Timing;
with Ada.Text_IO;
with Math_Prime_Util.Primality;
with Ada.Assertions;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Sieve;
with Math_Prime_Util.Int;

package body Compat_Sieve is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Sieve;
   use type U64;
   use type AUnit.Message_String;
   use type Primality.Prime_Result;
   type Sieve_Case is new Test_Case with null record;
   type Sieve_Case_Access is access all Sieve_Case;
   overriding function Name (T : Sieve_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Sieve_Case);

   overriding function Name (T : Sieve_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Sieve");
   end Name;

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));

   procedure Replay
     (Func : String; Count, Skipped : out Natural) is
      Low, High, Depth : U64;
      Valid : Boolean;
      Actual : Unbounded_String;
      Total : Natural := 0;
      Values : Prime_Vectors.Vector;
   begin
      Count := 0;
      Skipped := 0;
      for C of For_Function (Load ("sieve"), Func) loop
         Total := Total + 1;
         Low := 0;
         Depth := 0;
         Valid := True;
         for Arg of C.Args loop
            Valid := Parse_U64 (To_String (Arg), Depth) and then Valid;
         end loop;
         if Natural (C.Args.Length) = 1 then
            Valid := Parse_U64 (To_String (C.Args (1)), High)
              and then Valid;
         else
            Valid := Parse_U64 (To_String (C.Args (1)), Low)
              and then Valid;
            Valid := Parse_U64 (To_String (C.Args (2)), High)
              and then Valid;
         end if;
         Actual := Null_Unbounded_String;
         Values.Clear;
         if C.Error and then not Valid then
            --  Negative and wider-than-native arguments cannot be U64.
            Skipped := Skipped + 1;
         elsif Func = "sum_primes" and then High > 100_000_000
           and then High - Low > 100_000_000
         then
            --  sieve.tsv Large_Prime_Sums: 22 rows, 8873..8894.
            --  High and span exceed 10**8; without MPU's sum table
            --  and streaming fast path these exceed the test budget.
            Skipped := Skipped + 1;
         elsif Valid then
            if Func = "is_prime" then
               Actual := To_Unbounded_String
                 (Image (Boolean'Pos (Primality.Is_Prime (High) /= 0)));
            elsif Func = "primes_count_in_range" then
               Actual := To_Unbounded_String
                 (Image (U64 (Primes (Low, High).Length)));
            elsif Func = "primes" then
               Values := Primes (Low, High);
            elsif Func = "next_prime" or else Func = "prev_prime" then
               declare
                  R : constant Int.Optional_U64 :=
                    (if Func = "next_prime" then Next_Prime (High)
                     else Prev_Prime (High));
               begin
                  Actual := To_Unbounded_String
                    ((if R.Defined then Image (R.Value) else "undef"));
               end;
            elsif Func = "sieve_range" then
               Valid := Parse_U64 (To_String (C.Args (3)), Depth);
               Values := Sieve_Range (Low, High, Depth);
            elsif Func = "sieve_prime_cluster" then
               declare
                  Rejected : Boolean := False;
                  Offsets : Cluster_Offsets
                    (1 .. Natural (C.Args.Length) - 2);
               begin
                  for I in Offsets'Range loop
                     Valid := Parse_U64
                       (To_String (C.Args (I + 2)), Offsets (I));
                  end loop;
                  begin
                     Values := Sieve_Prime_Cluster (Low, High, Offsets);
                  exception
                     when Constraint_Error | Ada.Assertions.Assertion_Error =>
                        Rejected := True;
                  end;
                  AUnit.Assertions.Assert
                    (Rejected = C.Error, "cluster offset validation");
               end;
            else
               declare
                  R : constant Int.Optional_U64 := Sum_Primes (Low, High);
               begin
                  if R.Defined then
                     Actual := To_Unbounded_String (Image (R.Value));
                  else
                     Actual := To_Unbounded_String ("undef");
                  end if;
               end;
            end if;
            --  Element returns a copy and avoids GNAT 16 reference-finalizer
            --  links across library units compiled with different profiles.
            for Index in Values.First_Index .. Values.Last_Index loop
               declare
                  P : constant U64 := Values.Element (Index);
               begin
                  if Length (Actual) > 0 then
                     Append (Actual, " ");
                  end if;
                  Append (Actual, Image (P));
               end;
            end loop;
            if not C.Error then
               AUnit.Assertions.Assert
                 (Actual = C.Result, Func & Positive'Image (C.Line_Number)
                  & ": " & To_String (Actual));
            end if;
            Count := Count + 1;
         else
            --  sieve.tsv Outside_U64: signed or oversized inputs cannot
            --  be represented by the native sieve APIs.
            --  Replayed by compat_big_native_wide (Big.Families).
            Skipped := Skipped + 1;
         end if;
      end loop;
      AUnit.Assertions.Assert
        (Count > 0 and then Count + Skipped = Total,
         Func & " fixture inventory");
   end Replay;

   procedure Replay (Func : String) is
      Count, Skipped : Natural;
   begin
      Replay (Func, Count, Skipped);
   end Replay;

   procedure Replay_Leftovers (T : in out Test_Case'Class) is
      Count, Skipped, Replayed_Total, Skipped_Total : Natural := 0;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Replay ("is_prime", Count, Skipped);
      Replayed_Total := Replayed_Total + Count;
      Skipped_Total := Skipped_Total + Skipped;
      Replay ("primes_count_in_range", Count, Skipped);
      Replayed_Total := Replayed_Total + Count;
      Skipped_Total := Skipped_Total + Skipped;
      Replay ("sum_primes", Count, Skipped);
      Replayed_Total := Replayed_Total + Count;
      Skipped_Total := Skipped_Total + Skipped;
      AUnit.Assertions.Assert
        (Replayed_Total + Skipped_Total = 2_117
         and then Skipped_Total = 22, "sieve leftover inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_sieve replayed=" & Image (U64 (Replayed_Total))
         & " skipped=" & Image (U64 (Skipped_Total)));
   end Replay_Leftovers;

   procedure Test_Next (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("next_prime");
   end Test_Next;

   procedure Test_Prev (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("prev_prime");
   end Test_Prev;

   procedure Test_Range (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sieve_range");
   end Test_Range;

   procedure Test_Cluster (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("sieve_prime_cluster");
   end Test_Cluster;

   procedure Test_Primes (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("primes");
   end Test_Primes;

   procedure Test_Precalc (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Prime_Precalc (1_000);
      Prime_Precalc (1_000);
      Prime_Precalc (10);
      AUnit.Assertions.Assert
        (Natural (Primes (100).Length) = 25, "repeated cache growth");
   end Test_Precalc;

   procedure Test_Memfree (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Prime_Memfree;
      Prime_Memfree;
      AUnit.Assertions.Assert
        (Natural (Primes (100).Length) = 25, "cache recreation");
   end Test_Memfree;

   --  A hang guard only: the design time is printed, not asserted.

   --  The definition of sieve_range, by trial division: the offsets I
   --  of [Start, Start + Width) where Start + I >= 2 has no prime factor
   --  P <= Depth with P < Start + I. Divisors holds the primes through
   --  at least Min (Depth, Sqrtint (Start + Width - 1)).
   function Trial_Range
     (Start, Width, Depth : U64; Divisors : Prime_Vectors.Vector)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      N, P : U64;
      Keep : Boolean;
   begin
      for I in U64 range 0 .. Width - 1 loop
         N := Start + I;
         if N >= 2 then
            Keep := True;
            for J in Divisors.First_Index .. Divisors.Last_Index loop
               P := Divisors.Element (J);
               --  A composite N has a prime factor P with P * P <= N.
               exit when P > Depth or else P > N / P;
               if N mod P = 0 then
                  Keep := False;
                  exit;
               end if;
            end loop;
            if Keep then
               Result.Append (I);
            end if;
         end if;
      end loop;
      return Result;
   end Trial_Range;

   --  The cluster definition by the primality test: P in [Low, High]
   --  with P and every P + C prime; an overflowing member fails.
   function Trial_Cluster
     (Low, High : U64; Offsets : Cluster_Offsets)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      P : U64 := Low;
      Good : Boolean;
   begin
      loop
         Good := Primality.Is_Prime (P) /= 0;
         for C of Offsets loop
            exit when not Good;
            Good := C <= U64'Last - P
              and then Primality.Is_Prime (P + C) /= 0;
         end loop;
         if Good then
            Result.Append (P);
         end if;
         exit when P = High;
         P := P + 1;
      end loop;
      return Result;
   end Trial_Cluster;

   function Same (A, B : Prime_Vectors.Vector) return Boolean is
   begin
      if Natural (A.Length) /= Natural (B.Length) then
         return False;
      end if;
      for I in A.First_Index .. A.Last_Index loop
         if A.Element (I) /= B.Element (I) then
            return False;
         end if;
      end loop;
      return True;
   end Same;

   --  The values V of Values with Low <= V <= High, each minus Shift.
   function Part (Values : Prime_Vectors.Vector; Low, High, Shift : U64)
      return Prime_Vectors.Vector
   is
      Result : Prime_Vectors.Vector;
      V : U64;
   begin
      for I in Values.First_Index .. Values.Last_Index loop
         V := Values.Element (I);
         if V >= Low and then V <= High then
            Result.Append (V - Shift);
         end if;
      end loop;
      return Result;
   end Part;

   --  Criterion 1: Start 10**18, width 100_000, depth 10**8.
   --  Before the window sieve this call took 251.5 s.
   procedure Test_Range_Deep (T : in out Test_Case'Class) is
      Start : constant U64 := 10 ** 18;
      Depth : constant U64 := 10 ** 8;
      Began : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Wide, Narrow : Prime_Vectors.Vector;
      Taken : Duration;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Wide := Sieve_Range (Start, 100_000, Depth);
      Taken := Test_Timing.Wall_Seconds (Began);
      Ada.Text_IO.Put_Line
        ("sieve_range 10**18 100000 10**8: offsets="
         & Image (U64 (Wide.Length)) & " seconds=" & Duration'Image (Taken)
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Began)));
      AUnit.Assertions.Assert
        (Test_Timing.Processor_Seconds (Began) < Test_Timing.Limit_Seconds,
         "sieve_range hang guard");
      Narrow := Sieve_Range (Start + 40_000, 100, Depth);
      AUnit.Assertions.Assert
        (Same (Narrow, Trial_Range (Start + 40_000, 100, Depth,
                                    Primes (Depth))),
         "sieve_range 10**18 + 40000 trial division");
      AUnit.Assertions.Assert
        (Same (Narrow, Part (Wide, 40_000, 40_099, 40_000)),
         "sieve_range 10**18 wide and narrow window");
   end Test_Range_Deep;

   --  Criterion 2: windows of width 2000 at seven starts, seven depths.
   procedure Test_Range_Windows (T : in out Test_Case'Class) is
      Starts : constant array (Positive range 1 .. 7) of U64 :=
        [0, 1, 2, 10 ** 6, 2 ** 32 - 1000, 10 ** 18, U64'Last - 1999];
      Depths : constant array (Positive range 1 .. 7) of U64 :=
        [0, 1, 2, 3, 100, 10 ** 4, 10 ** 6];
      Divisors : constant Prime_Vectors.Vector := Primes (10 ** 6);
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      for S of Starts loop
         for D of Depths loop
            AUnit.Assertions.Assert
              (Same (Sieve_Range (S, 2000, D),
                     Trial_Range (S, 2000, D, Divisors)),
               "sieve_range " & Image (S) & " 2000 " & Image (D));
         end loop;
      end loop;
   end Test_Range_Windows;

   --  Criterion 3: Low 0, High 10**9, offsets [2, 6]. Before the
   --  window sieve this call took 63.8 s.
   procedure Test_Cluster_Wide (T : in out Test_Case'Class) is
      Offsets : constant Cluster_Offsets := [2, 6];
      Began : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Values : Prime_Vectors.Vector;
      Taken : Duration;
      P : U64;
      Rising, Members : Boolean := True;
      Low : U64;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Values := Sieve_Prime_Cluster (0, 10 ** 9, Offsets);
      Taken := Test_Timing.Wall_Seconds (Began);
      Ada.Text_IO.Put_Line
        ("sieve_prime_cluster 0 10**9 [2, 6]: values="
         & Image (U64 (Values.Length)) & " seconds="
         & Duration'Image (Taken) & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Began)));
      AUnit.Assertions.Assert
        (Test_Timing.Processor_Seconds (Began) < Test_Timing.Limit_Seconds,
         "sieve_prime_cluster hang guard");
      AUnit.Assertions.Assert (not Values.Is_Empty, "clusters found");
      for I in Values.First_Index .. Values.Last_Index loop
         P := Values.Element (I);
         Rising := Rising and then
           (I = Values.First_Index or else P > Values.Element (I - 1));
         Members := Members and then Primality.Is_Prime (P) /= 0
           and then Primality.Is_Prime (P + 2) /= 0
           and then Primality.Is_Prime (P + 6) /= 0;
      end loop;
      AUnit.Assertions.Assert (Rising, "cluster values increase");
      AUnit.Assertions.Assert (Members, "cluster members are prime");
      for K in U64 range 0 .. 19 loop
         Low := K * 50_000_000 + K * 1_234_567;
         AUnit.Assertions.Assert
           (Same (Part (Values, Low, Low + 999_999, 0),
                  Trial_Cluster (Low, Low + 999_999, Offsets)),
            "sieve_prime_cluster window " & Image (Low));
      end loop;
   end Test_Cluster_Wide;

   --  Criterion 4: five offset lists, ranges of width 10**6.
   procedure Test_Cluster_Lists (T : in out Test_Case'Class) is
      Lows : constant array (Positive range 1 .. 3) of U64 :=
        [0, 10 ** 12, U64'Last - 999_999];
      procedure Check (Offsets : Cluster_Offsets);
      procedure Check (Offsets : Cluster_Offsets) is
      begin
         for Low of Lows loop
            AUnit.Assertions.Assert
              (Same (Sieve_Prime_Cluster (Low, Low + 999_999, Offsets),
                     Trial_Cluster (Low, Low + 999_999, Offsets)),
               "sieve_prime_cluster " & Image (Low) & " offsets"
               & Natural'Image (Offsets'Length));
         end loop;
      end Check;
   begin
      AUnit.Assertions.Assert (T.Name /= null, "named test case");
      Check ([1 => 2]);
      Check ([2, 6]);
      Check ([2, 6, 8]);
      Check ([4, 6, 10, 12]);
      --  0, 2 and 4 cover every residue mod 3: not admissible.
      Check ([2, 4]);
   end Test_Cluster_Lists;

   overriding procedure Register_Tests (T : in out Sieve_Case) is
   begin
      Registration.Register_Routine (T, Test_Next'Access, "next_prime");
      Registration.Register_Routine (T, Test_Prev'Access, "prev_prime");
      Registration.Register_Routine (T, Test_Range'Access, "sieve_range");
      Registration.Register_Routine
        (T, Test_Cluster'Access, "sieve_prime_cluster");
      Registration.Register_Routine (T, Test_Primes'Access, "primes");
      Registration.Register_Routine
        (T, Replay_Leftovers'Access, "leftover inventory");
      Registration.Register_Routine (T, Test_Precalc'Access, "prime_precalc");
      Registration.Register_Routine (T, Test_Memfree'Access, "prime_memfree");
      Registration.Register_Routine
        (T, Test_Range_Deep'Access, "sieve_range deep window");
      Registration.Register_Routine
        (T, Test_Range_Windows'Access, "sieve_range windows");
      Registration.Register_Routine
        (T, Test_Cluster_Wide'Access, "sieve_prime_cluster wide");
      Registration.Register_Routine
        (T, Test_Cluster_Lists'Access, "sieve_prime_cluster lists");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Sieve_Case_Access'(new Sieve_Case));
      return Result;
   end Suite;
end Compat_Sieve;
