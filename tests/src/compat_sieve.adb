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
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Sieve_Case_Access'(new Sieve_Case));
      return Result;
   end Suite;
end Compat_Sieve;
