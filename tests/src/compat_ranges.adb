with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Containers;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Ada.Assertions;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Rational;
with Math_Prime_Util.Sieve;
with Test_Timing;

package body Compat_Ranges is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Families;
   use type U64;
   use type Rational.Fraction;
   use type Int.I128;
   use type Ada.Containers.Count_Type;
   package Duration_IO is new Ada.Text_IO.Fixed_IO (Duration);

   procedure Report_Budget (Name : String; Seconds : Duration) is
      Buffer : String (1 .. 32);
   begin
      Duration_IO.Put (Buffer, Seconds, Aft => 3, Exp => 0);
      Ada.Text_IO.Put_Line
        ("budget " & Name & " "
         & Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both));
   end Report_Budget;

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
   --  Rational rows (Farey family) and the aggregate over all fixtures.
   type Rational_Case is new Test_Case with record
      Label : String (1 .. 22) := "Compat_Ranges_Rational";
   end record;
   type Rational_Access is access all Rational_Case;
   type Total_Case is new Test_Case with record
      Label : String (1 .. 19) := "Compat_Ranges_Total";
   end record;
   type Total_Access is access all Total_Case;
   overriding function Name (T : Rational_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Rational_Case);
   overriding function Name (T : Total_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Total_Case);
   overriding function Name (T : Range_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Range_Case);

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));
   function Image (N : Int.Optional_U64) return String is
     (if N.Defined then Image (N.Value) else "undef");

   --  Replay accounting of one fixture. Done is set once the rows ran, so
   --  the aggregate case reuses a replay that already happened.
   type Tally is record
      Total, Replayed, Skipped : Natural := 0;
      Done : Boolean := False;
   end record;
   Families_Tally, Combinat_Tally, Arith_Tally, Rational_Tally : Tally;

   procedure Report (Path : String; X : Tally) is
   begin
      Ada.Text_IO.Put_Line
        ("fixture " & Path & " replayed=" & Image (U64 (X.Replayed))
         & " skipped=" & Image (U64 (X.Skipped))
         & " total=" & Image (U64 (X.Total)));
   end Report;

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

   procedure Ensure_Families is
      Cases : constant Case_Vectors.Vector := Load ("families");
      Total, Replayed : Natural := 0;
      Skipped : constant Natural := 0;
      N : U64;
      Got : Unbounded_String;
   begin
      if Families_Tally.Done then
         return;
      end if;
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
      Assert (Total = 525, "applicable fixture total changed");
      Assert (Replayed + Skipped = Total, "range replay accounting");
      Families_Tally := (Total, Replayed, Skipped, True);
      Report ("tests/fixtures/families.tsv", Families_Tally);
   end Ensure_Families;

   procedure Replay (T : in out Test_Case'Class) is
   begin
      Assert (T in Range_Case, "range replay case");
      Ensure_Families;
      Assert (Families_Tally.Total = 525, "families total");
   end Replay;

   procedure Boundaries (T : in out Test_Case'Class) is
      Start : Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      V : Int.Optional_U64;
   begin
      Assert (T in Range_Case, "range boundary case");
      V := Nth_Ramanujan_Prime_Approx (200_000_000_000_000_000);
      Assert (V.Defined and then V.Value > 0, "raised approximation bound");
      Report_Budget ("approximation", Test_Timing.Wall_Seconds (Start));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "approximation budget");
      Start := Test_Timing.Start_Watch;
      --  The candidate 2**31 endpoint exceeded 5 seconds on the checked
      --  worker, so retain the old contract and use fixture index 1_000_000.
      --  This is the largest exact fixture index and serves as the
      --  deterministic under-five-second witness; no giant oracle table.
      --  The test does not assert this design budget.
      V := Nth_Semiprime (1_000_000);
      Assert (V.Defined and then V.Value = 5_109_839,
              "budgeted exact semiprime witness");
      Report_Budget ("semiprime", Test_Timing.Wall_Seconds (Start));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "semiprime budget");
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
                       ("above Integer_Complexity_Limit (memory budget)");
                  else
                     Assert (Image (Combinat.Integer_Complexity (N))
                             = C.Result,
                             Path & ":" & Image (U64 (C.Line_Number))
                             & " integer_complexity");
                  end if;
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
   procedure Ensure_Combinat is
      Comb_Total, Comb_Done, Comb_Skip : Natural;
      Arith_Total, Arith_Done, Arith_Skip : Natural;
   begin
      if Combinat_Tally.Done then
         return;
      end if;
      Replay_Combinat_Rows
        ("tests/fixtures/combinat.tsv", Load ("combinat"),
         Comb_Total, Comb_Done, Comb_Skip);
      Replay_Combinat_Rows
        ("tests/fixtures/arith.tsv", Load ("arith"),
         Arith_Total, Arith_Done, Arith_Skip);
      --  Applicable row counts of the fixtures in this revision:
      --  combinat.tsv holds 334 integer_complexity, 468
      --  is_congruent_number and 206 hclassno rows; arith.tsv holds 74
      --  hclassno rows. Every hclassno row is replayed.
      Assert (Comb_Total = 1008, "combinat applicable total changed");
      Assert (Arith_Total = 74, "arith applicable total changed");
      Assert (Comb_Done + Comb_Skip = Comb_Total, "combinat accounting");
      Assert (Arith_Done + Arith_Skip = Arith_Total, "arith accounting");
      Assert (Arith_Skip = 0, "no hclassno row may be skipped");
      Combinat_Tally := (Comb_Total, Comb_Done, Comb_Skip, True);
      Arith_Tally := (Arith_Total, Arith_Done, Arith_Skip, True);
      Report ("tests/fixtures/combinat.tsv", Combinat_Tally);
      Report ("tests/fixtures/arith.tsv", Arith_Tally);
   end Ensure_Combinat;

   procedure Replay_Combinat (T : in out Test_Case'Class) is
   begin
      Assert (T in Combinat_Case, "combinatorial replay case");
      Ensure_Combinat;
   end Replay_Combinat;
   procedure Combinat_Boundaries (T : in out Test_Case'Class) is
      Start : Test_Timing.Stopwatch := Test_Timing.Start_Watch;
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
      Start := Test_Timing.Start_Watch;
      R := Combinat.Hclassno_Wide (2 ** 36);
      Report_Budget ("wide class number", Test_Timing.Wall_Seconds (Start));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "wide class number budget");
      Old := Combinat.Hclassno (2 ** 36);
      Assert (R.Defined and then Old.Defined
              and then R.Value = Int.I128 (Old.Value),
              "wide result agrees with the unsigned result");
      Assert (R.Value > 0 and then R.Value <= Int.I128 (U64'Last),
              "result fits U64");
   end Combinat_Boundaries;
   --  Rows of rational.tsv for Farey, Farey_Len, Next_Farey and Farey_Rank.
   --  Every row is replayed or counted as a named skip.
   function Split (S : String; Slash : Natural) return String is
     (S (S'First .. Slash - 1));

   procedure Ensure_Rational is
      Cases : constant Case_Vectors.Vector := Load ("rational");
      Path : constant String := "tests/fixtures/rational.tsv";
      A : array (1 .. 4) of Int.I128;
      Count : Natural;
      Actual : Unbounded_String;
      Skip_Reason : Unbounded_String;
      Total, Replayed, Skipped : Natural := 0;

      procedure Append (F : Rational.Fraction) is
      begin
         if Length (Actual) > 0 then
            Append (Actual, " ");
         end if;
         Append (Actual, Image (F.Num) & " " & Image (Int.I128 (F.Den)));
      end Append;
   begin
      if Rational_Tally.Done then
         return;
      end if;
      for C of Cases loop
         declare
            Func : constant String := To_String (C.Func);
         begin
            if Func = "farey" or else Func = "farey_len"
              or else Func = "next_farey" or else Func = "farey_rank"
            then
               Total := Total + 1;
               Skip_Reason := Null_Unbounded_String;
               Actual := Null_Unbounded_String;
               A := [others => 0];
               Count := 0;
               --  Arguments: integers, and fractions p/q count as two.
               for Arg of C.Args loop
                  declare
                     S : constant String := To_String (Arg);
                     Slash : constant Natural :=
                       Ada.Strings.Fixed.Index (S, "/");
                  begin
                     if Slash > 0 then
                        A (Count + 1) := Int.I128'Value (Split (S, Slash));
                        A (Count + 2) :=
                          Int.I128'Value (S (Slash + 1 .. S'Last));
                        Count := Count + 2;
                     else
                        A (Count + 1) := Int.I128'Value (S);
                        Count := Count + 1;
                     end if;
                  end;
               end loop;
               if Func = "next_farey" and then A (3) > 0
                 and then A (2) < A (3)
                 and then A (3) / Int.I128 (Int.Gcd (U64 (A (2)), U64 (A (3))))
                          > A (1)
               then
                  Skip_Reason := To_Unbounded_String
                    ("Perl fallback accepts a fraction outside F_N; "
                     & "C next_farey returns false for a reduced "
                     & "denominator above n");
               end if;
               if Length (Skip_Reason) = 0 then
                  begin
                     if Func = "farey" and then Count = 2
                       and then A (1) > Int.I128 (Rational.Farey_Tested_Order)
                     then
                        --  Orders above the array limit: member K by rank.
                        declare
                           Len : constant Int.Optional_U64 :=
                             Rational.Farey_Len (U64 (A (1)));
                        begin
                           if A (2) < 0 or else not Len.Defined
                             or else A (2) >= Int.I128 (Len.Value)
                           then
                              Actual := To_Unbounded_String ("undef");
                           else
                              Append (Rational.Farey_Nth
                                (U64 (A (1)), U64 (A (2))));
                           end if;
                        end;
                     elsif Func = "farey" then
                        declare
                           Values : constant Rational.Fraction_Array :=
                             Rational.Farey (Positive (A (1)));
                        begin
                           if Count = 1 then
                              for V of Values loop
                                 Append (V);
                              end loop;
                           elsif A (2) < 0
                             or else A (2) >= Int.I128 (Values'Length)
                           then
                              Actual := To_Unbounded_String ("undef");
                           else
                              Append (Values (Positive (A (2) + 1)));
                           end if;
                        end;
                     elsif Func = "farey_len" then
                        declare
                           R : constant Int.Optional_U64 :=
                             Rational.Farey_Len (U64 (A (1)));
                        begin
                           Actual := To_Unbounded_String (Image (R));
                        end;
                     elsif Func = "farey_rank" then
                        Actual := To_Unbounded_String
                          (Image (Rational.Farey_Rank
                             (U64 (A (1)), U64 (A (2)), U64 (A (3)))));
                     else
                        declare
                           F : constant Rational.Fraction :=
                             Rational.Next_Farey
                               (U64 (A (1)), U64 (A (2)), U64 (A (3)));
                        begin
                           if F.Defined then
                              Append (F);
                           else
                              Actual := To_Unbounded_String ("undef");
                           end if;
                        end;
                     end if;
                  exception
                     when Constraint_Error | Ada.Assertions.Assertion_Error =>
                        Actual := To_Unbounded_String ("ERROR");
                  end;
                  Assert (Actual = C.Result,
                          Path & ":" & Image (U64 (C.Line_Number)) & " "
                          & Func & " expected " & To_String (C.Result)
                          & " got " & To_String (Actual));
                  Replayed := Replayed + 1;
               else
                  Skipped := Skipped + 1;
                  Ada.Text_IO.Put_Line
                    ("skip " & Path & ":" & Image (U64 (C.Line_Number)) & " "
                     & Func & " " & To_String (Skip_Reason));
               end if;
            end if;
         end;
      end loop;
      Assert (Total = 931, "rational applicable total changed");
      Assert (Replayed + Skipped = Total, "rational accounting");
      Rational_Tally := (Total, Replayed, Skipped, True);
      Report (Path, Rational_Tally);
   end Ensure_Rational;

   procedure Replay_Rational (T : in out Test_Case'Class) is
   begin
      Assert (T in Rational_Case, "rational replay case");
      Ensure_Rational;
   end Replay_Rational;

   --  Boundaries of the Farey family. Rank: the C method needs a
   --  count workspace of n + 1 words and about 0.2 microseconds per unit
   --  of n; 20_000_000 is the largest order inside the 5 second budget.
   --  The test does not assert this design budget.
   procedure Rational_Boundaries (T : in out Test_Case'Class) is
      Start : Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Top : constant U64 := 2 ** 32 - 1;
      Len : Int.Optional_U64;
      F : Rational.Fraction;
   begin
      Assert (T in Rational_Case, "rational boundary case");
      --  Farey_Rank at its largest order equals the summatory totient:
      --  rank (n, 1, 1) + 1 = farey_length (n) from an independent route.
      Len := Rational.Farey_Len (Rational.Rank_Limit);
      Assert (Len.Defined, "farey length at the rank limit");
      Assert (Rational.Farey_Rank (Natural'(Rational.Rank_Limit), 1, 1) + 1
              = Len.Value, "rank at the rank limit");
      Report_Budget ("rank", Test_Timing.Wall_Seconds (Start));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "rank budget");
      --  Farey at its largest order: the array has Farey_Len members, runs
      --  from 0/1 to 1/1, and stays inside 2 GB.
      Start := Test_Timing.Start_Watch;
      Len := Rational.Farey_Len (Rational.Farey_Tested_Order);
      declare
         Values : constant Rational.Fraction_Array :=
           Rational.Farey (Rational.Farey_Tested_Order);
      begin
         Assert (Len.Defined and then U64 (Values'Length) = Len.Value,
                 "farey array length");
         Assert (Values (Values'First) = (0, 1, True)
                 and then Values (Values'Last) = (1, 1, True),
                 "farey ends");
         Assert (Values (Values'First + 1)
                 = (1, U64 (Rational.Farey_Tested_Order), True),
                 "first positive member");
      end;
      Report_Budget ("farey", Test_Timing.Wall_Seconds (Start));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "farey budget");
      --  Next_Farey at the C bound uint32_t: neighbours of 0 and 1.
      F := Rational.Next_Farey (Top, 0, 1);
      Assert (F = (1, Top, True), "successor of 0 at 2**32-1");
      F := Rational.Next_Farey (Top, 1, Top);
      Assert (F = (1, Top - 1, True), "successor of 1/n at 2**32-1");
      F := Rational.Next_Farey (Top, Top - 1, Top);
      Assert (F = (1, 1, True), "successor of (n-1)/n at 2**32-1");
      Assert (not Rational.Next_Farey (Top, 1, 1).Defined,
              "no successor of one");
   end Rational_Boundaries;

   --  The aggregate of all four fixtures: one line for the whole suite.
   procedure Reconcile (X : Tally) is
   begin
      Assert (X.Done and then X.Replayed + X.Skipped = X.Total,
              "fixture total reconciles");
   end Reconcile;

   procedure Replay_Total (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Replayed, Skipped : Natural;
   begin
      Assert (T in Total_Case, "aggregate replay case");
      Ensure_Families;
      Ensure_Combinat;
      Ensure_Rational;
      Reconcile (Families_Tally);
      Reconcile (Combinat_Tally);
      Reconcile (Arith_Tally);
      Reconcile (Rational_Tally);
      Replayed := Families_Tally.Replayed + Combinat_Tally.Replayed
        + Arith_Tally.Replayed + Rational_Tally.Replayed;
      Skipped := Families_Tally.Skipped + Combinat_Tally.Skipped
        + Arith_Tally.Skipped + Rational_Tally.Skipped;
      Ada.Text_IO.Put_Line
        ("replay compat_ranges replayed=" & Image (U64 (Replayed))
         & " skipped=" & Image (U64 (Skipped)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "range replay budget");
   end Replay_Total;

   overriding function Name (T : Rational_Case)
     return AUnit.Message_String is (AUnit.Format (T.Label));
   overriding procedure Register_Tests (T : in out Rational_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Rational'Access, "farey replay");
      Registration.Register_Routine
        (T, Rational_Boundaries'Access, "farey boundaries");
   end Register_Tests;
   overriding function Name (T : Total_Case)
     return AUnit.Message_String is (AUnit.Format (T.Label));
   overriding procedure Register_Tests (T : in out Total_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Total'Access, "complete replay");
   end Register_Tests;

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
      Result.Add_Test (Rational_Access'(new Rational_Case));
      Result.Add_Test (Total_Access'(new Total_Case));
      return Result;
   end Suite;
end Compat_Ranges;
