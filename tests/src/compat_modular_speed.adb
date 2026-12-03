with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Math_Prime_Util.Primality;
with Test_Timing;

package body Compat_Modular_Speed is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Modular;
   use type U64;
   use type Primality.Prime_Result;

   --  AGENTS.md rule 8: no limit on wall-clock time; the limit is on the
   --  processor time of the test process (Test_Timing.Limit_Seconds). The
   --  design budget of each call (below 20 seconds on an idle host) is
   --  printed.

   --  Row inputs: N = 4294966337 * 4294966657, the primes of the binomial
   --  case and the safe prime, base and target of the discrete log case.
   N : constant U64 := 18_446_737_210_352_425_409;
   P1 : constant U64 := 4_294_966_337;
   P2 : constant U64 := 4_294_966_657;
   Binomial_Primes : constant Root_List :=
     [68_719_476_767, 1_099_511_627_791];
   Log_P : constant U64 := 4_503_599_627_372_423;
   Log_G : constant U64 := 5;
   Log_A : constant U64 := 2_431_455_548_873_162;

   type Speed_Case is new Test_Case with null record;
   type Speed_Case_Access is access all Speed_Case;
   overriding function Name (T : Speed_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Speed_Case);

   function Image (V : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (V), Ada.Strings.Both));
   function Image (V : Int.Optional_U64) return String is
     (if V.Defined then Image (V.Value) else "undef");
   function Image (V : Root_List) return String is
      S : Unbounded_String;
   begin
      for I in V'Range loop
         if I > V'First then
            Append (S, " ");
         end if;
         Append (S, Image (V (I)));
      end loop;
      return (if V'Length = 0 then "undef" else To_String (S));
   end Image;

   procedure Report (What : String; Watch : Test_Timing.Stopwatch);
   procedure Report (What : String; Watch : Test_Timing.Stopwatch) is
      Processor : constant Duration := Test_Timing.Processor_Seconds (Watch);
   begin
      Ada.Text_IO.Put_Line
        ("timing modular speed " & What & " seconds=" &
         Ada.Strings.Fixed.Trim
           (Duration'Image (Test_Timing.Wall_Seconds (Watch)),
            Ada.Strings.Both)
         & " processor seconds="
         & Ada.Strings.Fixed.Trim
             (Duration'Image (Processor), Ada.Strings.Both));
      Assert (Processor < Test_Timing.Limit_Seconds,
              What & " stays under one minute");
   end Report;

   --  Lucas: C (N, K) mod P is the product of the digit binomials in base
   --  P, each the product of Min (Ki, Ni - Ki) quotients modulo P.
   function Lucas_Value (Top, Bottom, P : U64) return U64
     with Pre => P >= 2;
   function Lucas_Value (Top, Bottom, P : U64) return U64 is
      Nd : U64 := Top;
      Kd : U64 := Bottom;
      R : U64 := 1 mod P;
   begin
      while Nd > 0 or else Kd > 0 loop
         declare
            Ni : constant U64 := Nd mod P;
            Ki : constant U64 := Kd mod P;
            L : U64;
            Num, Den : U64 := 1;
         begin
            if Ki > Ni then
               return 0;
            end if;
            L := U64'Min (Ki, Ni - Ki);
            for J in 1 .. L loop
               Num := Int.Mulmod (Num, Ni - L + J, P).Value;
               Den := Int.Mulmod (Den, J, P).Value;
            end loop;
            R := Int.Mulmod
              (R, Int.Mulmod (Num, Int.Invmod (Den, P).Value, P).Value,
               P).Value;
         end;
         Nd := Nd / P;
         Kd := Kd / P;
      end loop;
      return R;
   end Lucas_Value;

   --  Criterion 1: 1024 roots, each a root, sorted, and the count is the
   --  product of the prime counts gcd (32, p - 1) of N = P1 * P2.
   procedure Check_Allroot (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Roots : constant Root_List := Allrootmod (1, 32, N);
      Expected : constant U64 :=
        Int.Gcd (32, P1 - 1) * Int.Gcd (32, P2 - 1);
   begin
      Assert (T.Name.all'Length > 0, "named test");
      Report ("allrootmod 1 32 N", Start);
      --  P1 divides N and the cofactor N / P1 is the prime P2.
      Assert (Primality.Is_Prime (P1) /= 0 and then
              Int.Gcd (N, P1) = P1 and then
              Primality.Is_Prime (N / P1) /= 0 and then
              Int.Gcd (N / P1, P2) = P2, "N = P1 * P2");
      Assert (Expected = 1024 and then U64 (Roots'Length) = Expected,
              "root count" & Roots'Length'Image);
      for I in Roots'Range loop
         Assert (Roots (I) < N and then
                 Int.Powmod (Roots (I), 32, N).Value = 1,
                 "root equation " & Image (Roots (I)));
         if I > Roots'First then
            Assert (Roots (I - 1) < Roots (I), "sorted unique roots");
         end if;
      end loop;
   end Check_Allroot;

   --  Criteria 1 to 4: each generator row of modular_speed.tsv, timed.
   procedure Check_Replay (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector := Load ("modular_speed");
      Count : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Case_Record := Cases.Element (I);
            F : constant String := To_String (C.Func);
            Row : constant String := F & " row" & C.Line_Number'Image;
            A : array (1 .. 3) of U64 := [others => 0];
            Last : constant Natural := Natural (C.Args.Length);
            Fits : Boolean := Last <= A'Length;
         begin
            for J in 1 .. Natural'Min (Last, A'Length) loop
               Fits := Parse_U64 (To_String (C.Args.Element (J)), A (J))
                 and then Fits;
            end loop;
            Assert (Fits and then not C.Error, Row & " native arguments");
            declare
               Start : constant Test_Timing.Stopwatch :=
                 Test_Timing.Start_Watch;
               Actual : constant String :=
                 (if F = "sqrtmod" then
                     Image (Sqrtmod (I128 (A (1)), A (2)))
                  elsif F = "rootmod" then
                     Image (Rootmod (I128 (A (1)), I128 (A (2)), A (3)))
                  elsif F = "allsqrtmod" then
                     Image (Allsqrtmod (I128 (A (1)), A (2)))
                  elsif F = "allrootmod" then
                     Image (Allrootmod (I128 (A (1)), I128 (A (2)), A (3)))
                  elsif F = "binomialmod" then
                     Image (Binomialmod (I128 (A (1)), I128 (A (2)), A (3)))
                  elsif F = "znlog" then
                     Image (Znlog (A (1), A (2), A (3)))
                  else "unknown function");
            begin
               Report (Row, Start);
               Assert (Actual = To_String (C.Result),
                       Row & " expected " & To_String (C.Result) &
                         " got " & Actual);
            end;
            Count := Count + 1;
         end;
      end loop;
      Assert (Count = 7, "seven modular speed rows");
   end Check_Replay;

   --  Criterion 3: the Lucas value for a prime modulus, and Pascal's rule
   --  modulo small primes and prime powers for N up to 120.
   procedure Check_Binomial (T : in out Test_Case'Class) is
      Moduli : constant Root_List :=
        [2, 3, 5, 7, 11, 13, 31, 4, 8, 9, 16, 25, 27, 32, 49, 81, 121, 125,
         128, 12, 360];
      Row : array (U64 range 0 .. 120) of U64;
      R : Int.Optional_U64;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for I in Binomial_Primes'Range loop
         declare
            P : constant U64 := Binomial_Primes (I);
            Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
         begin
            R := Binomialmod (I128 (2 * P - 1), I128 (P - 1), P);
            Report ("binomialmod 2p-1 p-1 p=" & Image (P), Start);
            Assert (Primality.Is_Prime (P) /= 0, "prime modulus");
            Assert (R.Defined and then R.Value = 1 and then
                    R.Value = Lucas_Value (2 * P - 1, P - 1, P),
                    "Lucas value p=" & Image (P) & " got " & Image (R));
         end;
      end loop;
      for I in Moduli'Range loop
         declare
            M : constant U64 := Moduli (I);
         begin
            Row := [others => 0];
            Row (0) := 1 mod M;
            for Top in U64 range 1 .. Row'Last loop
               for K in reverse U64 range 1 .. Top loop
                  Row (K) := (Row (K) + Row (K - 1)) mod M;
               end loop;
               for K in U64 range 0 .. Top loop
                  R := Binomialmod (I128 (Top), I128 (K), M);
                  Assert (R.Defined and then R.Value = Row (K),
                          "Pascal C(" & Image (Top) & "," & Image (K) &
                            ") mod " & Image (M) & " got " & Image (R));
               end loop;
            end loop;
         end;
      end loop;
   end Check_Binomial;

   --  Criterion 4: G**X = A modulo the safe prime P, and X is below the
   --  order of G, so it is the least such exponent.
   procedure Check_Znlog (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      X : constant Int.Optional_U64 := Znlog (Log_A, Log_G, Log_P);
      Order : constant Int.Optional_U64 := Znorder (I128 (Log_G), Log_P);
   begin
      Assert (T.Name.all'Length > 0, "named test");
      Report ("znlog A 5 P", Start);
      Assert (Primality.Is_Prime (Log_P) /= 0 and then
              Primality.Is_Prime ((Log_P - 1) / 2) /= 0, "safe prime P");
      Assert (X.Defined and then
              Int.Powmod (Log_G, X.Value, Log_P).Value = Log_A,
              "discrete log equation, got " & Image (X));
      Assert (Order.Defined and then X.Value < Order.Value,
              "least exponent below the order " & Image (Order));
   end Check_Znlog;

   overriding function Name (T : Speed_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Modular_Speed");
   end Name;

   overriding procedure Register_Tests (T : in out Speed_Case) is
   begin
      Registration.Register_Routine
        (T, Check_Allroot'Access, "allrootmod 1024 roots");
      Registration.Register_Routine
        (T, Check_Replay'Access, "modular_speed replay");
      Registration.Register_Routine
        (T, Check_Binomial'Access, "binomialmod Lucas");
      Registration.Register_Routine
        (T, Check_Znlog'Access, "znlog rho");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Speed_Case_Access'(new Speed_Case));
      return Result;
   end Suite;
end Compat_Modular_Speed;
