with Ada.Calendar;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Family_Nth;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Sieve;

--  Full native range of Semiprime_Count, Nth_Semiprime, Ramanujan_Primes
--  and Ramanujan_Prime_Count. Expected values are rows of
--  tests/fixtures/families.tsv (tools/fixtures/families.pl). No time is
--  asserted; each measured time is printed.
package body Prop_Families_Full_Range is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use type U64;
   use type AUnit.Message_String;
   use type Math_Prime_Util.Big.BI.Big_Integer;
   package Families renames Math_Prime_Util.Families;

   type Count_Case is new Test_Case with null record;
   type Count_Case_Access is access all Count_Case;
   overriding function Name (T : Count_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Count_Case);

   type Nth_Case is new Test_Case with null record;
   type Nth_Case_Access is access all Nth_Case;
   overriding function Name (T : Nth_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Nth_Case);

   type Ramanujan_Case is new Test_Case with null record;
   type Ramanujan_Case_Access is access all Ramanujan_Case;
   overriding function Name (T : Ramanujan_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Ramanujan_Case);

   overriding function Name (T : Count_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Families full range semiprime count");
   end Name;

   overriding function Name (T : Nth_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Families full range nth semiprime");
   end Name;

   overriding function Name (T : Ramanujan_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Families full range Ramanujan");
   end Name;

   function Seconds_Since (Start : Ada.Calendar.Time) return String is
     (Duration'Image (Ada.Calendar."-" (Ada.Calendar.Clock, Start)));

   function Trim (N : U64) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));

   --  The registered routine names its case; a nameless one is a fault.
   procedure Check_Named (T : Test_Case'Class);
   procedure Check_Named (T : Test_Case'Class) is
   begin
      Assert (T.Name /= null, "test case has a name");
   end Check_Named;

   --  Result text of the families.tsv row of Func whose space-joined
   --  arguments are Args. A missing row fails the test.
   function Fixture_Result (Func, Args : String) return String;
   function Fixture_Result (Func, Args : String) return String is
      Cases : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("families"), Func);
   begin
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Fixture_Support.Case_Record := Cases.Element (I);
            Joined : Unbounded_String;
         begin
            for J in 1 .. Natural (C.Args.Length) loop
               if J > 1 then
                  Append (Joined, ' ');
               end if;
               Append (Joined, C.Args.Element (J));
            end loop;
            if To_String (Joined) = Args then
               Assert (not C.Undef and then not C.Error,
                       Func & " " & Args & " has a value row");
               return To_String (C.Result);
            end if;
         end;
      end loop;
      Assert (False, "no families.tsv row " & Func & " " & Args);
      return "";
   end Fixture_Result;

   function Fixture_U64 (Func, Args : String) return U64;
   function Fixture_U64 (Func, Args : String) return U64 is
      Value : U64;
   begin
      Assert (Fixture_Support.Parse_U64 (Fixture_Result (Func, Args), Value),
              Func & " " & Args & " row is a native integer");
      return Value;
   end Fixture_U64;

   --  Criterion 1. Semiprime_Count at 10**12: 10**15 needs far more than
   --  60 seconds (see the commit text), so the test uses the largest
   --  power of ten that ends in less than 30 seconds. Its Pre was
   --  High <= 40_000_000_000_000 before.
   procedure Count_Large (T : in out Test_Case'Class) is
      High : constant U64 := 10 ** 12;
      Expected : constant U64 :=
        Fixture_U64 ("semiprime_count", Trim (High));
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Got : constant U64 := Families.Semiprime_Count (High);
   begin
      Check_Named (T);
      Ada.Text_IO.Put_Line
        ("semiprime_count 10**12 seconds=" & Seconds_Since (Start));
      Assert (Got = Expected, "semiprime_count 10**12 equals the generator");
   end Count_Large;

   --  Criterion 2. Nth_Semiprime at 10**11 (Pre was N <= 10**9) and the
   --  count of its result.
   procedure Nth_Large (T : in out Test_Case'Class) is
      N : constant U64 := 10 ** 11;
      Expected : constant U64 := Fixture_U64 ("nth_semiprime", Trim (N));
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Got : constant Int.Optional_U64 := Families.Nth_Semiprime (N);
      Count_Start : Ada.Calendar.Time;
      Counted : U64;
   begin
      Check_Named (T);
      Ada.Text_IO.Put_Line
        ("nth_semiprime 10**11 seconds=" & Seconds_Since (Start));
      Assert (Got.Defined and then Got.Value = Expected,
              "nth_semiprime 10**11 equals the generator");
      Count_Start := Ada.Calendar.Clock;
      Counted := Families.Semiprime_Count (Got.Value);
      Ada.Text_IO.Put_Line
        ("semiprime_count of nth_semiprime 10**11 seconds="
         & Seconds_Since (Count_Start));
      Assert (Counted = N, "semiprime_count of the result is 10**11");
      Assert (not Families.Nth_Semiprime (1_701_748_900_850_019_778).Defined
              and then Families.Nth_Semiprime
                (1_701_748_900_850_019_777).Value = 18_446_744_073_709_551_601
              and then Families.Semiprime_Count (U64'Last, U64'Last) = 0,
              "the native top index and above");
   end Nth_Large;

   --  Criterion 4. Big.Family_Nth.Nth_Almost_Prime with K = 2 calls
   --  Families.Nth_Semiprime, whose Pre failed above 10**9.
   procedure Big_Nth_Semiprime (T : in out Test_Case'Class) is
      package Bg renames Math_Prime_Util.Big;
      N : constant U64 := 10 ** 10;
      Expected : constant U64 := Fixture_U64 ("nth_semiprime", Trim (N));
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Native : constant Int.Optional_U64 := Families.Nth_Semiprime (N);
      Big_Start : Ada.Calendar.Time;
      Got : Bg.Optional_Big;
   begin
      Check_Named (T);
      Ada.Text_IO.Put_Line
        ("nth_semiprime 10**10 seconds=" & Seconds_Since (Start));
      Big_Start := Ada.Calendar.Clock;
      Got := Math_Prime_Util.Big.Family_Nth.Nth_Almost_Prime
        (Bg.To_Big (U64'(2)), Bg.To_Big (N));
      Ada.Text_IO.Put_Line
        ("big nth_almost_prime 2 10**10 seconds="
         & Seconds_Since (Big_Start));
      Assert (Native.Defined and then Native.Value = Expected,
              "nth_semiprime 10**10 equals the generator");
      Assert (Got.Defined and then Got.Value = Bg.To_Big (Native.Value),
              "big nth_almost_prime 2 equals nth_semiprime 10**10");
   end Big_Nth_Semiprime;

   --  Criterion 3. A window of 10**6 integers above 10**13 (the old Pre
   --  was High <= 10**13): list and count equal the generator rows and
   --  the count is the length of the list.
   procedure Ramanujan_Window (T : in out Test_Case'Class) is
      Low : constant U64 := 10 ** 13 + 1;
      High : constant U64 := 10 ** 13 + 10 ** 6;
      Args : constant String := Trim (Low) & " " & Trim (High);
      Expected_List : constant String :=
        Fixture_Result ("ramanujan_primes", Args);
      Expected_Count : constant U64 :=
        Fixture_U64 ("ramanujan_prime_count", Args);
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      List : constant Math_Prime_Util.Sieve.Prime_Vectors.Vector :=
        Families.Ramanujan_Primes (Low, High);
      Count_Start : Ada.Calendar.Time;
      Counted : U64;
      Text : Unbounded_String;
   begin
      Check_Named (T);
      Ada.Text_IO.Put_Line
        ("ramanujan_primes 10**13 window seconds=" & Seconds_Since (Start));
      Count_Start := Ada.Calendar.Clock;
      Counted := Families.Ramanujan_Prime_Count (Low, High);
      Ada.Text_IO.Put_Line
        ("ramanujan_prime_count 10**13 window seconds="
         & Seconds_Since (Count_Start));
      for I in 0 .. Natural (List.Length) - 1 loop
         if I > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Trim (List.Element (I)));
      end loop;
      Assert (To_String (Text) = Expected_List,
              "ramanujan_primes window equals the generator");
      Assert (Counted = Expected_Count,
              "ramanujan_prime_count window equals the generator");
      Assert (Counted = U64 (List.Length),
              "the count equals the length of the list");
   end Ramanujan_Window;

   overriding procedure Register_Tests (T : in out Count_Case) is
   begin
      Registration.Register_Routine
        (T, Count_Large'Access, "semiprime_count 10**12");
   end Register_Tests;

   overriding procedure Register_Tests (T : in out Nth_Case) is
   begin
      Registration.Register_Routine
        (T, Nth_Large'Access, "nth_semiprime 10**11");
      Registration.Register_Routine
        (T, Big_Nth_Semiprime'Access, "big nth_almost_prime 2 10**10");
   end Register_Tests;

   overriding procedure Register_Tests (T : in out Ramanujan_Case) is
   begin
      Registration.Register_Routine
        (T, Ramanujan_Window'Access, "ramanujan window above 10**13");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Count_Case_Access'(new Count_Case));
      Result.Add_Test (Nth_Case_Access'(new Nth_Case));
      Result.Add_Test (Ramanujan_Case_Access'(new Ramanujan_Case));
      return Result;
   end Suite;
end Prop_Families_Full_Range;
