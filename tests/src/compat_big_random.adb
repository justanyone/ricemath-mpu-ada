with Ada.Assertions;
with Ada.Calendar;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Big.Random;
with Math_Prime_Util.Random;
package body Compat_Big_Random is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type AUnit.Message_String;
   use type BI.Big_Integer;
   use type Math_Prime_Util.U64;
   package Rb renames Math_Prime_Util.Big.Random;
   package Pr renames Math_Prime_Util.Big.Primality;
   use type Pr.Prime_Result;
   package R renames Math_Prime_Util.Random;
   --  Data rows of bigint_random.tsv: 24 are replayed and one is skipped.
   Expected_Rows : constant := 25;
   --  The bound only guards against a hang and is no performance claim;
   --  the measured time is printed on every run.
   Time_Limit : constant := 60.0;
   --  tools/fixtures/bigint_random.pl: every row seeds with this string.
   Seed_Text : constant String := "bigint-random-fixed-seed-2026";
   type Random_Case is new Test_Case with null record;
   overriding function Name (T : Random_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Random_Case);
   --  Seed the generator as the Perl csrand of the fixture generator does:
   --  the bytes of the seed string.
   procedure Seed (G : out R.Generator; Text : String);
   procedure Seed (G : out R.Generator; Text : String) is
      Data : R.Byte_Array (0 .. Text'Length - 1);
   begin
      for I in Data'Range loop
         Data (I) := R.Byte (Character'Pos (Text (Text'First + I)));
      end loop;
      R.Csrand (G, Data);
   end Seed;
   function Bits_Arg (C : Fixture_Support.Case_Record) return Natural is
     (Natural'Value (To_String (C.Args (1))));
   function Optional_Image (Item : Optional_Big) return String is
     (if Item.Defined then Image (Item.Value) else "undef");
   --  Compute one fixture row from a freshly seeded generator.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      G : R.Generator;
   begin
      Seed (G, Seed_Text);
      if F = "urandomb" then
         return Image (Rb.Urandomb (G, Bits_Arg (C)));
      elsif F = "urandomm" then
         return Image (Rb.Urandomm (G, Big_Arg (C, 1)));
      elsif F = "urandomr" then
         return Optional_Image
           (Rb.Urandomr (G, Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "random_prime" then
         return Optional_Image
           (Rb.Random_Prime (G, Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "random_nbit_prime" then
         return Image (Rb.Random_Nbit_Prime (G, Bits_Arg (C)));
      elsif F = "random_ndigit_prime" then
         return Image (Rb.Random_Ndigit_Prime (G, Bits_Arg (C)));
      elsif F = "random_safe_prime" then
         return Image (Rb.Random_Safe_Prime (G, Bits_Arg (C)));
      elsif F = "random_strong_prime" then
         return Image (Rb.Random_Strong_Prime (G, Bits_Arg (C)));
      elsif F = "random_semiprime" then
         return Image (Rb.Random_Semiprime (G, Bits_Arg (C)));
      elsif F = "random_unrestricted_semiprime" then
         return Image (Rb.Random_Unrestricted_Semiprime (G, Bits_Arg (C)));
      elsif F = "miller_rabin_random" then
         return (if Rb.Miller_Rabin_Random
                       (G, Big_Arg (C, 1), Big_Arg (C, 2))
                 then "1" else "0");
      elsif F = "random_factored_integer" then
         declare
            Result : constant Rb.Factored_Integer :=
              Rb.Random_Factored_Integer (G, Big_Arg (C, 1));
            Text : Unbounded_String :=
              To_Unbounded_String (Image (Result.Value));
         begin
            for K in 1 .. Natural (Result.Factors.Length) loop
               Append (Text, " " & Image (Result.Factors.Element (K)));
            end loop;
            return To_String (Text);
         end;
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Skip bigint_random.tsv:23 (MPU075_PP_SAFE_INTERNAL): MPU 0.75 pure
   --  Perl random_safe_prime (65) croaks "random safe prime internal
   --  failure" because it compares a bigint with a float (finding
   --  MPU075_PP_SAFE_INTERNAL of docs/upstream-findings.md). The fixture
   --  records ERROR; Ada gives a correct 65-bit safe prime, which is
   --  checked here by its form: P and (P - 1) / 2 are prime.
   procedure Check_Safe_Form (C : Fixture_Support.Case_Record);
   procedure Check_Safe_Form (C : Fixture_Support.Case_Record) is
      G : R.Generator;
      P : BI.Big_Integer;
      Half : BI.Big_Integer;
      Bits : constant Natural := Bits_Arg (C);
   begin
      Seed (G, Seed_Text);
      P := Rb.Random_Safe_Prime (G, Bits);
      Half := (P - 1) / 2;
      Assert (P >= 2 ** (Bits - 1) and then P < 2 ** Bits,
              "safe prime size");
      Assert (Pr.Is_Prime (P) /= 0, "safe prime P is prime");
      Assert (Pr.Is_Prime (Half) /= 0, "safe prime (P - 1) / 2 is prime");
   end Check_Safe_Form;
   --  Every row of the fixture is accounted: 24 are replayed and compared
   --  with the oracle bit for bit, one is skipped by name.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_random");
      Skipped : Natural := 0;
      Replayed : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named random replay");
      for C of Rows loop
         if C.Error and then To_String (C.Func) = "random_safe_prime" then
            Check_Safe_Form (C);
            Ada.Text_IO.Put_Line
              ("skip bigint_random.tsv:" &
               Ada.Strings.Fixed.Trim (C.Line_Number'Image, Ada.Strings.Both)
               & " random_safe_prime MPU075_PP_SAFE_INTERNAL (finding of"
               & " docs/upstream-findings.md: MPU croaks, form checked)");
            Skipped := Skipped + 1;
         else
            Check_Row ("bigint_random.tsv", C, Compute (C));
            Replayed := Replayed + 1;
         end if;
      end loop;
      Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_random.tsv are selected");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
      Report ("compat_big_random", Replayed, Skipped, Expected_Rows);
   end Replay;
   function Is_Prime (N : BI.Big_Integer) return Boolean is
     (Pr.Is_Prime (N) /= 0);
   function Has_Digits (N : BI.Big_Integer; Count : Positive) return Boolean
   is (N >= 10 ** (Count - 1) and then N < 10 ** Count);
   function Has_Bits (N : BI.Big_Integer; Bits : Natural) return Boolean is
     (N >= 2 ** (Bits - 1) and then N < 2 ** Bits);
   --  Values outside the fixtures: contracts, boundaries and properties.
   procedure Properties (T : in out Test_Case'Class);
   procedure Properties (T : in out Test_Case'Class) is
      G, H : R.Generator;
      Raised : Boolean := False;
      Native : Math_Prime_Util.U64;
   begin
      Assert (T.Name /= null, "named random properties");
      --  Up to 64 bits the native draw is used; zero bits read nothing.
      Seed (G, "properties");
      Seed (H, "properties");
      Assert (Rb.Urandomb (G, 0) = 0, "zero bits");
      R.Urandomb (H, 64, Native);
      Assert (Rb.Urandomb (G, 64) = To_Big (Native), "64 bits are native");
      R.Urandomm (H, 1000, Native);
      Assert (Rb.Urandomm (G, 1000) = To_Big (Native), "native modulus");
      Assert (Rb.Urandomm (G, 1) = 0, "modulus one");
      --  Same seed, same stream; the stream advances.
      Seed (G, "properties");
      Seed (H, "properties");
      declare
         A : constant BI.Big_Integer := Rb.Urandomb (G, 200);
         B : constant BI.Big_Integer := Rb.Urandomb (G, 200);
      begin
         Assert (A = Rb.Urandomb (H, 200), "same seed repeats");
         Assert (A /= B and then B = Rb.Urandomb (H, 200), "stream advances");
         Assert (A < 2 ** 200 and then B < 2 ** 200, "bit bound");
      end;
      --  Ranges: undefined, single value, and a wide one.
      Assert (not Rb.Urandomr (G, 5, 4).Defined, "low above high");
      Assert (Rb.Urandomr (G, 7, 7).Value = 7, "low equals high");
      declare
         Low : constant BI.Big_Integer := Value ("-100000000000000000000");
         High : constant BI.Big_Integer := Value ("100000000000000000000");
         X : constant BI.Big_Integer := Rb.Urandomr (G, Low, High).Value;
      begin
         Assert (X >= Low and then X <= High, "wide range");
      end;
      --  Primes in ranges, empty ranges and the small cases.
      Assert (not Rb.Random_Prime (G, 24, 28).Defined, "no prime 24 .. 28");
      Assert (not Rb.Random_Prime (G, 1).Defined, "no prime below two");
      Assert (Rb.Random_Prime (G, 2).Value = 2, "only prime up to two");
      declare
         Low : constant BI.Big_Integer := 2 ** 70;
         X : constant Optional_Big := Rb.Random_Prime (G, Low, Low + 100_000);
      begin
         Assert (X.Defined and then Is_Prime (X.Value)
                 and then X.Value >= Low and then X.Value <= Low + 100_000,
                 "prime above 2**64");
      end;
      Assert (Is_Prime (Rb.Random_Prime (G, 2 ** 90 + 1, 2 ** 91).Value),
              "wide range above 2**64");
      Assert (Is_Prime (Rb.Random_Prime (G, 100).Value), "prime up to 100");
      --  Sized primes.
      for Bits in 66 .. 70 loop
         Assert (Has_Bits (Rb.Random_Nbit_Prime (G, Bits), Bits)
                 and then Is_Prime (Rb.Random_Nbit_Prime (G, Bits)),
                 "n-bit prime");
      end loop;
      Assert (Has_Bits (Rb.Random_Nbit_Prime (G, 31), 31), "native n-bit");
      Assert (Is_Prime (Rb.Random_Ndigit_Prime (G, 20)), "20 digits");
      Assert (Has_Bits (Rb.Random_Ndigit_Prime (G, 20), 64)
              or else Rb.Random_Ndigit_Prime (G, 20) >= 10 ** 19,
              "20 digit size");
      Assert (Has_Digits (Rb.Random_Ndigit_Prime (G, 5), 5), "5 digits");
      declare
         P : constant BI.Big_Integer := Rb.Random_Safe_Prime (G, 70);
      begin
         Assert (Has_Bits (P, 70) and then Is_Prime (P)
                 and then Is_Prime ((P - 1) / 2), "70-bit safe prime");
      end;
      Assert (Has_Bits (Rb.Random_Strong_Prime (G, 130), 130), "strong prime");
      declare
         P : constant BI.Big_Integer := Rb.Random_Semiprime (G, 70);
      begin
         Assert (Has_Bits (P, 70) and then
                 Math_Prime_Util.Big.Predicates.Is_Semiprime (P),
                 "70-bit semiprime");
      end;
      declare
         P : constant BI.Big_Integer :=
           Rb.Random_Unrestricted_Semiprime (G, 70);
      begin
         Assert (Has_Bits (P, 70) and then
                 Math_Prime_Util.Big.Predicates.Is_Semiprime (P),
                 "70-bit unrestricted semiprime");
      end;
      --  Factored integers: the factors are prime and multiply to the value.
      declare
         Wide : constant Rb.Factored_Integer :=
           Rb.Random_Factored_Integer (G, 2 ** 70);
         Small : constant Rb.Factored_Integer :=
           Rb.Random_Factored_Integer (G, 1000);
         Product : BI.Big_Integer := 1;
      begin
         for K in 1 .. Natural (Wide.Factors.Length) loop
            Assert (Is_Prime (Wide.Factors.Element (K)), "prime factor");
            Product := Product * Wide.Factors.Element (K);
         end loop;
         Assert (Product = Wide.Value and then Wide.Value >= 1
                 and then Wide.Value <= 2 ** 70, "wide factored integer");
         Assert (Small.Value >= 1 and then Small.Value <= 1000,
                 "native factored integer");
      end;
      --  Randomized Miller-Rabin tests.
      Assert (Rb.Miller_Rabin_Random (G, 2 ** 89 - 1, 4), "Mersenne prime");
      Assert (not Rb.Miller_Rabin_Random (G, 2 ** 89 + 1, 10), "composite");
      Assert (not Rb.Miller_Rabin_Random (G, 1, 1), "one");
      Assert (Rb.Miller_Rabin_Random (G, 97, 3), "native prime");
      Assert (not Rb.Miller_Rabin_Random (G, 91, 40), "native composite");
      --  Contract errors: an unseeded generator, a bit count too small.
      declare
         Unseeded : R.Generator;
      begin
         Raised := False;
         begin
            Assert (Rb.Urandomb (Unseeded, 70) = 0, "unseeded");
         exception
            when Ada.Assertions.Assertion_Error => Raised := True;
         end;
         Assert (Raised, "unseeded generator accepted");
      end;
      Raised := False;
      begin
         Assert (Rb.Random_Nbit_Prime (G, 1) = 0, "one bit");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "one bit accepted");
   end Properties;
   overriding function Name (T : Random_Case) return AUnit.Message_String is
     (AUnit.Format ("Big random"));
   overriding procedure Register_Tests (T : in out Random_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Properties'Access, "properties");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Random_Case));
      return Result;
   end Suite;
end Compat_Big_Random;
