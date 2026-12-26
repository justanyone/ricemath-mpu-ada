with Ada.Assertions;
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
with Math_Prime_Util.Big.Proving;
with Math_Prime_Util.Big.Random;
with Math_Prime_Util.Random;
with Test_Timing;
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
   --  Data rows of bigint_random_proven.tsv: all 42 are replayed.
   Proven_Rows : constant := 42;
   --  The one summary line counts the rows of both random fixtures.
   Total_Rows : constant := Expected_Rows + Proven_Rows;
   --  tools/fixtures/bigint_random.pl: every row seeds with this string.
   Seed_Text : constant String := "bigint-random-fixed-seed-2026";
   --  tools/fixtures/bigint_random_proven.pl: the seed of every proven row.
   Proven_Seed_Text : constant String := "bigint-random-proven-seed-2026";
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
   LF : constant Character := ASCII.LF;
   --  The certificate of a _with_cert row. The fixture holds the prime only
   --  (tools/fixtures/bigint_random_proven.pl does not emit the
   --  certificate), so the certificate must verify with Big.Proving, name
   --  the prime of the row and open with the proof kind of its method.
   function Certificate_Holds
     (Item : Rb.Certified_Prime; Kind : String) return Boolean;
   function Certificate_Holds
     (Item : Rb.Certified_Prime; Kind : String) return Boolean
   is
      Head : constant String :=
        "Proof for:" & LF & "N " & Image (Item.Value) & LF & LF
        & "Type " & Kind & LF;
   begin
      return Math_Prime_Util.Big.Proving.Verify_Prime (Item.Certificate)
        and then Ada.Strings.Fixed.Index (Item.Certificate, Head) > 0;
   end Certificate_Holds;
   --  Compute one row of bigint_random_proven.tsv from a freshly seeded
   --  generator. A _with_cert row gives its prime when its certificate
   --  holds and a text that matches no fixture value when it does not.
   function Compute_Proven (C : Fixture_Support.Case_Record) return String;
   function Compute_Proven (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      Bits : constant Natural := Bits_Arg (C);
      G : R.Generator;
   begin
      Seed (G, Proven_Seed_Text);
      if F = "random_maurer_prime" then
         return Image (Rb.Random_Maurer_Prime (G, Bits));
      elsif F = "random_proven_prime" then
         return Image (Rb.Random_Proven_Prime (G, Bits));
      elsif F = "random_shawe_taylor_prime" then
         return Image (Rb.Random_Shawe_Taylor_Prime (G, Bits));
      elsif F = "random_maurer_prime_with_cert"
        or else F = "random_proven_prime_with_cert"
        or else F = "random_shawe_taylor_prime_with_cert"
      then
         declare
            Item : constant Rb.Certified_Prime :=
              (if F = "random_maurer_prime_with_cert" then
                 Rb.Random_Maurer_Prime_With_Cert (G, Bits)
               elsif F = "random_proven_prime_with_cert" then
                 Rb.Random_Proven_Prime_With_Cert (G, Bits)
               else Rb.Random_Shawe_Taylor_Prime_With_Cert (G, Bits));
            Kind : constant String :=
              (if F = "random_shawe_taylor_prime_with_cert" then "Pocklington"
               else "BLS3");
         begin
            return (if Certificate_Holds (Item, Kind) then Image (Item.Value)
                    else "certificate of " & Image (Item.Value) & " fails");
         end;
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Proven;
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
   function Count_Image (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   --  Every row of both fixtures is accounted: of bigint_random.tsv 24 are
   --  replayed and compared with the oracle bit for bit and one is skipped
   --  by name; all 42 rows of bigint_random_proven.tsv are replayed.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_random");
      Proven : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_random_proven");
      Skipped : Natural := 0;
      Replayed : Natural := 0;
      Proven_Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Proven_Start : Test_Timing.Stopwatch;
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
      Ada.Text_IO.Put_Line
        ("count bigint_random.tsv replayed=" & Count_Image (Replayed)
         & " skipped=" & Count_Image (Skipped));
      Proven_Start := Test_Timing.Start_Watch;
      for C of Proven loop
         Check_Row ("bigint_random_proven.tsv", C, Compute_Proven (C));
         Proven_Replayed := Proven_Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Proven_Start);
      Ada.Text_IO.Put_Line
        ("count bigint_random_proven.tsv replayed="
         & Count_Image (Proven_Replayed) & " skipped=0");
      Ada.Text_IO.Put_Line
        ("timing proven replay seconds=" & Duration'Image (Seconds));
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_random.tsv are selected");
      Assert (Natural (Proven.Length) = Proven_Rows,
              "all rows of bigint_random_proven.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Assert (Replayed + Proven_Replayed + Skipped = Total_Rows,
              "replayed and skipped rows add up to 67");
      Report ("compat_big_random", Replayed + Proven_Replayed, Skipped,
              Total_Rows);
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
      --  Proven primes up to 64 bits take the native routines and carry a
      --  Type Small certificate; the bigint form repeats with its seed.
      for Bits in 2 .. 3 loop
         Assert (Has_Bits (Rb.Random_Maurer_Prime (G, Bits), Bits)
                 and then Has_Bits (Rb.Random_Proven_Prime (G, Bits), Bits)
                 and then Has_Bits (Rb.Random_Shawe_Taylor_Prime (G, Bits),
                                    Bits), "tiny proven primes");
      end loop;
      declare
         Maurer : constant Rb.Certified_Prime :=
           Rb.Random_Maurer_Prime_With_Cert (G, 64);
         Proven : constant Rb.Certified_Prime :=
           Rb.Random_Proven_Prime_With_Cert (G, 40);
         Shawe : constant Rb.Certified_Prime :=
           Rb.Random_Shawe_Taylor_Prime_With_Cert (G, 33);
      begin
         Assert (Certificate_Holds (Maurer, "Small")
                 and then Has_Bits (Maurer.Value, 64), "native Maurer");
         Assert (Certificate_Holds (Proven, "Small")
                 and then Has_Bits (Proven.Value, 40), "native proven");
         Assert (Certificate_Holds (Shawe, "Small")
                 and then Has_Bits (Shawe.Value, 33), "native Shawe-Taylor");
      end;
      Seed (G, "proven");
      Seed (H, "proven");
      declare
         Chain : constant Rb.Certified_Prime :=
           Rb.Random_Shawe_Taylor_Prime_With_Cert (G, 140);
      begin
         Assert (Rb.Random_Shawe_Taylor_Prime (H, 140) = Chain.Value
                 and then Certificate_Holds (Chain, "Pocklington")
                 and then Has_Bits (Chain.Value, 140), "Shawe-Taylor repeats");
      end;
      Raised := False;
      begin
         Assert (Rb.Random_Proven_Prime_With_Cert (G, 1).Value = 0,
                 "one proven bit");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "one proven bit accepted");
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
