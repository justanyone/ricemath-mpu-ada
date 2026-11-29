with Ada.Assertions;
with Ada.Containers;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Families;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Families is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type Math_Prime_Util.Vec.Int_Vectors.Vector;
   use type AUnit.Message_String;
   package Fm renames Math_Prime_Util.Big.Families;
   --  Data rows of bigint_families.tsv, all replayed, none skipped.
   Expected_Rows : constant := 30;
   type Families_Case is new Test_Case with null record;
   overriding function Name (T : Families_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Families_Case);

   --  Space separated list; MPU gives undef for an empty list.
   function Join (Items : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (Items.Element (I)));
      end loop;
      return (if Length (Text) = 0 then "undef" else To_String (Text));
   end Join;

   --  The printed lines of Print_Primes as one list of words.
   function Words (Output : String) return Int_Vector is
      Result : Int_Vector;
      First : Positive := Output'First;
   begin
      for I in Output'Range loop
         if Output (I) = ASCII.LF then
            Result.Append (Value (Output (First .. I - 1)));
            First := I + 1;
         end if;
      end loop;
      Assert (First = Output'Last + 1, "every printed line ends with a line");
      return Result;
   end Words;

   function Optional_Or_Undef (X : Optional_Big) return String is
     (if X.Defined then Image (X.Value) else "undef");

   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      Empty_Cluster : Int_Vector;
   begin
      if F = "primes" then
         return Join (Fm.Primes (A, Big_Arg (C, 2)));
      elsif F = "twin_primes" then
         return Join (Fm.Twin_Primes (A, Big_Arg (C, 2)));
      elsif F = "prime_powers" then
         return Join (Fm.Prime_Powers (A, Big_Arg (C, 2)));
      elsif F = "semi_primes" then
         return Join (Fm.Semi_Primes (A, Big_Arg (C, 2)));
      elsif F = "almost_primes" then
         return Join (Fm.Almost_Primes (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "omega_primes" then
         return Join (Fm.Omega_Primes (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "next_perfect_power" then
         return Image (Fm.Next_Perfect_Power (A));
      elsif F = "prev_perfect_power" then
         return Image (Fm.Prev_Perfect_Power (A));
      elsif F = "next_prime_power" then
         return Image (Fm.Next_Prime_Power (A));
      elsif F = "prev_prime_power" then
         return Optional_Or_Undef (Fm.Prev_Prime_Power (A));
      elsif F = "next_chen_prime" then
         return Image (Fm.Next_Chen_Prime (A));
      elsif F = "minimal_goldbach_pair" then
         return Optional_Or_Undef (Fm.Minimal_Goldbach_Pair (A));
      elsif F = "sieve_range" then
         --  The fixture holds the end of the interval, the width follows.
         return Join (Fm.Sieve_Range
                        (A, Big_Arg (C, 2) - A + 1, Big_Arg (C, 3)));
      elsif F = "sieve_prime_cluster" then
         Empty_Cluster.Append (Big_Arg (C, 3));
         return Join (Fm.Sieve_Prime_Cluster
                        (A, Big_Arg (C, 2), Empty_Cluster));
      elsif F = "print_primes" then
         return Join (Words (Fm.Print_Primes_Text (A, Big_Arg (C, 2))));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;

   --  No fixture row is skipped: every one of the 30 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_families");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named families replay");
      for C of Rows loop
         Check_Row ("bigint_families.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_families.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_families", Replayed, Skipped, Expected_Rows);
   end Replay;

   --  Values outside the fixtures: small intervals, signs, output, errors.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      function Make (Text : String) return Int_Vector is
         Result : Int_Vector;
         First : Positive := Text'First;
      begin
         for I in Text'Range loop
            if Text (I) = ' ' then
               Result.Append (V (Text (First .. I - 1)));
               First := I + 1;
            end if;
         end loop;
         if First <= Text'Last then
            Result.Append (V (Text (First .. Text'Last)));
         end if;
         return Result;
      end Make;
      function Is_List (Got : Int_Vector; Text : String) return Boolean is
        (Got = Make (Text));
      function Opt (X : Optional_Big) return String renames Optional_Or_Undef;
      --  A bad cluster must fail the precondition of the sieve.
      function Fails_Cluster (Text : String) return Boolean is
      begin
         return Fm.Sieve_Prime_Cluster
                  (V ("1"), V ("100"), Make (Text)).Is_Empty
           and then False;
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            return True;
      end Fails_Cluster;
      File : Ada.Text_IO.File_Type;
      No_Primes : Int_Vector;
   begin
      Assert (T.Name /= null, "named families edges");
      --  Primes and twin primes of short intervals, with reversed bounds.
      Assert (Is_List (Fm.Primes (V ("0"), V ("30")),
                       "2 3 5 7 11 13 17 19 23 29"), "primes to 30");
      Assert (Fm.Primes (V ("10"), V ("5")).Is_Empty, "reversed bounds");
      Assert (Fm.Primes (V ("100")).Length = 25, "25 primes below 100");
      Assert (Is_List (Fm.Primes (V ("2"), V ("2")), "2"), "the prime two");
      Assert (Is_List (Fm.Twin_Primes (V ("1"), V ("100")),
                       "3 5 11 17 29 41 59 71"), "twin primes to 100");
      Assert (Fm.Twin_Primes (V ("100")).Length = 8, "single bound twins");
      --  Prime powers by walking, and by the powers when the span is wide.
      Assert (Is_List (Fm.Prime_Powers (V ("1"), V ("30")),
                       "2 3 4 5 7 8 9 11 13 16 17 19 23 25 27 29"),
              "prime powers to 30");
      Assert (Fm.Prime_Powers (V ("100")).Length = 35, "35 below 100");
      Assert (Is_List (Fm.Prime_Powers (V ("95"), V ("100")),
                       "97"), "short span walks the numbers");
      --  Semiprimes, almost primes and omega primes.
      Assert (Is_List (Fm.Semi_Primes (V ("1"), V ("30")),
                       "4 6 9 10 14 15 21 22 25 26"), "semiprimes to 30");
      Assert (Is_List (Fm.Almost_Primes (V ("3"), V ("1"), V ("30")),
                       "8 12 18 20 27 28 30"), "three prime factors");
      Assert (Is_List (Fm.Almost_Primes (V ("0"), V ("30")), "1"), "k = 0");
      Assert (Fm.Almost_Primes (V ("0"), V ("2"), V ("30")).Is_Empty,
              "k = 0 above one");
      Assert (Fm.Almost_Primes (V ("1"), V ("30")).Length = 10, "k = 1");
      Assert (Fm.Almost_Primes (V ("100"), V ("1000")).Is_Empty, "k big");
      Assert (Is_List (Fm.Omega_Primes (V ("2"), V ("1"), V ("30")),
                       "6 10 12 14 15 18 20 21 22 24 26 28"),
              "two distinct primes");
      Assert (Is_List (Fm.Omega_Primes (V ("3"), V ("50")), "30 42"),
              "three distinct primes");
      Assert (Is_List (Fm.Omega_Primes (V ("0"), V ("30")), "1"), "k = 0");
      Assert (Fm.Omega_Primes (V ("1"), V ("30")).Length = 16, "k = 1");
      Assert (Fm.Omega_Primes (V ("100"), V ("1000")).Is_Empty, "k big");
      --  The interval sieve at each depth, with the small numbers.
      Assert (Is_List (Fm.Sieve_Range (V ("0"), V ("10"), V ("0")),
                       "2 3 4 5 6 7 8 9"), "depth 0");
      Assert (Is_List (Fm.Sieve_Range (V ("0"), V ("10"), V ("2")),
                       "2 3 5 7 9"), "depth 2");
      Assert (Is_List (Fm.Sieve_Range (V ("0"), V ("10"), V ("3")),
                       "2 3 5 7"), "depth 3");
      Assert (Is_List (Fm.Sieve_Range (V ("0"), V ("30"), V ("7")),
                       "2 3 5 7 11 13 17 19 23 29"), "depth 7");
      Assert (Is_List (Fm.Sieve_Range (V ("100"), V ("10"), V ("7")),
                       "1 3 7 9"), "offsets from 100");
      Assert (Is_List (Fm.Sieve_Range (V ("3"), V ("1"), V ("9")), "0"),
              "one number, three");
      Assert (Fm.Sieve_Range (V ("100"), V ("0"), V ("7")).Is_Empty,
              "width zero");
      --  Cluster sieve: triplets, leading zero, empty cluster.
      Assert (Is_List (Fm.Sieve_Prime_Cluster
                         (V ("1"), V ("100"), Make ("2 6")),
                       "5 11 17 41"), "p, p+2, p+6");
      Assert (Is_List (Fm.Sieve_Prime_Cluster
                         (V ("1"), V ("100"), Make ("0 2 6")),
                       "5 11 17 41"), "leading zero");
      Assert (Fm.Sieve_Prime_Cluster (V ("1"), V ("100"), No_Primes).Length
                = 25, "empty cluster gives the primes");
      Assert (Fails_Cluster ("3"), "odd offset");
      Assert (Fails_Cluster ("4 2"), "offsets must increase");
      Assert (Fails_Cluster ("-2"), "negative offset");
      --  Neighbouring perfect powers, both signs.
      Assert (Fm.Next_Perfect_Power (V ("0")) = 1, "next after 0");
      Assert (Fm.Next_Perfect_Power (V ("1")) = 4, "next after 1");
      Assert (Fm.Next_Perfect_Power (V ("8")) = 9, "next after 8");
      Assert (Fm.Next_Perfect_Power (V ("15")) = 16, "next after 15");
      Assert (Fm.Next_Perfect_Power (V ("-1")) = 0, "next after -1");
      Assert (Fm.Next_Perfect_Power (V ("-3")) = -1, "next after -3");
      Assert (Fm.Next_Perfect_Power (V ("-9")) = -8, "next after -9");
      Assert (Fm.Prev_Perfect_Power (V ("0")) = -1, "prev of 0");
      Assert (Fm.Prev_Perfect_Power (V ("1")) = 0, "prev of 1");
      Assert (Fm.Prev_Perfect_Power (V ("4")) = 1, "prev of 4");
      Assert (Fm.Prev_Perfect_Power (V ("9")) = 8, "prev of 9");
      Assert (Fm.Prev_Perfect_Power (V ("16")) = 9, "prev of 16");
      Assert (Fm.Prev_Perfect_Power (V ("-1")) = -8, "prev of -1");
      Assert (Fm.Prev_Perfect_Power (V ("-8")) = -27, "prev of -8");
      --  Neighbouring prime powers.
      Assert (Fm.Next_Prime_Power (V ("0")) = 2, "next after 0");
      Assert (Fm.Next_Prime_Power (V ("1")) = 2, "next after 1");
      Assert (Fm.Next_Prime_Power (V ("8")) = 9, "next after 8");
      Assert (Fm.Next_Prime_Power (V ("-8")) = 9, "magnitude 8");
      Assert (Fm.Next_Prime_Power (V ("13")) = 16, "next after 13");
      Assert (Opt (Fm.Prev_Prime_Power (V ("2"))) = "undef", "none below 2");
      Assert (Opt (Fm.Prev_Prime_Power (V ("3"))) = "2", "below 3");
      Assert (Opt (Fm.Prev_Prime_Power (V ("9"))) = "8", "below 9");
      Assert (Opt (Fm.Prev_Prime_Power (V ("-17"))) = "16", "magnitude 17");
      --  Chen primes and Goldbach pairs.
      Assert (Fm.Next_Chen_Prime (V ("0")) = 2, "first Chen prime");
      Assert (Fm.Next_Chen_Prime (V ("13")) = 17, "after 13");
      Assert (Fm.Next_Chen_Prime (V ("47")) = 53, "after 47");
      Assert (Fm.Next_Chen_Prime (V ("89")) = 101, "after 89");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("3"))) = "undef", "3");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("4"))) = "2", "4");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("6"))) = "3", "6");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("7"))) = "2", "7");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("11"))) = "undef", "11");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("98"))) = "19", "98");
      Assert (Opt (Fm.Minimal_Goldbach_Pair (V ("100"))) = "3", "100");
      --  Printing: string output, Text_IO output and reversed bounds.
      Assert (Fm.Print_Primes_Text (V ("0"), V ("12"))
                = "2" & ASCII.LF & "3" & ASCII.LF & "5" & ASCII.LF
                  & "7" & ASCII.LF & "11" & ASCII.LF, "string output");
      Assert (Fm.Print_Primes_Text (V ("12"), V ("0"))'Length = 0,
              "reversed bounds print nothing");
      Ada.Text_IO.Create (File, Ada.Text_IO.Out_File);
      Fm.Print_Primes (V ("10"), V ("30"), File);
      Fm.Print_Primes (V ("10"), File);
      Ada.Text_IO.Reset (File, Ada.Text_IO.In_File);
      declare
         Expected : constant array (1 .. 10) of Natural :=
           [11, 13, 17, 19, 23, 29, 2, 3, 5, 7];
      begin
         for E of Expected loop
            Assert (Ada.Strings.Fixed.Trim
                      (Ada.Text_IO.Get_Line (File), Ada.Strings.Both)
                    = Ada.Strings.Fixed.Trim (E'Image, Ada.Strings.Both),
                    "Text_IO output line");
         end loop;
         Assert (Ada.Text_IO.End_Of_File (File), "no further line");
      end;
      Ada.Text_IO.Close (File);
      --  Errors: a negative bound fails the precondition.
      declare
         Failed : Boolean := False;
      begin
         begin
            Failed := Fm.Primes (V ("-1"), V ("5")).Is_Empty and then False;
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Failed := True;
         end;
         Assert (Failed, "a negative bound is an error");
      end;
   end Edges;

   overriding function Name (T : Families_Case) return AUnit.Message_String
   is (AUnit.Format ("Big families"));

   overriding procedure Register_Tests (T : in out Families_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Families_Case));
      return Result;
   end Suite;
end Compat_Big_Families;
