with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Calendar;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util.Count;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;

package body Prop_Count is
   use AUnit.Test_Cases;
   use Math_Prime_Util;
   use type U64;
   type Count_Case is new Test_Case with null record;
   type Count_Case_Access is access all Count_Case;
   overriding function Name (T : Count_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Count_Case);
   type Stack_Case is new Test_Case with null record;
   type Stack_Case_Access is access all Stack_Case;
   overriding function Name (T : Stack_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Stack_Case);

   overriding function Name (T : Count_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Prop_Count seed 20261020");
   end Name;

   overriding function Name (T : Stack_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Count stack-free sums");
   end Name;
   procedure Laws (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Seed : U64 := 20_261_020;
      N : U64;
      Expected : U64;
   begin
      for K in U64 range 1 .. 100 loop
         N := Count.Nth_Prime (K);
         AUnit.Assertions.Assert
           (Count.Prime_Count (N) = K, "count nth inverse seed 20261020");
         AUnit.Assertions.Assert
           (Count.Prime_Count (N - 1) = K - 1,
            "count prime increment seed 20261020");
         AUnit.Assertions.Assert
           (Count.Nth_Prime_Lower (K) <= N and then
            N <= Count.Nth_Prime_Upper (K), "nth bounds seed 20261020");
         AUnit.Assertions.Assert
           (Count.Prime_Count_Lower (N) <= K and then
            K <= Count.Prime_Count_Upper (N), "count bounds seed 20261020");
         AUnit.Assertions.Assert
           (Count.Legendre_Phi (N, 1) = N - N / 2,
            "phi parity seed 20261020");
      end loop;
      for I in 1 .. 100 loop
         Seed := Seed * 6_364_136_223_846_793_005 + 1;
         N := 2 + Seed mod 10_000;
         Expected := 0;
         declare
            Primes : constant Sieve.Prime_Vectors.Vector := Sieve.Primes (N);
         begin
            for J in Primes.First_Index .. Primes.Last_Index loop
               Expected := Expected + Primes.Element (J);
            end loop;
         end;
         AUnit.Assertions.Assert
           (Count.Sum_Primes (N).Value = Expected, "sieve sum seed 20261020");
         AUnit.Assertions.Assert
           (Count.Sum_Primes (N).Value = Count.Sum_Primes (N / 2).Value +
            Count.Sum_Primes (N / 2 + 1, N).Value, "partition seed 20261020");
      end loop;
      AUnit.Assertions.Assert
        (Count.Sum_Primes (100, 2).Value = 0, "reversed bounds");
      AUnit.Assertions.Assert
        (Count.Sum_Primes (U64'Last, U64'Last).Value = 0, "above last prime");
      AUnit.Assertions.Assert
        (Count.Sum_Primes (0).Value = 0
         and then Count.Sum_Primes (1).Value = 0,
         "empty prefixes");
   end Laws;

   procedure Boundaries (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Last_Prime : constant U64 := 18_446_744_073_709_551_557;
   begin
      AUnit.Assertions.Assert
        (not Count.Sum_Primes (29_505_444_491).Defined,
         "first prefix sum overflow");
      AUnit.Assertions.Assert
        (not Count.Sum_Primes (U64'Last).Defined, "maximum prefix");
      AUnit.Assertions.Assert
        (Count.Sum_Primes (Last_Prime, U64'Last).Value = Last_Prime,
         "last native prime");
      for K in 1 .. 2 loop
         AUnit.Assertions.Assert
           (Count.Sum_Primes (100_000).Value = 454_396_537,
            "repeated calls use independent scratch storage");
      end loop;
   end Boundaries;

   procedure Concurrent_Calls (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      type Results is array (Positive range 1 .. 2) of U64;
      Values : Results := [others => 0];
      task type Worker (Index : Positive);
      task body Worker is
      begin
         Values (Index) := Count.Sum_Primes (100_000).Value;
      end Worker;
   begin
      declare
         First : Worker (1);
         Second : Worker (2);
      begin
         null;
      end;
      AUnit.Assertions.Assert
        (Values (1) = 454_396_537 and then Values (2) = Values (1),
         "concurrent sums use independent scratch storage");
   end Concurrent_Calls;

   procedure Wide_Range_High_Low (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      --  The range is 60_000_001 wide, so the sum comes from two prefix
      --  sums; each part is below 50_000_000 wide and uses the sieve.
      Base : constant U64 := 10 ** 12;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Whole : constant Int.Optional_U64 :=
        Count.Sum_Primes (Base, Base + 60_000_000);
      Low_Part : constant Int.Optional_U64 :=
        Count.Sum_Primes (Base, Base + 29_999_999);
      High_Part : constant Int.Optional_U64 :=
        Count.Sum_Primes (Base + 30_000_000, Base + 60_000_000);
   begin
      Ada.Text_IO.Put_Line
        ("wide range at 10**12 seconds="
         & Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
      AUnit.Assertions.Assert
        (Whole.Defined and then Low_Part.Defined and then High_Part.Defined,
         "wide range sums are defined");
      AUnit.Assertions.Assert
        (Whole.Value = Low_Part.Value + High_Part.Value,
         "wide range sum equals the sum of two sieve parts");
   end Wide_Range_High_Low;
   procedure Prefix_In_Small_Task (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("count"), "sum_primes");
      Last_Row : constant Natural := Natural (Cases.Length);
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Replayed : Natural := 0;
      Failed_Row : Natural := 0;
      Overflowed : Boolean := False;
      Saw_Last_Defined : Boolean := False;
      task type Worker with Storage_Size => 1_000_000;
      task body Worker is
         Low, High, Expected : U64;
         Actual : Int.Optional_U64;
      begin
         for I in 1 .. Last_Row loop
            declare
               C : constant Fixture_Support.Case_Record := Cases.Element (I);
            begin
               if C.Args.Last_Index = 2 and then not C.Undef
                 and then Fixture_Support.Parse_U64
                   (Ada.Strings.Unbounded.To_String (C.Args (1)), Low)
                 and then Low = 0
                 and then Fixture_Support.Parse_U64
                   (Ada.Strings.Unbounded.To_String (C.Args (2)), High)
                 and then High >= 1_000_000_000
                 and then Fixture_Support.Parse_U64
                   (Ada.Strings.Unbounded.To_String (C.Result), Expected)
               then
                  Actual := Count.Sum_Primes (High);
                  Replayed := Replayed + 1;
                  if not Actual.Defined or else Actual.Value /= Expected then
                     Failed_Row := C.Line_Number;
                  end if;
                  if High = 29_505_444_490 then
                     Saw_Last_Defined := True;
                  end if;
               end if;
            end;
         end loop;
      exception
         when Storage_Error =>
            Overflowed := True;
      end Worker;
   begin
      declare
         Run : Worker;
      begin
         null;
      end;
      Ada.Text_IO.Put_Line
        ("prefix sums in a 1 MB task rows=" & Natural'Image (Replayed)
         & " seconds="
         & Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));
      AUnit.Assertions.Assert
        (not Overflowed, "no stack overflow in a task of 1 MB");
      AUnit.Assertions.Assert (Failed_Row = 0, "fixture row failed");
      AUnit.Assertions.Assert
        (Saw_Last_Defined, "the last defined prefix row was replayed");
   end Prefix_In_Small_Task;
   overriding procedure Register_Tests (T : in out Count_Case) is
   begin
      Registration.Register_Routine
        (T, Boundaries'Access, "sum boundaries and repeated calls");
      Registration.Register_Routine
        (T, Concurrent_Calls'Access, "concurrent sums");
      Registration.Register_Routine (T, Laws'Access, "sum laws");
   end Register_Tests;
   overriding procedure Register_Tests (T : in out Stack_Case) is
   begin
      Registration.Register_Routine
        (T, Wide_Range_High_Low'Access, "sum wide range at a high low");
      Registration.Register_Routine
        (T, Prefix_In_Small_Task'Access, "sum prefix in a small task");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Count_Case_Access'(new Count_Case));
      Result.Add_Test (Stack_Case_Access'(new Stack_Case));
      return Result;
   end Suite;
end Prop_Count;
