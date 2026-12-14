with Ada.Assertions;
with Ada.Strings;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Family_Counts;
with Math_Prime_Util.Big.Functions;
with Math_Prime_Util.Big.Predicates;
with Test_Timing;
package body Compat_Big_Family_Counts is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Fc renames Math_Prime_Util.Big.Family_Counts;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Ar renames Math_Prime_Util.Big.Arith;
   --  Data rows of bigint_family_counts.tsv (the file holds 139 rows and
   --  two comment lines), all replayed, none skipped: every row has a
   --  supported algorithm, and the correct semiprime_count row (upstream
   --  finding 20) is asserted as the fixture states it.
   Expected_Rows : constant := 139;
   type Family_Case is new Test_Case with null record;
   overriding function Name (T : Family_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Family_Case);
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "perfect_power_count" then
         return Image (Fc.Perfect_Power_Count (A));
      elsif F = "powerfree_count" then
         return Image (Fc.Powerfree_Count (A, Big_Arg (C, 2)));
      elsif F = "powerfree_sum" then
         return Image (Fc.Powerfree_Sum (A, Big_Arg (C, 2)));
      elsif F = "powerfree_part_sum" then
         return Image (Fc.Powerfree_Part_Sum (A, Big_Arg (C, 2)));
      elsif F = "legendre_phi" then
         return Image (Fc.Legendre_Phi (A, Big_Arg (C, 2)));
      elsif F = "smooth_count" then
         return Image (Fc.Smooth_Count (A, Big_Arg (C, 2)));
      elsif F = "rough_count" then
         return Image (Fc.Rough_Count (A, Big_Arg (C, 2)));
      elsif F = "nth_perfect_power" then
         return Optional_Image (Fc.Nth_Perfect_Power (A));
      elsif F = "nth_powerfree" then
         return Optional_Image (Fc.Nth_Powerfree (A, Big_Arg (C, 2)));
      elsif F = "prime_count" then
         return Image (Fc.Prime_Count (A, Big_Arg (C, 2)));
      elsif F = "twin_prime_count" then
         return Image (Fc.Twin_Prime_Count (A, Big_Arg (C, 2)));
      elsif F = "semiprime_count" then
         return Image (Fc.Semiprime_Count (A, Big_Arg (C, 2)));
      elsif F = "sum_primes" then
         return Image (Fc.Sum_Primes (A, Big_Arg (C, 2)));
      elsif F = "prime_power_count" then
         return Image (Fc.Prime_Power_Count (A, Big_Arg (C, 2)));
      elsif F = "sumtotient" then
         return Image (Fc.Sumtotient (A, Big_Arg (C, 2)));
      elsif F = "mertens" then
         return Image (Fc.Mertens (A, Big_Arg (C, 2)));
      elsif F = "sumliouville" then
         return Image (Fc.Sumliouville (A, Big_Arg (C, 2)));
      elsif F = "almost_prime_count" then
         return Image (Fc.Almost_Prime_Count
                         (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "omega_prime_count" then
         return Image (Fc.Omega_Prime_Count
                         (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "powerful_count" then
         return Image (Fc.Powerful_Count
                         (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      elsif F = "sumpowerful" then
         return Image (Fc.Sumpowerful (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 139 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_family_counts");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named family counts replay");
      for C of Rows loop
         Check_Row ("bigint_family_counts.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_family_counts.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_family_counts", Replayed, Skipped, Expected_Rows);
   end Replay;
   function V (Text : String) return BI.Big_Integer renames Value;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean is
   begin
      return Call.all;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return True;
   end Raises_Contract;
   --  Brute force over 1 .. N with the predicates, for small ranges.
   function Brute_Powerfree (N : Natural; K : Natural) return Natural;
   function Brute_Powerfree (N : Natural; K : Natural) return Natural is
      Total : Natural := 0;
   begin
      for I in 1 .. N loop
         if Pd.Is_Powerfree (BI.To_Big_Integer (I), BI.To_Big_Integer (K))
         then
            Total := Total + 1;
         end if;
      end loop;
      return Total;
   end Brute_Powerfree;
   function Brute_Powerfree_Sum (N : Natural; K : Natural) return Natural;
   function Brute_Powerfree_Sum (N : Natural; K : Natural) return Natural is
      Total : Natural := 0;
   begin
      for I in 1 .. N loop
         if Pd.Is_Powerfree (BI.To_Big_Integer (I), BI.To_Big_Integer (K))
         then
            Total := Total + I;
         end if;
      end loop;
      return Total;
   end Brute_Powerfree_Sum;
   function Brute_Part_Sum (N : Natural; K : Natural) return Natural;
   function Brute_Part_Sum (N : Natural; K : Natural) return Natural is
      Total : BI.Big_Integer := 0;
   begin
      for I in 1 .. N loop
         Total := Total
           + Math_Prime_Util.Big.Functions.Powerfree_Part
               (BI.To_Big_Integer (I), BI.To_Big_Integer (K));
      end loop;
      return Natural (BI.To_Integer (Total));
   end Brute_Part_Sum;
   function Brute_Perfect_Powers (N : Natural) return Natural;
   function Brute_Perfect_Powers (N : Natural) return Natural is
      Total : Natural := 0;
   begin
      for I in 1 .. N loop
         if Pd.Is_Perfect_Power (BI.To_Big_Integer (I)) then
            Total := Total + 1;
         end if;
      end loop;
      return Total;
   end Brute_Perfect_Powers;
   --  Integers through N of the form 2**a * 3**b, summed by powers of 3.
   function Three_Smooth (N : BI.Big_Integer) return BI.Big_Integer;
   function Three_Smooth (N : BI.Big_Integer) return BI.Big_Integer is
      Q : BI.Big_Integer := N;
      Total : BI.Big_Integer := 0;
   begin
      while Q >= 1 loop
         Total := Total + BI.To_Big_Integer (Ar.Logint (Q, 2) + 1);
         Q := Q / 3;
      end loop;
      return Total;
   end Three_Smooth;
   --  Compare the native path with the predicates on small ranges.
   procedure Cross_Checks (T : in out Test_Case'Class);
   procedure Cross_Checks (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Nth : Natural := 0;
   begin
      Assert (T.Name /= null, "named family counts cross checks");
      for K in 2 .. 4 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
         begin
            for N in 1 .. 60 loop
               Assert (Fc.Powerfree_Count (BI.To_Big_Integer (N), Kb)
                       = BI.To_Big_Integer (Brute_Powerfree (N, K)),
                       "powerfree_count equals the walk");
               Assert (Fc.Powerfree_Sum (BI.To_Big_Integer (N), Kb)
                       = BI.To_Big_Integer (Brute_Powerfree_Sum (N, K)),
                       "powerfree_sum equals the walk");
               Assert (Fc.Powerfree_Part_Sum (BI.To_Big_Integer (N), Kb)
                       = BI.To_Big_Integer (Brute_Part_Sum (N, K)),
                       "powerfree_part_sum equals the walk");
            end loop;
            --  The index of every K-free value is found back.
            Nth := 0;
            for N in 1 .. 60 loop
               if Pd.Is_Powerfree (BI.To_Big_Integer (N), Kb) then
                  Nth := Nth + 1;
                  Assert (Fc.Nth_Powerfree (BI.To_Big_Integer (Nth), Kb).Value
                          = BI.To_Big_Integer (N),
                          "nth_powerfree finds the K-free value");
               end if;
            end loop;
         end;
      end loop;
      for N in 1 .. 200 loop
         Assert (Fc.Perfect_Power_Count (BI.To_Big_Integer (N))
                 = BI.To_Big_Integer (Brute_Perfect_Powers (N)),
                 "perfect_power_count equals the walk");
      end loop;
      for N in 2 .. 60 loop
         Assert (Fc.Perfect_Power_Count
                   (BI.To_Big_Integer (N + 1), BI.To_Big_Integer (N + 40))
                 = BI.To_Big_Integer
                     (Brute_Perfect_Powers (N + 40)
                      - Brute_Perfect_Powers (N)),
                 "perfect_power_count range equals the walk");
         Assert (Fc.Nth_Perfect_Power (BI.To_Big_Integer (N)).Value
                 > Fc.Nth_Perfect_Power (BI.To_Big_Integer (N - 1)).Value,
                 "nth_perfect_power increases");
      end loop;
      Ada.Text_IO.Put_Line
        ("timing cross checks seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the cross checks stay under one minute");
   end Cross_Checks;
   procedure Edges (T : in out Test_Case'Class);
   procedure Edges (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      Two_70 : constant BI.Big_Integer := V ("1180591620717411303424");
      Over : constant BI.Big_Integer := Two_64 + 100_000;
      function Wide_Count return Boolean is
        (Fc.Prime_Count (Two_64, Over) < 0);
      function Wide_Single return Boolean is
        (Fc.Mertens (Over) < 0);
      function Deep_Phi return Boolean is
        (Fc.Legendre_Phi (Two_64, V ("17")) < 0);
      function Deep_Smooth return Boolean is
        (Fc.Smooth_Count (Two_70, V ("48")) < 0);
      function Deep_Rough return Boolean is
        (Fc.Rough_Count (Two_70, V ("60")) < 0);
      function Deep_Root return Boolean is
        (Fc.Powerfree_Count (Two_70, V ("2")) < 0);
      function Huge_Log_Contract return Boolean is
        (Fc.Powerfree_Count (V ("2") ** 4_096, V ("5000"))
         = V ("2") ** 4_096);
      function Negative return Boolean is
        (Fc.Sum_Primes (V ("-1"), V ("5")) < 0);
      function Huge_Exponent return Boolean is
        (Fc.Powerfree_Sum (Two_70, V ("4294967296")) < 0);
      function Count (Low, High : String) return BI.Big_Integer is
        (Fc.Prime_Count (V (Low), V (High)));
   begin
      Assert (T.Name /= null, "named family counts edges");
      --  Undefined results.
      Assert (not Fc.Nth_Perfect_Power (V ("0")).Defined,
              "nth_perfect_power 0 undefined");
      Assert (not Fc.Nth_Powerfree (V ("0"), V ("2")).Defined,
              "nth_powerfree 0 undefined");
      Assert (not Fc.Nth_Powerfree (V ("5"), V ("1")).Defined,
              "nth_powerfree with k=1 undefined");
      Assert (not Fc.Nth_Powerfree (Two_70, V ("0")).Defined,
              "nth_powerfree with k=0 undefined");
      --  Contract failures.
      Assert (Raises_Contract (Wide_Count'Access), "wide range fails");
      Assert (Raises_Contract (Wide_Single'Access), "wide prefix fails");
      Assert (Raises_Contract (Deep_Phi'Access), "17 primes above U64 fail");
      Assert (Raises_Contract (Deep_Smooth'Access), "smooth bound fails");
      Assert (Raises_Contract (Deep_Rough'Access), "rough bound fails");
      Assert (Raises_Contract (Deep_Root'Access), "huge root fails");
      Assert (Huge_Log_Contract,
              "powerfree count contract handles a 4096-bit input");
      Assert (Raises_Contract (Negative'Access), "negative low fails");
      Assert (Raises_Contract (Huge_Exponent'Access), "k above 32 bits fails");
      --  Empty and tiny ranges.
      Assert (Count ("10", "5") = 0, "reversed range is empty");
      Assert (Count ("0", "1") = 0, "no prime through one");
      Assert (Count ("2", "2") = 1, "two is prime");
      Assert (Count ("0", "100") = 25, "primes through 100");
      Assert (Fc.Prime_Count (V ("100")) = 25, "single argument form");
      Assert (Fc.Twin_Prime_Count (V ("100")) = 8, "twin primes through 100");
      Assert (Fc.Semiprime_Count (V ("100")) = 34, "semiprimes through 100");
      Assert (Fc.Sum_Primes (V ("100")) = 1060, "sum of primes through 100");
      Assert (Fc.Prime_Power_Count (V ("100")) = 35, "prime powers to 100");
      Assert (Fc.Mertens (V ("100")) = 1, "mertens 100");
      Assert (Fc.Sumliouville (V ("100")) = -2, "sumliouville 100");
      Assert (Fc.Sumtotient (V ("100")) = 3044, "sumtotient 100");
      Assert (Fc.Almost_Prime_Count (V ("2"), V ("100")) = 34,
              "almost primes with two factors");
      Assert (Fc.Omega_Prime_Count (V ("1"), V ("100")) = 35,
              "one distinct prime factor equals the prime powers");
      Assert (Fc.Powerful_Count (V ("100")) = 14, "powerful through 100");
      Assert (Fc.Sumpowerful (V ("100")) = 524, "sumpowerful through 100");
      --  The walk above U64 agrees with the exact counts at the edge:
      --  a range that ends at 2**64 - 1 is native, and one that goes
      --  past it is walked.
      Assert (Fc.Prime_Count (V ("18446744073709551557"), Two_64 - 1) = 1,
              "the largest prime below 2**64");
      Assert (Fc.Prime_Count (Two_64 - 1, Two_64 + 100)
              = Fc.Prime_Count (Two_64 - 1, Two_64 - 1)
                + Fc.Prime_Count (Two_64, Two_64 + 100),
              "a range across 2**64 splits additively");
      Assert (Fc.Prime_Count (Two_64, Two_64 + 12) = 0
              and then Fc.Prime_Count (Two_64, Two_64 + 13) = 1,
              "the first prime above 2**64 is 2**64 + 13");
      --  Exact power functions above U64.
      Assert (Fc.Legendre_Phi (Two_70, V ("1")) = Two_70 / 2,
              "phi with one prime");
      Assert (Fc.Legendre_Phi (Two_70, V ("2"))
              = Two_70 - Two_70 / 2 - Two_70 / 3 + Two_70 / 6,
              "phi with two primes");
      Assert (Fc.Rough_Count (Two_70, V ("5"))
              = Fc.Legendre_Phi (Two_70, V ("2")),
              "five-rough count is phi with two primes");
      Assert (Fc.Smooth_Count (Two_70, V ("2")) = 71, "2-smooth count");
      Assert (Fc.Smooth_Count (Two_70, V ("3"))
              = Three_Smooth (Two_70),
              "3-smooth count");
      Assert (Fc.Powerfree_Count (Two_70, V ("60"))
              = Two_70 - Two_70 / (BI.To_Big_Integer (2) ** 60),
              "powerfree count with one subtracted term");
      Assert (Fc.Powerfree_Count (V ("1"), V ("3")) = 1, "one is free");
      Assert (Fc.Powerfree_Count (V ("0"), V ("3")) = 0, "zero has none");
      Assert (Fc.Powerfree_Count (V ("100"), V ("1")) = 1, "k=1 only one");
      Assert (Fc.Powerfree_Sum (V ("0"), V ("2")) = 0, "empty sum");
      Assert (Fc.Powerfree_Part_Sum (V ("1"), V ("2")) = 1, "sum of one");
      Assert (Fc.Nth_Perfect_Power (V ("7")).Value = 27, "seventh power");
      Assert (Fc.Nth_Perfect_Power (V ("8")).Value = 32, "eighth power");
      Assert (Fc.Nth_Powerfree (V ("3"), V ("2")).Value = 3, "small index");
      Ada.Text_IO.Put_Line
        ("timing edges seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the edge checks stay under one minute");
   end Edges;
   overriding function Name (T : Family_Case) return AUnit.Message_String
   is (AUnit.Format ("Big family counts"));
   overriding procedure Register_Tests (T : in out Family_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Cross_Checks'Access, "cross checks");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Family_Case));
      return Result;
   end Suite;
end Compat_Big_Family_Counts;
