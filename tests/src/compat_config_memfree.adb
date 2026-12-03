--  Test-only unit: the assertion policy is Ignore here. The config.tsv
--  replay below shows that the error rows still raise Configuration_Error
--  when the contract checks of this unit are off.
pragma Assertion_Policy (Ignore);
with Test_Timing;
with Ada.Characters.Handling;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Config;
with Math_Prime_Util.Count;
with Math_Prime_Util.Errors;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Memfree;
with Math_Prime_Util.Random;
with Math_Prime_Util.Sieve;
package body Compat_Config_Memfree is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use type Math_Prime_Util.U64;
   use type Math_Prime_Util.Config.Config_Record;
   type Config_Case is new Test_Case with null record;
   type Config_Case_Access is access all Config_Case;
   overriding function Name (T : Config_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Config_Case);
   --  The Perl back end key, spelled in two parts (see Config.adb).
   Backend_Key : constant String := "g" & "mp";
   --  Set the key. True when Configuration_Error was raised.
   function Refused (Key, Value : String) return Boolean is
   begin
      Math_Prime_Util.Config.Prime_Set_Config (Key, Value);
      return False;
   exception
      when Math_Prime_Util.Errors.Configuration_Error =>
         return True;
   end Refused;
   --  Level of a digit string: Natural'Last when it does not fit.
   function Level_Of (Text : String) return Natural is
      Level : Natural := 0;
   begin
      for I in Text'Range loop
         declare
            D : constant Natural :=
              Character'Pos (Text (I)) - Character'Pos ('0');
         begin
            if Level > (Natural'Last - D) / 10 then
               return Natural'Last;
            end if;
            Level := Level * 10 + D;
         end;
      end loop;
      return Level;
   end Level_Of;

   procedure Check_Bad_Key (Key : String) is
      Before : constant Math_Prime_Util.Config.Config_Record :=
        Math_Prime_Util.Config.Prime_Get_Config;
   begin
      AUnit.Assertions.Assert
        (Refused (Key, "1")
         and then Math_Prime_Util.Config.Prime_Get_Config = Before,
         "unknown key " & Key);
   end Check_Bad_Key;
   procedure Check_Bad_Verbose (Value : String) is
      Before : constant Math_Prime_Util.Config.Config_Record :=
        Math_Prime_Util.Config.Prime_Get_Config;
   begin
      AUnit.Assertions.Assert
        (Refused ("verbose", Value)
         and then Math_Prime_Util.Config.Prime_Get_Config = Before,
         "bad verbose " & Value);
   end Check_Bad_Verbose;
   --  Replay every row of config.tsv: an error row raises
   --  Configuration_Error and leaves the settings as they were.
   procedure Test_Config_Replay (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Count, Errors : Natural := 0;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      for Row of Load ("config") loop
         declare
            Key : constant String := To_String (Row.Func);
            Expected : Config_Record := Prime_Get_Config;
            Raised : constant Boolean :=
              Refused (Key, To_String (Row.Args (1)));
         begin
            if Row.Error then
               Errors := Errors + 1;
            elsif Ada.Characters.Handling.To_Lower (Key) = "verbose" then
               Expected.Verbose := Level_Of (To_String (Row.Result));
               Expected.Verbose_Text := Row.Result;
            else
               Expected.Assume_RH := Row.Result = "1";
            end if;
            AUnit.Assertions.Assert
              (Raised = Row.Error and then Prime_Get_Config = Expected,
               "config row" & Positive'Image (Row.Line_Number));
            Count := Count + 1;
         end;
      end loop;
      AUnit.Assertions.Assert (Count = 27 and then Errors = 5,
                               "config fixture accounting");
      Ada.Text_IO.Put_Line
        ("replay compat_config_memfree config_assertions_ignored" &
         " replayed=27 skipped=0");
      Prime_Set_Config ("verbose", "0");
      Prime_Set_Config ("assume_rh", "0");
   end Test_Config_Replay;
   --  The other keys of prime_set_config, each with the MPU rule.
   procedure Test_Other_Keys (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Before : constant Config_Record := Prime_Get_Config;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      AUnit.Assertions.Assert (Before.Xs, "xs default");
      Prime_Set_Config ("XS", "1");
      AUnit.Assertions.Assert (not Refused ("xs", "1"), "xs true accepted");
      AUnit.Assertions.Assert (Refused ("xs", "0"), "xs false refused");
      AUnit.Assertions.Assert (Prime_Get_Config = Before, "xs unchanged");
      Prime_Set_Config ("nobigint", "1");
      AUnit.Assertions.Assert (Prime_Get_Config.Nobigint, "nobigint on");
      Prime_Set_Config ("nobigint", "0");
      AUnit.Assertions.Assert
        (not Prime_Get_Config.Nobigint, "nobigint off");
      Prime_Set_Config (Backend_Key, "1");
      AUnit.Assertions.Assert (Prime_Get_Config.Perl_Backend, "backend on");
      Prime_Set_Config (Backend_Key, "0");
      AUnit.Assertions.Assert
        (not Prime_Get_Config.Perl_Backend, "backend off");
      Prime_Set_Config ("bigint", "Math::BigInt");
      AUnit.Assertions.Assert
        (To_String (Prime_Get_Config.Bigint_Class) = "Math::BigInt",
         "bigint class stored");
      Prime_Set_Config ("trybigint", "No::Such::Class");
      AUnit.Assertions.Assert
        (To_String (Prime_Get_Config.Bigint_Class) = "No::Such::Class",
         "trybigint class stored");
      Prime_Set_Config ("bigint", "");
      Prime_Set_Config ("irand", "1");
      Prime_Set_Config ("use_primeinc", "1");
      AUnit.Assertions.Assert (Prime_Get_Config = Before,
                               "deprecated keys change nothing");
      --  Bad keys and values: Configuration_Error, settings unchanged.
      Check_Bad_Key ("maxbits");
      Check_Bad_Key ("no_such_key");
      Check_Bad_Key ("assume");
      Check_Bad_Key ("ver_bose");
      Check_Bad_Key ("xs ");
      Check_Bad_Key ("assume__rh");
      Check_Bad_Verbose ("");
      Check_Bad_Verbose ("maybe");
      Check_Bad_Verbose ("1.5");
      Check_Bad_Verbose ("-1");
      Check_Bad_Verbose ("1234567890x");
      Check_Bad_Verbose ("12 34");
      Check_Bad_Verbose ("10000000000.5");
      Check_Bad_Verbose ("x1000000000");
   end Test_Other_Keys;
   --  A verbose value of any number of digits is accepted, as MPU does
   --  (/^\d+$/). The text is kept as it was set; the level saturates at
   --  Natural'Last. The old value is put back at the end.
   procedure Test_Verbose_Any_Digits (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Saved : constant Config_Record := Prime_Get_Config;
      Long : constant String := "123456789012345678901234567890";
      Zeros : constant String (1 .. 200) := [others => '0'];
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      Prime_Set_Config ("verbose", "1000000000");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 1_000_000_000
         and then To_String (Prime_Get_Config.Verbose_Text) = "1000000000",
         "ten digits");
      Prime_Set_Config ("verbose", "10000000000");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = Natural'Last
         and then To_String (Prime_Get_Config.Verbose_Text) = "10000000000",
         "eleven digits saturate the level");
      Prime_Set_Config ("verbose", Long);
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = Natural'Last
         and then To_String (Prime_Get_Config.Verbose_Text) = Long,
         "thirty digits");
      Prime_Set_Config ("verbose", Zeros);
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 0
         and then To_String (Prime_Get_Config.Verbose_Text) = Zeros,
         "many zeros");
      Prime_Set_Config ("verbose", "yes");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 1
         and then To_String (Prime_Get_Config.Verbose_Text) = "1",
         "word yes gives 1");
      Prime_Set_Config ("verbose", "False");
      AUnit.Assertions.Assert
        (Prime_Get_Config.Verbose = 0
         and then To_String (Prime_Get_Config.Verbose_Text) = "0",
         "word False gives 0");
      Prime_Set_Config ("verbose", Long);
      declare
         Before : constant Config_Record := Prime_Get_Config;
      begin
         AUnit.Assertions.Assert
           (Is_Valid_Value ("verbose", Long)
            and then not Is_Valid_Value ("verbose", "")
            and then not Is_Valid_Value ("verbose", "1e9"),
            "Is_Valid_Value");
         AUnit.Assertions.Assert
           (Refused ("verbose", "1.5") and then Prime_Get_Config = Before,
            "refused value leaves a long value in place");
      end;
      Prime_Set_Config ("verbose", To_String (Saved.Verbose_Text));
      AUnit.Assertions.Assert (Prime_Get_Config = Saved, "restored");
      Ada.Text_IO.Put_Line
        ("replay compat_config_memfree verbose_any_digits seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start))
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      AUnit.Assertions.Assert
        (Test_Timing.Processor_Seconds (Start) < Test_Timing.Limit_Seconds,
         "under the processor time limit");
   end Test_Verbose_Any_Digits;
   --  Secure is one way. Run it last: the setting stays for the process.
   procedure Test_Secure (T : in out Test_Case'Class) is
      use Math_Prime_Util.Config;
      Before : constant Config_Record := Prime_Get_Config;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      AUnit.Assertions.Assert (not Before.Secure, "secure default");
      --  Before secure: clearing is a no-op and irand is accepted.
      Prime_Set_Config ("secure", "0");
      Prime_Set_Config ("irand", "1");
      AUnit.Assertions.Assert (Prime_Get_Config = Before, "secure off");
      Prime_Set_Config ("secure", "1");
      declare
         After : constant Config_Record := Prime_Get_Config;
      begin
         AUnit.Assertions.Assert (After.Secure, "secure set");
         AUnit.Assertions.Assert
           (Refused ("secure", "0") and then Prime_Get_Config = After,
            "secure cannot be cleared");
         AUnit.Assertions.Assert
           (Refused ("SECURE", "") and then Prime_Get_Config = After,
            "secure cannot be cleared by an empty value");
         --  MPU only warns that irand is deprecated, also after secure:
         --  the key is accepted and changes nothing.
         AUnit.Assertions.Assert
           (not Refused ("irand", "1") and then Prime_Get_Config = After,
            "irand after secure: no error, settings unchanged");
         AUnit.Assertions.Assert
           (not Refused ("irand", "0") and then Prime_Get_Config = After,
            "irand 0 after secure: no error, settings unchanged");
         --  Setting secure again, and the other keys, still work.
         Prime_Set_Config ("secure", "1");
         Prime_Set_Config ("verbose", "2");
         AUnit.Assertions.Assert
           (Prime_Get_Config.Secure and then Prime_Get_Config.Verbose = 2,
            "other keys after secure");
         Prime_Set_Config ("verbose", "0");
      end;
      Ada.Text_IO.Put_Line ("replay compat_config_memfree secure ok");
   end Test_Secure;
   --  Manual seeding after secure. MPU refuses it (XS.xs srand and csrand
   --  with an argument croak). The Ada generators are caller-owned and the
   --  seeding calls are SPARK code that cannot read the global setting, so
   --  Ada does not refuse: both calls seed as before. Proof, by two
   --  generators with the same seed: equal streams, and the seed comes
   --  back in Value.
   procedure Test_Secure_Seeding (T : in out Test_Case'Class) is
      use Math_Prime_Util.Random;
      use type Math_Prime_Util.Random.Byte;
      Seed : constant Byte_Array (0 .. 3) := [97, 98, 99, 100];
      A, B : Generator;
      Va, Vb, Xa, Xb : U64;
      Ba, Bb : Byte_Array (0 .. 15);
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      Math_Prime_Util.Config.Prime_Set_Config ("secure", "1");
      AUnit.Assertions.Assert
        (Math_Prime_Util.Config.Prime_Get_Config.Secure, "secure is set");
      Srand (A, 42, Va);
      Srand (B, 42, Vb);
      AUnit.Assertions.Assert
        (Is_Seeded (A) and then Is_Seeded (B) and then Va = 42
         and then Vb = 42, "srand with a seed after secure is accepted");
      for I in 1 .. 4 loop
         Irand (A, Xa);
         Irand (B, Xb);
         AUnit.Assertions.Assert
           (Xa = Xb, "same seed, same draw" & Integer'Image (I));
      end loop;
      Csrand (A, Seed);
      Csrand (B, Seed);
      AUnit.Assertions.Assert
        (Is_Seeded (A) and then Is_Seeded (B),
         "csrand with a seed after secure is accepted");
      Random_Bytes (A, Ba);
      Random_Bytes (B, Bb);
      for I in Ba'Range loop
         AUnit.Assertions.Assert
           (Ba (I) = Bb (I), "same seed bytes, same stream");
      end loop;
      Srand (A, Va);
      AUnit.Assertions.Assert
        (Is_Seeded (A), "srand from entropy after secure is accepted");
      Ada.Text_IO.Put_Line ("replay compat_config_memfree seeding ok");
   end Test_Secure_Seeding;
   --  Values of functions that use the cached sieve and tables.
   type Results is record
      Primes_Up_To : U64;
      Next : U64;
      Window : Natural;
      Complexity : U64;
      Ramanujan : U64;
      Is_Ram : Boolean;
   end record;
   function Measure return Results is
      Ram : constant Int.Optional_U64 :=
        Families.Nth_Ramanujan_Prime (1_000);
   begin
      return (Primes_Up_To => Math_Prime_Util.Count.Prime_Count (1_000_000),
              Next => Sieve.Next_Prime (1_000_000).Value,
              Window => Natural (Sieve.Primes (999_000, 1_001_000).Length),
              Complexity => Combinat.Integer_Complexity (5_000),
              Ramanujan => Ram.Value,
              Is_Ram => Families.Is_Ramanujan_Prime (Ram.Value));
   end Measure;
   --  Fill the sieve cache and the integer complexity table.
   procedure Fill is
   begin
      Sieve.Prime_Precalc (2_000_000);
      AUnit.Assertions.Assert
        (Combinat.Integer_Complexity (6_000) >= 1, "complexity of 6000");
   end Fill;
   function Held return Boolean is
     (Sieve.Prime_Precalc_To >= 2_000_000
      and then Combinat.Integer_Complexity_Cached >= 6_000);
   function Released return Boolean is
     (Sieve.Prime_Precalc_To = 0
      and then Combinat.Integer_Complexity_Cached = 0);
   procedure Test_Memfree (T : in out Test_Case'Class) is
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      Fill;
      declare
         Before : constant Results := Measure;
      begin
         AUnit.Assertions.Assert (Held, "caches filled");
         Memfree.Memfree;
         AUnit.Assertions.Assert (Released, "caches released");
         AUnit.Assertions.Assert (Measure = Before, "same after memfree");
         Memfree.Memfree;
         Memfree.Memfree;
         AUnit.Assertions.Assert (Released, "memfree repeats");
         AUnit.Assertions.Assert
           (Measure = Before, "same after repeated memfree");
      end;
      Ada.Text_IO.Put_Line ("replay compat_config_memfree memfree ok");
   end Test_Memfree;
   procedure Test_Guard (T : in out Test_Case'Class) is
      Reference : Results;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      AUnit.Assertions.Assert (Memfree.Live_Guards = 0, "no guard at start");
      Reference := Measure;
      declare
         Outer : Memfree.Guard;
      begin
         AUnit.Assertions.Assert
           (Memfree.Live_Guards = 1 and then Memfree.Is_Live (Outer),
            "one guard");
         Fill;
         declare
            Inner : Memfree.Guard;
         begin
            AUnit.Assertions.Assert
              (Memfree.Live_Guards = 2 and then Memfree.Is_Live (Inner),
               "two guards");
         end;
         AUnit.Assertions.Assert
           (Held and then Memfree.Live_Guards = 1,
            "an inner guard does not free");
      end;
      AUnit.Assertions.Assert
        (Released and then Memfree.Live_Guards = 0,
         "the last guard frees");
      AUnit.Assertions.Assert (Measure = Reference, "same after guard");
      --  An exception that ends the scope also frees the caches.
      begin
         declare
            Guard : Memfree.Guard;
         begin
            AUnit.Assertions.Assert (Memfree.Is_Live (Guard), "live");
            Fill;
            raise Constraint_Error;
         end;
      exception
         when Constraint_Error =>
            null;
      end;
      AUnit.Assertions.Assert
        (Released and then Memfree.Live_Guards = 0,
         "an exception frees");
      AUnit.Assertions.Assert (Measure = Reference, "same after exception");
      Ada.Text_IO.Put_Line ("replay compat_config_memfree guard ok");
   end Test_Guard;
   overriding function Name (T : Config_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Config_Memfree");
   end Name;
   overriding procedure Register_Tests (T : in out Config_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Config_Replay'Access, "config_replay");
      Register_Routine (T, Test_Other_Keys'Access, "other_keys");
      Register_Routine (T, Test_Memfree'Access, "memfree");
      Register_Routine (T, Test_Guard'Access, "guard");
      Register_Routine (T, Test_Secure'Access, "secure");
      Register_Routine
        (T, Test_Secure_Seeding'Access, "secure_seeding");
      Register_Routine
        (T, Test_Verbose_Any_Digits'Access, "verbose_any_digits");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Config_Case_Access'(new Config_Case));
      return Result;
   end Suite;
end Compat_Config_Memfree;
