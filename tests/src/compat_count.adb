with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Count;
with Math_Prime_Util.Int;
with Ada.Calendar;
with Test_Timing;
with Ada.Text_IO;
with Math_Prime_Util.Sieve;

package body Compat_Count is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use type U64;
   package Pc renames Math_Prime_Util.Count;
   type Count_Case is new Test_Case with null record;
   type Count_Case_Access is access all Count_Case;
   overriding function Name (T : Count_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Count_Case);

   overriding function Name (T : Count_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Count");
   end Name;

   procedure Check_Sums (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "sum_primes");
      Low, High : U64;
      Actual : Int.Optional_U64;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "sum fixtures present");
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), Low), "sum first argument");
         if C.Args.Last_Index = 1 then
            Actual := Pc.Sum_Primes (Low);
         else
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Args (2)), High), "sum upper bound");
            Actual := Pc.Sum_Primes (Low, High);
         end if;
         AUnit.Assertions.Assert
           (Actual.Defined /= C.Undef, "sum overflow status");
         if not C.Undef then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "sum result");
            AUnit.Assertions.Assert
              (Actual.Value = Expected, "sum_primes row" &
               Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Sums;

   --  Undefined rows are rejected by the public preconditions, so they
   --  are skipped. Extended LMO runs every native prime-count and
   --  nth-prime fixture row, including narrow intervals. Every defined
   --  phi row runs, whatever its index A.
   procedure Check_Prime_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "prime_count");
      Low, High : U64 := 0;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "prime_count present");
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), Low), "prime_count argument");
         if C.Args.Last_Index = 1 then
            High := Low;
            Low := 0;
         else
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Args (2)), High), "prime_count high");
         end if;
         if not C.Undef then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected),
               "prime_count result");
            --  One argument is pi (High) and the range 0 .. High.
            --  Two arguments count Low .. High. Low > High has no primes.
            if C.Args.Last_Index = 1 then
               AUnit.Assertions.Assert
                 (Pc.Prime_Count (High) = Expected,
                  "prime_count row" & Positive'Image (C.Line_Number));
               AUnit.Assertions.Assert
                 (Pc.Prime_Count (Low, High) = Expected,
                  "prime_count range row" &
                  Positive'Image (C.Line_Number));
            else
               AUnit.Assertions.Assert
                 (Pc.Prime_Count (Low, High) = Expected,
                  "prime_count row" & Positive'Image (C.Line_Number));
            end if;
         end if;
      end loop;
   end Check_Prime_Count;

   procedure Check_Nth_Prime (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "nth_prime");
      N : U64;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "nth_prime present");
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "nth_prime argument");
         if not C.Undef and then N >= 1 then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected),
               "nth_prime result");
            AUnit.Assertions.Assert
              (Pc.Nth_Prime (N) = Expected, "nth_prime row" &
               Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Nth_Prime;

   procedure Check_Legendre_Phi (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "legendre_phi");
      X : U64;
      A : Natural;
      Index : U64;
      Expected : U64;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "legendre_phi present");
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), X), "phi first argument");
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (2)), Index), "phi index");
         AUnit.Assertions.Assert
           (Index <= U64 (Natural'Last), "phi index fits Natural");
         if not C.Undef then
            A := Natural (Index);
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected),
               "legendre_phi result");
            AUnit.Assertions.Assert
              (Pc.Legendre_Phi (X, A) = Expected, "legendre_phi row" &
               Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Legendre_Phi;
   --  The first 50 primes, from the sieve, for the phi checks below.
   function Phi_Primes return Sieve.Prime_Vectors.Vector is
     (Sieve.Primes (229));
   function Nth (Ps : Sieve.Prime_Vectors.Vector; K : Positive) return U64
   is (Ps.Element (Ps.First_Index + K - 1));
   --  The plain recursion phi (V, K) = phi (V, K - 1) - phi (V / p_K,
   --  K - 1), with phi (V, 0) = V and phi (V, K) = 1 for 1 <= V < p_K.
   function Plain_Phi
     (Ps : Sieve.Prime_Vectors.Vector; V : U64; K : Natural) return U64;
   function Plain_Phi
     (Ps : Sieve.Prime_Vectors.Vector; V : U64; K : Natural) return U64 is
   begin
      if K = 0 or else V = 0 then
         return V;
      elsif V < Nth (Ps, K) then
         return 1;
      elsif K = 1 then
         return V - V / 2;
      end if;
      return Plain_Phi (Ps, V, K - 1)
        - Plain_Phi (Ps, V / Nth (Ps, K), K - 1);
   end Plain_Phi;
   --  Criterion 1: X = 2**64 - 1, each A in 1 .. 40 ends and obeys the
   --  recursion identity. The time of the call with A = 40 is printed.
   procedure Check_Phi_Top_Native (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Ps : constant Sieve.Prime_Vectors.Vector := Phi_Primes;
      X : constant U64 := U64'Last;
      Prev : U64 := Pc.Legendre_Phi (X, 0);
      Cur : U64;
      Start : Ada.Calendar.Time;
      Seconds : Duration;
   begin
      AUnit.Assertions.Assert (Prev = X, "phi (X, 0) = X");
      for A in 1 .. 40 loop
         Start := Ada.Calendar.Clock;
         Cur := Pc.Legendre_Phi (X, A);
         Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
         if A = 40 then
            Ada.Text_IO.Put_Line
              ("legendre_phi (2**64 - 1, 40) seconds:" & Seconds'Image);
         end if;
         AUnit.Assertions.Assert
           (Cur = Prev - Pc.Legendre_Phi (X / Nth (Ps, A), A - 1),
            "phi identity at 2**64 - 1, A =" & A'Image);
         Prev := Cur;
      end loop;
   end Check_Phi_Top_Native;
   --  Criterion 2: 30 values of X up to 10**12 and each A in 0 .. 40
   --  against the plain recursion. phi (X, A) = phi (X, A - 1) -
   --  phi (X / p_A, A - 1) gives every A from one walk over A.
   procedure Check_Phi_Plain (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Ps : constant Sieve.Prime_Vectors.Vector := Phi_Primes;
      type Value_List is array (1 .. 30) of U64;
      type Phi_Row is array (0 .. 40) of U64;
      Xs : Value_List := [others => 0];
      Last : Natural := 0;
      Primorial : U64 := 1;
      Expected : Phi_Row;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      procedure Add (V : U64);
      procedure Add (V : U64) is
      begin
         Last := Last + 1;
         Xs (Last) := V;
      end Add;
   begin
      Add (0);
      Add (1);
      Add (2);
      Add (Sieve.Next_Prime (90).Value);
      Add (Sieve.Next_Prime (1_000).Value);
      Add (Sieve.Next_Prime (7_900).Value);
      Add (Sieve.Next_Prime (1_000_000).Value);
      Add (Sieve.Prev_Prime (1_000_000_000_000).Value);
      Add (1_000_000_000_000);
      for K in 1 .. 11 loop
         Primorial := Primorial * Nth (Ps, K);
         if K in 2 | 3 | 4 | 5 | 7 | 9 | 11 then
            Add (Primorial - 1);
            Add (Primorial);
            Add (Primorial + 1);
         end if;
      end loop;
      AUnit.Assertions.Assert (Last = Xs'Last, "30 phi inputs");
      for I in Xs'Range loop
         Expected (0) := Xs (I);
         for A in 1 .. 40 loop
            Expected (A) := Expected (A - 1)
              - Plain_Phi (Ps, Xs (I) / Nth (Ps, A), A - 1);
         end loop;
         for A in Expected'Range loop
            AUnit.Assertions.Assert
              (Pc.Legendre_Phi (Xs (I), A) = Expected (A),
               "phi plain recursion, X =" & Xs (I)'Image
               & ", A =" & A'Image);
         end loop;
      end loop;
      Ada.Text_IO.Put_Line
        ("legendre_phi plain recursion check seconds:"
         & Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
   end Check_Phi_Plain;
   --  Criterion 3: an index with p_(A + 1) above the square root of X
   --  gives Prime_Count (X) - A + 1, and 1 from A = Prime_Count (X) on.
   procedure Check_Phi_Large_Index (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      X : constant U64 := 10_000_000_000;
      Pi_X : constant U64 := Pc.Prime_Count (X);
      Pi_Root : constant U64 := Pc.Prime_Count (100_000);
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      procedure Check (A : U64; Expected : U64);
      procedure Check (A : U64; Expected : U64) is
      begin
         AUnit.Assertions.Assert
           (Pc.Legendre_Phi (X, Natural (A)) = Expected,
            "phi (10**10, A), A =" & A'Image);
      end Check;
   begin
      Check (Pi_Root, Pi_X - Pi_Root + 1);
      Check (Pi_Root + 1_000, Pi_X - (Pi_Root + 1_000) + 1);
      Check (Pi_X, 1);
      Check (Pi_X + 5, 1);
      Ada.Text_IO.Put_Line
        ("legendre_phi large index check seconds:"
         & Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
   end Check_Phi_Large_Index;

   procedure Check_Prime_Count_Lower (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "prime_count_lower");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         if not C.Undef then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Prime_Count_Lower (N) = Expected,
               "prime_count_lower row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Prime_Count_Lower;

   procedure Check_Prime_Count_Upper (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "prime_count_upper");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         if not C.Undef then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Prime_Count_Upper (N) = Expected,
               "prime_count_upper row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Prime_Count_Upper;

   procedure Check_Prime_Count_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "prime_count_approx");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         if not C.Undef then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Prime_Count_Approx (N) = Expected,
               "prime_count_approx row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Prime_Count_Approx;

   procedure Check_Nth_Prime_Lower (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "nth_prime_lower");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         --  count.tsv lines 989-994: N above Nth_Prime_Limit fails the Pre
         --  of the native function; MPU takes these rows from its pure
         --  Perl code. They are the domain of Math_Prime_Util.Big.Counts
         --  (Nth_Prime_Lower, Nth_Prime_Upper and Nth_Prime_Approx).
         if not C.Undef and then N >= 1 and then N <= Pc.Nth_Prime_Limit then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Nth_Prime_Lower (N) = Expected,
               "nth_prime_lower row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Nth_Prime_Lower;

   procedure Check_Nth_Prime_Upper (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "nth_prime_upper");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         --  count.tsv lines 989-994: N above Nth_Prime_Limit fails the Pre
         --  of the native function; MPU takes these rows from its pure
         --  Perl code. They are the domain of Math_Prime_Util.Big.Counts
         --  (Nth_Prime_Lower, Nth_Prime_Upper and Nth_Prime_Approx).
         if not C.Undef and then N >= 1 and then N <= Pc.Nth_Prime_Limit then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Nth_Prime_Upper (N) = Expected,
               "nth_prime_upper row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Nth_Prime_Upper;

   procedure Check_Nth_Prime_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "nth_prime_approx");
      N : U64;
      Expected : U64;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         --  count.tsv lines 989-994: N above Nth_Prime_Limit fails the Pre
         --  of the native function; MPU takes these rows from its pure
         --  Perl code. They are the domain of Math_Prime_Util.Big.Counts
         --  (Nth_Prime_Lower, Nth_Prime_Upper and Nth_Prime_Approx).
         if not C.Undef and then N >= 1 and then N <= Pc.Nth_Prime_Limit then
            AUnit.Assertions.Assert
              (Parse_U64 (To_String (C.Result), Expected), "result");
            AUnit.Assertions.Assert
              (Pc.Nth_Prime_Approx (N) = Expected,
               "nth_prime_approx row" & Positive'Image (C.Line_Number) &
               " actual" & U64'Image (Pc.Nth_Prime_Approx (N)) &
               " expected" & U64'Image (Expected));
         end if;
      end loop;
   end Check_Nth_Prime_Approx;

   --  Rows with N >= 10**10 start from the real.c table; each call is
   --  timed and printed. Chebyshev_Theta (10**12) sieves from the table
   --  point 996432412672 and must end in less than 60 seconds.
   procedure Check_Chebyshev_Theta (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "chebyshev_theta");
      N : U64;
      Expected, Actual : Long_Float;
      Start : Test_Timing.Stopwatch;
      Seconds, Processor : Duration;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         if not C.Undef then
            Expected := Long_Float'Value (To_String (C.Result));
            Start := Test_Timing.Start_Watch;
            Actual := Pc.Chebyshev_Theta (N);
            Seconds := Test_Timing.Wall_Seconds (Start);
            Processor := Test_Timing.Processor_Seconds (Start);
            if N >= 10_000_000_000 then
               Ada.Text_IO.Put_Line
                 ("chebyshev_theta (" & U64'Image (N) & " ) seconds:"
                  & Seconds'Image & " processor seconds:" & Processor'Image);
            end if;
            if N = 1_000_000_000_000 then
               AUnit.Assertions.Assert
                 (Processor < Test_Timing.Limit_Seconds,
                  "chebyshev_theta (10**12) under the processor limit");
            end if;
            AUnit.Assertions.Assert
              (abs (Actual - Expected) <=
                 1.0E-12 * Long_Float'Max (1.0, Expected),
               "chebyshev_theta row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Chebyshev_Theta;

   procedure Check_Chebyshev_Psi (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("count"), "chebyshev_psi");
      N : U64;
      Expected, Actual : Long_Float;
      Start : Ada.Calendar.Time;
   begin
      for C of Cases loop
         AUnit.Assertions.Assert
           (Parse_U64 (To_String (C.Args (1)), N), "argument");
         if not C.Undef then
            Expected := Long_Float'Value (To_String (C.Result));
            Start := Ada.Calendar.Clock;
            Actual := Pc.Chebyshev_Psi (N);
            if N >= 10_000_000_000 then
               Ada.Text_IO.Put_Line
                 ("chebyshev_psi (" & U64'Image (N) & " ) seconds:"
                  & Duration'Image
                      (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
            end if;
            AUnit.Assertions.Assert
              (abs (Actual - Expected) <=
                 1.0E-12 * Long_Float'Max (1.0, Expected),
               "chebyshev_psi row" & Positive'Image (C.Line_Number));
         end if;
      end loop;
   end Check_Chebyshev_Psi;

   overriding procedure Register_Tests (T : in out Count_Case) is
   begin
      Registration.Register_Routine
        (T, Check_Prime_Count_Lower'Access, "prime_count_lower");
      Registration.Register_Routine
        (T, Check_Prime_Count_Upper'Access, "prime_count_upper");
      Registration.Register_Routine
        (T, Check_Prime_Count_Approx'Access, "prime_count_approx");
      Registration.Register_Routine
        (T, Check_Nth_Prime_Lower'Access, "nth_prime_lower");
      Registration.Register_Routine
        (T, Check_Nth_Prime_Upper'Access, "nth_prime_upper");
      Registration.Register_Routine
        (T, Check_Nth_Prime_Approx'Access, "nth_prime_approx");
      Registration.Register_Routine
        (T, Check_Chebyshev_Theta'Access, "chebyshev_theta");
      Registration.Register_Routine
        (T, Check_Chebyshev_Psi'Access, "chebyshev_psi");
      Registration.Register_Routine (T, Check_Sums'Access, "sum_primes");
      Registration.Register_Routine
        (T, Check_Prime_Count'Access, "prime_count");
      Registration.Register_Routine
        (T, Check_Nth_Prime'Access, "nth_prime");
      Registration.Register_Routine
        (T, Check_Legendre_Phi'Access, "legendre_phi");
      Registration.Register_Routine
        (T, Check_Phi_Top_Native'Access, "legendre_phi top native");
      Registration.Register_Routine
        (T, Check_Phi_Plain'Access, "legendre_phi plain recursion");
      Registration.Register_Routine
        (T, Check_Phi_Large_Index'Access, "legendre_phi large index");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Count_Case_Access'(new Count_Case));
      return Result;
   end Suite;
end Compat_Count;
