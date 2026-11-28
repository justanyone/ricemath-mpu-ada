with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Containers;
with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Ada.Assertions;
with Math_Prime_Util.Combinat;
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
   use type Int.I128;
   use type Ada.Containers.Count_Type;
   type Range_Case is new Test_Case with record
      Label : String (1 .. 13) := "Compat_Ranges";
   end record;
   type Range_Access is access all Range_Case;
   --  Combinatorial rows run as their own case so that the family
   --  selection "Compat_Ranges" and this one stay under a minute each.
   type Combinat_Case is new Test_Case with record
      Label : String (1 .. 22) := "Compat_Ranges_Combinat";
   end record;
   type Combinat_Access is access all Combinat_Case;
   overriding function Name (T : Combinat_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Combinat_Case);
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

   function Image (N : Int.I128) return String is
     (Ada.Strings.Fixed.Trim (Int.I128'Image (N), Ada.Strings.Both));
   --  Rows of one fixture for the combinatorial functions whose ranges
   --  were audited. Skips are named: each prints path, line and reason.
   procedure Replay_Combinat_Rows
     (Path : String; Cases : Case_Vectors.Vector;
      Total, Replayed, Skipped : out Natural)
   is
      N : U64;
      Func : Unbounded_String;
      Skip_Reason : Unbounded_String;
   begin
      Total := 0;
      Replayed := 0;
      Skipped := 0;
      for C of Cases loop
         Func := C.Func;
         if Func = "integer_complexity" or else Func = "is_congruent_number"
           or else Func = "hclassno"
         then
            Total := Total + 1;
            Skip_Reason := Null_Unbounded_String;
            if Func = "hclassno" then
               declare
                  R : constant Int.Optional_I128 :=
                    Combinat.Hclassno_Wide
                      (Int.I128'Value (To_String (C.Args (1))));
               begin
                  Assert (not C.Undef and then not C.Error,
                          Path & ":" & Image (U64 (C.Line_Number))
                          & " hclassno row must have a value");
                  Assert (R.Defined and then Image (R.Value) = C.Result,
                          Path & ":" & Image (U64 (C.Line_Number))
                          & " hclassno expected " & To_String (C.Result));
               end;
            elsif C.Error then
               Skip_Reason := To_Unbounded_String
                 ("C croaks on a negative argument; Ada takes U64");
            elsif Parse_U64 (To_String (C.Args (1)), N) then
               if Func = "integer_complexity" then
                  if C.Undef then
                     Skip_Reason := To_Unbounded_String
                       ("n = 0 only frees the C cache; Ada has no result");
                  elsif N > Combinat.Integer_Complexity_Limit then
                     Skip_Reason := To_Unbounded_String
                       ("above Integer_Complexity_Limit (5 second budget)");
                  else
                     Assert (Image (Combinat.Integer_Complexity (N))
                             = C.Result,
                             Path & ":" & Image (U64 (C.Line_Number))
                             & " integer_complexity");
                  end if;
               elsif N > 2 ** 32 - 1 then
                  Skip_Reason := To_Unbounded_String
                    ("above the Tunnell-only limit 2**32-1 (5 second budget)");
               else
                  Assert (Combinat.Is_Congruent_Number (N) = (C.Result = "1"),
                          Path & ":" & Image (U64 (C.Line_Number))
                          & " is_congruent_number");
               end if;
            else
               Skip_Reason := To_Unbounded_String ("unparsable argument");
            end if;
            if Length (Skip_Reason) > 0 then
               Skipped := Skipped + 1;
               Ada.Text_IO.Put_Line
                 ("skip " & Path & ":" & Image (U64 (C.Line_Number)) & " "
                  & To_String (Func) & " " & To_String (Skip_Reason));
            else
               Replayed := Replayed + 1;
            end if;
         end if;
      end loop;
   end Replay_Combinat_Rows;
   procedure Replay_Combinat (T : in out Test_Case'Class) is
      Comb_Total, Comb_Done, Comb_Skip : Natural;
      Arith_Total, Arith_Done, Arith_Skip : Natural;
      Start : constant Time := Clock;
   begin
      Assert (T in Combinat_Case, "combinatorial replay case");
      Replay_Combinat_Rows
        ("tests/fixtures/combinat.tsv", Load ("combinat"),
         Comb_Total, Comb_Done, Comb_Skip);
      Replay_Combinat_Rows
        ("tests/fixtures/arith.tsv", Load ("arith"),
         Arith_Total, Arith_Done, Arith_Skip);
      --  Applicable row counts of the fixtures in this revision:
      --  combinat.tsv holds 333 integer_complexity, 457
      --  is_congruent_number and 206 hclassno rows; arith.tsv holds 74
      --  hclassno rows. Every hclassno row is replayed.
      Assert (Comb_Total = 996, "combinat applicable total changed");
      Assert (Arith_Total = 74, "arith applicable total changed");
      Assert (Comb_Done + Comb_Skip = Comb_Total, "combinat accounting");
      Assert (Arith_Done + Arith_Skip = Arith_Total, "arith accounting");
      Assert (Arith_Skip = 0, "no hclassno row may be skipped");
      Ada.Text_IO.Put_Line
        ("replay compat_ranges_combinat replayed="
         & Image (U64 (Comb_Done + Arith_Done)) & " skipped="
         & Image (U64 (Comb_Skip + Arith_Skip)) & " total="
         & Image (U64 (Comb_Total + Arith_Total)));
      Assert (To_Duration (Clock - Start) < 60.0, "combinat replay budget");
   end Replay_Combinat;
   procedure Combinat_Boundaries (T : in out Test_Case'Class) is
      Start : Time := Clock;
      R : Int.Optional_I128;
      Old : Combinat.Optional_U64;
      Rejected : Boolean := False;
   begin
      Assert (T in Combinat_Case, "combinatorial boundary case");
      --  Domain ends below zero need no search: the result is zero.
      R := Combinat.Hclassno_Wide (-(2 ** 63));
      Assert (R.Defined and then R.Value = 0, "lowest domain value");
      R := Combinat.Hclassno_Wide (-1);
      Assert (R.Defined and then R.Value = 0, "negative one");
      R := Combinat.Hclassno_Wide (0);
      Assert (R.Defined and then R.Value = -1, "zero gives signed minus one");
      --  Above the domain the contract refuses the call.
      begin
         R := Combinat.Hclassno_Wide (2 ** 63);
      exception
         when Ada.Assertions.Assertion_Error =>
            Rejected := True;
      end;
      Assert (Rejected, "2**63 is outside the contract");
      --  2**63 - 1 is the highest accepted input but needs hours (as in C,
      --  where hclassno is a sqrt (n) loop of divisor work). 2**36 took
      --  3.0 s and 2**37 took 4.3 s on the checked worker; 2**36 is the
      --  largest input run here, and its result must agree with the
      --  unsigned API (the 12 * H(n) of 2**36 fits U64).
      Start := Clock;
      R := Combinat.Hclassno_Wide (2 ** 36);
      Assert (To_Duration (Clock - Start) < 5.0, "wide class number budget");
      Old := Combinat.Hclassno (2 ** 36);
      Assert (R.Defined and then Old.Defined
              and then R.Value = Int.I128 (Old.Value),
              "wide result agrees with the unsigned result");
      Assert (R.Value > 0 and then R.Value <= Int.I128 (U64'Last),
              "result fits U64");
   end Combinat_Boundaries;
   overriding function Name (T : Range_Case) return AUnit.Message_String is
     (AUnit.Format (T.Label));

   overriding procedure Register_Tests (T : in out Range_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "family replay");
      Registration.Register_Routine
        (T, Boundaries'Access, "family boundaries");
   end Register_Tests;
   overriding function Name
     (T : Combinat_Case) return AUnit.Message_String is
     (AUnit.Format (T.Label));
   overriding procedure Register_Tests (T : in out Combinat_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Combinat'Access, "combinatorial replay");
      Registration.Register_Routine
        (T, Combinat_Boundaries'Access, "combinatorial boundaries");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Range_Access'(new Range_Case));
      Result.Add_Test (Combinat_Access'(new Combinat_Case));
      return Result;
   end Suite;
end Compat_Ranges;
