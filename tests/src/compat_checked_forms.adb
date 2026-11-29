with AUnit.Assertions;
with AUnit.Test_Cases;
with Test_Timing;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Math_Prime_Util.Random;
with Math_Prime_Util.Random_Primes;

package body Compat_Checked_Forms is
   use Ada.Strings.Unbounded;
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Random;
   use Math_Prime_Util.Random_Primes;
   use type U64;
   use type Int.I128;

   --  AGENTS.md rule 8: a time limit is a limit on the processor time of
   --  the test process (Test_Timing.Limit_Seconds); each measured time is
   --  printed.

   type Checked_Case is new Test_Case with null record;
   type Checked_Case_Access is access all Checked_Case;
   overriding function Name (T : Checked_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Checked_Case);

   type Kind is
     (Nbit, Ndigit, Safe, Semiprime, Unrestricted, Maurer, Proven,
      Shawe_Taylor);

   --  The native size range of each procedure (its precondition).
   function Low (K : Kind) return Natural is
     (case K is
         when Ndigit => 1,
         when Safe | Unrestricted => 3,
         when Semiprime => 4,
         when others => 2);
   function High (K : Kind) return Natural is
     (if K = Ndigit then 19 else 64);

   function Image (V : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (V), Ada.Strings.Both));

   procedure Report (What : String; Start : Test_Timing.Stopwatch);
   procedure Report (What : String; Start : Test_Timing.Stopwatch) is
      Processor : constant Duration := Test_Timing.Processor_Seconds (Start);
   begin
      Ada.Text_IO.Put_Line
        ("timing checked forms " & What & " seconds=" &
         Ada.Strings.Fixed.Trim
           (Duration'Image (Test_Timing.Wall_Seconds (Start)),
            Ada.Strings.Both)
         & " processor seconds=" &
         Ada.Strings.Fixed.Trim (Duration'Image (Processor),
                                 Ada.Strings.Both));
      Assert (Processor < Test_Timing.Limit_Seconds,
              What & " stays under the processor time limit");
   end Report;

   function Decode (S : String) return Byte_Array is
     ([for I in 1 .. S'Length / 2 => Byte'Value
       ("16#" & S (S'First + 2 * (I - 1) .. S'First + 2 * I - 1) & "#")]);

   procedure Run_Checked
     (K : Kind; G : in out Generator; Size : Natural;
      Value : out Int.Optional_U64)
     with Pre => Is_Seeded (G);
   procedure Run_Checked
     (K : Kind; G : in out Generator; Size : Natural;
      Value : out Int.Optional_U64) is
   begin
      case K is
         when Nbit => Random_Nbit_Prime_Checked (G, Size, Value);
         when Ndigit => Random_Ndigit_Prime_Checked (G, Size, Value);
         when Safe => Random_Safe_Prime_Checked (G, Size, Value);
         when Semiprime => Random_Semiprime_Checked (G, Size, Value);
         when Unrestricted =>
            Random_Unrestricted_Semiprime_Checked (G, Size, Value);
         when Maurer => Random_Maurer_Prime_Checked (G, Size, Value);
         when Proven => Random_Proven_Prime_Checked (G, Size, Value);
         when Shawe_Taylor =>
            Random_Shawe_Taylor_Prime_Checked (G, Size, Value);
      end case;
   end Run_Checked;

   procedure Run_Plain
     (K : Kind; G : in out Generator; Size : Natural; Value : out U64)
     with Pre => Is_Seeded (G) and then Size in Low (K) .. High (K);
   procedure Run_Plain
     (K : Kind; G : in out Generator; Size : Natural; Value : out U64) is
   begin
      case K is
         when Nbit => Random_Nbit_Prime (G, Size, Value);
         when Ndigit => Random_Ndigit_Prime (G, Size, Value);
         when Safe => Random_Safe_Prime (G, Size, Value);
         when Semiprime => Random_Semiprime (G, Size, Value);
         when Unrestricted => Random_Unrestricted_Semiprime (G, Size, Value);
         when Maurer => Random_Maurer_Prime (G, Size, Value);
         when Proven => Random_Proven_Prime (G, Size, Value);
         when Shawe_Taylor => Random_Shawe_Taylor_Prime (G, Size, Value);
      end case;
   end Run_Plain;

   --  Criterion 1: sizes out of range are undefined, raise nothing, and the
   --  generator stays where a copy (same seed, no call) is.
   procedure Check_Out_Of_Range (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seed : constant Byte_Array (0 .. 39) := [others => 7];
      Sizes : constant array (Positive range <>) of Natural :=
        [0, 1, 2, 3, 20, 65, 66, 100, 128, 1000];
      G, H : Generator;
      V : Int.Optional_U64;
      A, B : U64;
      Tried : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for K in Kind loop
         for I in Sizes'Range loop
            declare
               S : constant Natural := Sizes (I);
            begin
               if S < Low (K) or else S > High (K) or else S = 65 then
                  Csrand (G, Seed);
                  Csrand (H, Seed);
                  Run_Checked (K, G, S, V);
                  Assert (not V.Defined,
                          Kind'Image (K) & " size" & S'Image & " undefined");
                  Irand64 (G, A);
                  Irand64 (H, B);
                  Assert (A = B, Kind'Image (K) & " size" & S'Image &
                            " left the generator state unchanged");
                  Tried := Tried + 1;
               end if;
            end;
         end loop;
      end loop;
      Assert (Tried > 0, "out of range sizes were tried");
      --  Bits = 65 for every checked procedure, as the row names it.
      for K in Kind loop
         Csrand (G, Seed);
         Csrand (H, Seed);
         Run_Checked (K, G, 65, V);
         Assert (not V.Defined, Kind'Image (K) & " 65 undefined");
         Irand64 (G, A);
         Irand64 (H, B);
         Assert (A = B, Kind'Image (K) & " 65 state unchanged");
      end loop;
      Report ("out of range sizes" & Tried'Image, Start);
   end Check_Out_Of_Range;

   --  Criterion 2: every size in range, for the seeds of the rows of
   --  random.tsv, gives the value of the current procedure for the same
   --  seed, and the generator ends in the same state.
   procedure Check_Fixture_Sizes (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : constant Case_Vectors.Vector := Load ("random");
      Compared, Matched_Rows : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Case_Record := Cases.Element (I);
            F : constant String := To_String (C.Func);
            K : Kind;
            Is_Row : Boolean := True;
            Size : U64 := 0;
         begin
            if F = "random_nbit_prime" then
               K := Nbit;
            elsif F = "random_ndigit_prime" then
               K := Ndigit;
            elsif F = "random_safe_prime" then
               K := Safe;
            elsif F = "random_semiprime" then
               K := Semiprime;
            elsif F = "random_unrestricted_semiprime" then
               K := Unrestricted;
            else
               K := Nbit;
               Is_Row := False;
            end if;
            if Is_Row
              and then Parse_U64 (To_String (C.Args.Element (2)), Size)
              and then Size >= U64 (Low (K))
              and then Size <= U64 (High (K))
            then
               declare
                  Seed : constant Byte_Array :=
                    Decode (To_String (C.Args.Element (1)));
                  G, H : Generator;
                  V : Int.Optional_U64;
                  P, A, B : U64;
               begin
                  Csrand (G, Seed);
                  Csrand (H, Seed);
                  Run_Checked (K, G, Natural (Size), V);
                  Run_Plain (K, H, Natural (Size), P);
                  Assert (V.Defined and then V.Value = P,
                          F & " row" & C.Line_Number'Image &
                            " checked equals current procedure");
                  if not C.Error then
                     Assert (Image (V.Value) = To_String (C.Result),
                             F & " row" & C.Line_Number'Image &
                               " equals the fixture row");
                     Matched_Rows := Matched_Rows + 1;
                  end if;
                  Irand64 (G, A);
                  Irand64 (H, B);
                  Assert (A = B, F & " row" & C.Line_Number'Image &
                            " same generator state");
                  Compared := Compared + 1;
               end;
            end if;
         end;
      end loop;
      Assert (Compared > 0 and then Matched_Rows > 0, "fixture rows used");
      Report ("fixture rows compared" & Compared'Image & " matched" &
                Matched_Rows'Image, Start);
   end Check_Fixture_Sizes;

   --  Criterion 2 for the procedures with no random.tsv rows (Maurer,
   --  Proven, Shawe_Taylor) and all other procedures: each size in range
   --  for several seeds equals the current procedure.
   procedure Check_All_Sizes (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      G, H : Generator;
      V : Int.Optional_U64;
      P, A, B : U64;
      Compared : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for K in Kind loop
         for S in Low (K) .. High (K) loop
            for Fill in Byte range 0 .. 2 loop
               declare
                  Seed : constant Byte_Array (0 .. 39) := [others => Fill];
               begin
                  Csrand (G, Seed);
                  Csrand (H, Seed);
                  Run_Checked (K, G, S, V);
                  Run_Plain (K, H, S, P);
                  Assert (V.Defined and then V.Value = P,
                          Kind'Image (K) & " size" & S'Image & " value");
                  Irand64 (G, A);
                  Irand64 (H, B);
                  Assert (A = B, Kind'Image (K) & " size" & S'Image &
                            " state");
                  Compared := Compared + 1;
               end;
            end loop;
         end loop;
      end loop;
      Report ("all sizes compared" & Compared'Image, Start);
   end Check_All_Sizes;

   function Signed_Input (Text : String; V : out Modular.I128) return Boolean;
   function Signed_Input (Text : String; V : out Modular.I128) return Boolean
   is
      Negative : constant Boolean :=
        Text'Length > 0 and then Text (Text'First) = '-';
      Magnitude : U64;
   begin
      V := 0;
      if not Parse_U64
        ((if Negative then Text (Text'First + 1 .. Text'Last) else Text),
         Magnitude)
      then
         return False;
      end if;
      V := (if Negative then -Modular.I128 (Magnitude)
            else Modular.I128 (Magnitude));
      return True;
   end Signed_Input;

   --  Criterion 3: N = 0 is undefined for every A.
   procedure Check_Primroot_Zero (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      R : Modular.Optional_Boolean;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for A in Modular.I128 range -5 .. 300 loop
         R := Modular.Is_Primitive_Root_Checked (A, 0);
         Assert (not R.Defined, "undefined at N = 0, A =" & A'Image);
      end loop;
      R := Modular.Is_Primitive_Root_Checked (Modular.I128'First, 0);
      Assert (not R.Defined, "undefined at N = 0, smallest A");
      R := Modular.Is_Primitive_Root_Checked (Modular.I128'Last, 0);
      Assert (not R.Defined, "undefined at N = 0, largest A");
      Report ("primitive root N = 0", Start);
   end Check_Primroot_Zero;

   --  Criterion 4: every row of arith.tsv for is_primitive_root with N > 0.
   procedure Check_Primroot_Rows (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("arith"), "is_primitive_root");
      Compared, Zero_Rows, Skipped : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Case_Record := Cases.Element (I);
            A : Modular.I128;
            N : U64;
            R : Modular.Optional_Boolean;
         begin
            if Natural (C.Args.Length) = 2
              and then Signed_Input (To_String (C.Args.Element (1)), A)
              and then Parse_U64 (To_String (C.Args.Element (2)), N)
            then
               R := Modular.Is_Primitive_Root_Checked (A, N);
               if N = 0 then
                  Assert (not R.Defined, "row" & C.Line_Number'Image &
                            " undefined at N = 0");
                  Zero_Rows := Zero_Rows + 1;
               else
                  Assert (R.Defined, "row" & C.Line_Number'Image &
                            " defined");
                  Assert ((if R.Value then "1" else "0") =
                            To_String (C.Result),
                          "row" & C.Line_Number'Image & " equals the row");
                  Compared := Compared + 1;
               end if;
            else
               Skipped := Skipped + 1;
            end if;
         end;
      end loop;
      Assert (Compared > 0, "rows compared");
      Ada.Text_IO.Put_Line
        ("checked forms primitive root rows compared" & Compared'Image &
         " zero modulus" & Zero_Rows'Image & " skipped" & Skipped'Image);
      Report ("primitive root rows", Start);
   end Check_Primroot_Rows;

   --  Independent proof: for N in 1 .. 300 and A in 0 .. N - 1, the checked
   --  result is defined and is True exactly when A is coprime to N and the
   --  multiplicative order of A modulo N (found by repeated multiplication)
   --  equals the number of integers in 1 .. N coprime to N (the totient).
   procedure Check_Primroot_Order (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cases : Natural := 0;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for N in U64 range 1 .. 300 loop
         declare
            Phi : U64 := 0;
         begin
            for J in U64 range 1 .. N loop
               if Int.Gcd (J, N) = 1 then
                  Phi := Phi + 1;
               end if;
            end loop;
            for A in U64 range 0 .. N - 1 loop
               declare
                  Expected : Boolean := False;
                  R : constant Modular.Optional_Boolean :=
                    Modular.Is_Primitive_Root_Checked (Modular.I128 (A), N);
               begin
                  if Int.Gcd (A, N) = 1 then
                     declare
                        X : U64 := A mod N;
                        Order : U64 := 1;
                     begin
                        while X /= 1 mod N loop
                           X := (X * A) mod N;
                           Order := Order + 1;
                        end loop;
                        Expected := Order = Phi;
                     end;
                  end if;
                  Assert (R.Defined and then R.Value = Expected,
                          "order of" & A'Image & " modulo" & N'Image);
                  Cases := Cases + 1;
               end;
            end loop;
         end;
      end loop;
      Report ("primitive root order proof" & Cases'Image, Start);
   end Check_Primroot_Order;

   overriding function Name (T : Checked_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Checked_Forms");
   end Name;

   overriding procedure Register_Tests (T : in out Checked_Case) is
   begin
      Registration.Register_Routine
        (T, Check_Out_Of_Range'Access, "random primes out of range");
      Registration.Register_Routine
        (T, Check_Fixture_Sizes'Access, "random primes fixture sizes");
      Registration.Register_Routine
        (T, Check_All_Sizes'Access, "random primes all sizes");
      Registration.Register_Routine
        (T, Check_Primroot_Zero'Access, "primitive root N = 0");
      Registration.Register_Routine
        (T, Check_Primroot_Rows'Access, "primitive root rows");
      Registration.Register_Routine
        (T, Check_Primroot_Order'Access, "primitive root order proof");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Checked_Case_Access'(new Checked_Case));
      return Result;
   end Suite;
end Compat_Checked_Forms;
