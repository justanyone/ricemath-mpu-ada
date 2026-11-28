with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Containers;
with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;

package body Compat_Ranges is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Ada.Real_Time;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Families;
   use type U64;
   use type Ada.Containers.Count_Type;
   type Range_Case is new Test_Case with record
      Label : String (1 .. 13) := "Compat_Ranges";
   end record;
   type Range_Access is access all Range_Case;
   overriding function Name (T : Range_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Range_Case);

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));
   function Image (N : Int.Optional_U64) return String is
     (if N.Defined then Image (N.Value) else "undef");

   function Applicable (Func : String) return Boolean is
     (Func = "semiprime_count" or else Func = "nth_semiprime"
      or else Func = "semiprime_count_approx"
      or else Func = "nth_semiprime_approx"
      or else Func = "ramanujan_primes"
      or else Func = "ramanujan_prime_count"
      or else Func = "nth_ramanujan_prime"
      or else Func = "nth_ramanujan_prime_lower"
      or else Func = "nth_ramanujan_prime_upper"
      or else Func = "nth_ramanujan_prime_approx");

   procedure Replay (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector := Load ("families");
      Total, Replayed : Natural := 0;
      Skipped : constant Natural := 0;
      N : U64;
      Got : Unbounded_String;
      Start : constant Time := Clock;
   begin
      Assert (T in Range_Case, "range replay case");
      for C of Cases loop
         if Applicable (To_String (C.Func)) then
            Total := Total + 1;
            N := U64'Value (To_String (C.Args (1)));
            declare
               Func : constant String := To_String (C.Func);
            begin
               if Func = "semiprime_count" then
                  Got := To_Unbounded_String
                    (Image ((if C.Args.Length = 1 then Semiprime_Count (N)
                             else Semiprime_Count
                               (N, U64'Value (To_String (C.Args (2)))))));
               elsif Func = "semiprime_count_approx" then
                  Got := To_Unbounded_String
                    (Image (Semiprime_Count_Approx (N)));
               elsif Func = "nth_semiprime" then
                  Got := To_Unbounded_String (Image (Nth_Semiprime (N)));
               elsif Func = "nth_semiprime_approx" then
                  Got := To_Unbounded_String
                    (Image (Nth_Semiprime_Approx (N)));
               elsif Func = "ramanujan_prime_count" then
                  Got := To_Unbounded_String
                    (Image ((if Natural (C.Args.Length) = 1 then
                                Ramanujan_Prime_Count (N)
                             else Ramanujan_Prime_Count
                               (N, U64'Value (To_String (C.Args (2)))))));
               elsif Func = "nth_ramanujan_prime" then
                  Got := To_Unbounded_String (Image (Nth_Ramanujan_Prime (N)));
               elsif Func = "nth_ramanujan_prime_lower" then
                  Got := To_Unbounded_String
                    (Image (Nth_Ramanujan_Prime_Lower (N)));
               elsif Func = "nth_ramanujan_prime_upper" then
                  Got := To_Unbounded_String
                    (Image (Nth_Ramanujan_Prime_Upper (N)));
               elsif Func = "nth_ramanujan_prime_approx" then
                  Got := To_Unbounded_String
                    (Image (Nth_Ramanujan_Prime_Approx (N)));
               elsif Func = "ramanujan_primes" then
                  Got := Null_Unbounded_String;
                  declare
                     Low : constant U64 :=
                       (if C.Args.Length = 1 then 0 else N);
                     High : constant U64 :=
                       (if C.Args.Length = 1 then N else
                          U64'Value (To_String (C.Args (2))));
                     Values : constant Sieve.Prime_Vectors.Vector :=
                       Ramanujan_Primes (Low, High);
                  begin
                     for I in Values.First_Index .. Values.Last_Index loop
                        if Length (Got) > 0 then
                           Append (Got, " ");
                        end if;
                        Append (Got, Image (Values.Element (I)));
                     end loop;
                     if Length (Got) = 0 then
                        Got := To_Unbounded_String ("undef");
                     end if;
                  end;
               end if;
               Assert (Got = C.Result,
                 "tests/fixtures/families.tsv:" & Image (U64 (C.Line_Number))
                 & " " & Func & " expected " & To_String (C.Result)
                 & " got " & To_String (Got));
               Replayed := Replayed + 1;
            end;
         end if;
      end loop;
      --  No range skips remain in this fixture revision. Any future skip
      --  must increment Skipped and print fixture path, line and reason.
      Assert (Total = 520, "applicable fixture total changed");
      Assert (Replayed + Skipped = Total, "range replay accounting");
      Ada.Text_IO.Put_Line
        ("replay compat_ranges replayed=" & Image (U64 (Replayed)) &
         " skipped=" & Image (U64 (Skipped)));
      Assert (To_Duration (Clock - Start) < 60.0, "range replay budget");
   end Replay;

   procedure Boundaries (T : in out Test_Case'Class) is
      Start : Time := Clock;
      V : Int.Optional_U64;
   begin
      Assert (T in Range_Case, "range boundary case");
      V := Nth_Ramanujan_Prime_Approx (200_000_000_000_000_000);
      Assert (V.Defined and then V.Value > 0, "raised approximation bound");
      Assert (To_Duration (Clock - Start) < 5.0, "approximation budget");
      Start := Clock;
      --  The candidate 2**31 endpoint exceeded 5 seconds on the checked
      --  worker, so retain the old contract and use fixture index 1_000_000.
      --  This is the largest exact fixture index and serves as the
      --  deterministic under-five-second witness; no giant oracle table.
      V := Nth_Semiprime (1_000_000);
      Assert (V.Defined and then V.Value = 5_109_839,
              "budgeted exact semiprime witness");
      Assert (To_Duration (Clock - Start) < 5.0, "semiprime budget");
      --  Its 70_324-integer bound window spans three 32_768 segments.
      --  Independent nth/count fixtures agree at this index and value.
      V := Nth_Ramanujan_Prime (5_964_377);
      Assert (V.Defined and then V.Value = 225_792_607,
              "Noe state crosses segment boundaries");
      Assert (not Nth_Semiprime (0).Defined, "zero index");
      Assert (not Nth_Ramanujan_Prime_Approx (0).Defined, "zero estimate");
   end Boundaries;

   overriding function Name (T : Range_Case) return AUnit.Message_String is
     (AUnit.Format (T.Label));

   overriding procedure Register_Tests (T : in out Range_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "family replay");
      Registration.Register_Routine
        (T, Boundaries'Access, "family boundaries");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Range_Access'(new Range_Case));
      return Result;
   end Suite;
end Compat_Ranges;
