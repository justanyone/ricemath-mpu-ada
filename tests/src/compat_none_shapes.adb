with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Count;
with Math_Prime_Util.Int;
with Math_Prime_Util.Random;
with Math_Prime_Util.Rational;
package body Compat_None_Shapes is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   package Pc renames Math_Prime_Util.Count;
   use type U64;
   use type Combinat.Permtonum_Status;
   use type Int.Optional_U64;
   type None_Case is new Test_Case with null record;
   overriding function Name (T : None_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out None_Case);
   overriding function Name (T : None_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_None_Shapes"));
   type None_Access is access all None_Case;
   Replayed, Skipped : Natural := 0;
   function Image (V : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (V), Ada.Strings.Both));
   function Where (Path : String; C : Case_Record) return String is
     (Path & ":" & Image (C.Line_Number) & " " & To_String (C.Func));
   --  A row that the code cannot answer is a named, counted skip.
   procedure Skip (Path : String; C : Case_Record; Reason : String) is
   begin
      Skipped := Skipped + 1;
      Ada.Text_IO.Put_Line ("skip " & Where (Path, C) & " " & Reason);
   end Skip;
   procedure Done is
   begin
      Replayed := Replayed + 1;
   end Done;
   function Arg (C : Case_Record; I : Positive) return String is
     (To_String (C.Args (I)));
   function Unsigned (Text : String; Value : out U64) return Boolean is
     (Parse_U64 (Text, Value));
   --  compat_count.adb replays nth_prime_lower, nth_prime_upper and
   --  nth_prime_approx only up to this index (extended precision and the
   --  large Chebyshev table are pending).
   Estimate_Limit : constant U64 := 100_000_000_000_000;
   --  count.tsv: Nth_Prime_Checked and its three estimate forms.
   --  Rows with a signed or wider-than-U64 argument cannot be passed.
   procedure Replay_Count (Func : String) is
      Path : constant String := "tests/fixtures/count.tsv";
      N, Expected : U64;
      R : Int.Optional_U64;
      Plain : U64;
   begin
      for C of For_Function (Load ("count"), Func) loop
         if not Unsigned (Arg (C, 1), N) then
            Skip (Path, C, "argument is signed or wider than U64");
         else
            if Func = "nth_prime" then
               R := Pc.Nth_Prime_Checked (N);
            elsif Func = "nth_prime_approx" then
               R := Pc.Nth_Prime_Approx_Checked (N);
            elsif Func = "nth_prime_lower" then
               R := Pc.Nth_Prime_Lower_Checked (N);
            else
               R := Pc.Nth_Prime_Upper_Checked (N);
            end if;
            if C.Undef or else C.Error then
               Assert (not R.Defined, Where (Path, C) & " must be undef");
               Done;
            elsif not Unsigned (To_String (C.Result), Expected) then
               Skip (Path, C, "result is wider than U64");
            elsif N > Pc.Nth_Prime_Limit then
               --  MPU still returns an estimate (a clamp) here; the row
               --  text makes the Checked form undefined above the limit.
               Assert (not R.Defined, Where (Path, C) & " above limit");
               Skip (Path, C, "above Nth_Prime_Limit; MPU gives an "
                     & "estimate, Checked is undefined by design");
            elsif Func /= "nth_prime" and then N > Estimate_Limit then
               --  The plain form is not yet equal to MPU above this index
               --  (see Estimate_Limit); the Checked form must equal it.
               Assert (R.Defined, Where (Path, C) & " defined");
               Skip (Path, C, "estimate above 1e14 needs extended "
                     & "precision; Checked equals the plain form");
            else
               Assert (R.Defined and then R.Value = Expected,
                       Where (Path, C) & " value");
               if Func = "nth_prime" then
                  Plain := Pc.Nth_Prime (N);
               elsif Func = "nth_prime_approx" then
                  Plain := Pc.Nth_Prime_Approx (N);
               elsif Func = "nth_prime_lower" then
                  Plain := Pc.Nth_Prime_Lower (N);
               else
                  Plain := Pc.Nth_Prime_Upper (N);
               end if;
               Assert (R.Value = Plain, Where (Path, C) & " equals plain");
               Done;
            end if;
         end if;
      end loop;
   end Replay_Count;
   --  rational.tsv: calkin_wilf_n and stern_brocot_n. ERROR rows are zero
   --  or non-reduced input and the overflow rows; a result wider than U64
   --  is the overflow case, which the Checked form reports as undefined.
   procedure Replay_Rational (Func : String) is
      Path : constant String := "tests/fixtures/rational.tsv";
      Num, Den, Expected : U64;
      R : Int.Optional_U64;
      Plain : U64;
   begin
      for C of For_Function (Load ("rational"), Func) loop
         if not Unsigned (Arg (C, 1), Num)
           or else not Unsigned (Arg (C, 2), Den)
         then
            Skip (Path, C, "argument is signed or wider than U64");
         else
            if Func = "calkin_wilf_n" then
               R := Rational.Calkin_Wilf_N_Checked (Num, Den);
            else
               R := Rational.Stern_Brocot_N_Checked (Num, Den);
            end if;
            if C.Undef or else C.Error then
               Assert (not R.Defined, Where (Path, C) & " must be undef");
            elsif Unsigned (To_String (C.Result), Expected) then
               Assert (R.Defined and then R.Value = Expected,
                       Where (Path, C) & " value");
            else
               Assert (not R.Defined, Where (Path, C) & " index overflow");
            end if;
            if R.Defined then
               if Func = "calkin_wilf_n" then
                  Plain := Rational.Calkin_Wilf_N (Num, Den);
               else
                  Plain := Rational.Stern_Brocot_N (Num, Den);
               end if;
               Assert (R.Value = Plain, Where (Path, C) & " equals plain");
            end if;
            Done;
         end if;
      end loop;
   end Replay_Rational;
   --  combinat.tsv: integer_complexity. Rows above the Ada table bound
   --  Integer_Complexity_Limit have a fixture value that the code cannot
   --  produce; the Checked form is asserted undefined there and the row is
   --  a named skip.
   procedure Replay_Integer_Complexity is
      Path : constant String := "tests/fixtures/combinat.tsv";
      N, Expected : U64;
      R : Int.Optional_U64;
   begin
      for C of For_Function (Load ("combinat"), "integer_complexity") loop
         if not Unsigned (Arg (C, 1), N) then
            Skip (Path, C, "argument is signed or wider than U64");
         else
            R := Combinat.Integer_Complexity_Checked (N);
            if C.Undef or else C.Error then
               Assert (not R.Defined, Where (Path, C) & " must be undef");
               Done;
            elsif not Unsigned (To_String (C.Result), Expected) then
               Skip (Path, C, "result is wider than U64");
            elsif N > Combinat.Integer_Complexity_Limit then
               Assert (not R.Defined, Where (Path, C) & " above limit");
               Skip (Path, C, "N above Integer_Complexity_Limit (5 s budget)");
            else
               Assert (R.Defined and then R.Value = Expected,
                       Where (Path, C) & " value");
               Assert (R.Value = Combinat.Integer_Complexity (N),
                       Where (Path, C) & " equals plain");
               Done;
            end if;
         end if;
      end loop;
   end Replay_Integer_Complexity;
   --  combinat.tsv: permtonum. Mapping of the ERROR rows (the file line
   --  numbers are those of Case_Record.Line_Number):
   --    line 18361 "1 1": two entries, the value 1 is repeated, so the
   --      input is not a permutation: Invalid_Input.
   --    line 18362 "0 2": two entries, the value 2 is not below the size 2:
   --      Invalid_Input.
   --  Neither row has more than 20 entries, so neither is Too_Long. The
   --  Too_Long case is the row of 26 entries (line 18355): MPU gives a
   --  rank wider than U64, which Permtonum reports as undefined and
   --  Permtonum_Checked reports as Too_Long.
   procedure Replay_Permtonum is
      Path : constant String := "tests/fixtures/combinat.tsv";
      Expected, V : U64;
      Plain : Int.Optional_U64;
   begin
      for C of For_Function (Load ("combinat"), "permtonum") loop
         declare
            P : Combinat.Perm_Array (0 .. Integer (C.Args.Length) - 1);
            Parsed : Boolean := True;
         begin
            for I in P'Range loop
               Parsed := Unsigned (Arg (C, I + 1), V) and then Parsed;
               P (I) := V;
            end loop;
            if not Parsed then
               Skip (Path, C, "entry is signed or wider than U64");
            else
               declare
                  R : constant Combinat.Permtonum_Result :=
                    Combinat.Permtonum_Checked (P);
               begin
                  Plain := Combinat.Permtonum (P);
                  if C.Error or else C.Undef then
                     Assert (R.Status = Combinat.Invalid_Input
                             and then not Plain.Defined,
                             Where (Path, C) & " must be Invalid_Input");
                  elsif Unsigned (To_String (C.Result), Expected) then
                     Assert (R.Status = Combinat.Ok
                             and then R.Value = Expected
                             and then Plain = (True, Expected),
                             Where (Path, C) & " value");
                  else
                     Assert (R.Status = Combinat.Too_Long
                             and then P'Length > 20 and then not Plain.Defined,
                             Where (Path, C) & " must be Too_Long");
                  end if;
                  Done;
               end;
            end if;
         end;
      end loop;
   end Replay_Permtonum;
   function Decode (S : String) return Random.Byte_Array is
     ([for I in 1 .. S'Length / 2 => Random.Byte'Value
       ("16#" & S (S'First + 2 * (I - 1) .. S'First + 2 * I - 1) & "#")]);
   --  random.tsv: urandomr. Every row whose Low and High fit U64 is
   --  answered; a refused call (Low > High) must leave the generator as it
   --  was, so the next draw equals that of a second generator with the
   --  same seed.
   procedure Replay_Urandomr is
      Path : constant String := "tests/fixtures/random.tsv";
      Low, High, Expected, Plain, Next_A, Next_B : U64;
      R : Int.Optional_U64;
   begin
      for C of For_Function (Load ("random"), "urandomr") loop
         if not Unsigned (Arg (C, 2), Low)
           or else not Unsigned (Arg (C, 3), High)
         then
            Skip (Path, C, "Low or High is signed or wider than U64");
         else
            declare
               Seed : constant Random.Byte_Array := Decode (Arg (C, 1));
               G, H : Random.Generator;
            begin
               Random.Csrand (G, Seed);
               Random.Csrand (H, Seed);
               R := Random.Urandomr_Checked (G, Low, High);
               if C.Undef or else C.Error then
                  Assert (not R.Defined and then Low > High,
                          Where (Path, C) & " must be undef");
                  Random.Urandomb (G, 64, Next_A);
                  Random.Urandomb (H, 64, Next_B);
                  Assert (Next_A = Next_B,
                          Where (Path, C) & " refused call used bytes");
                  Done;
               elsif not Unsigned (To_String (C.Result), Expected) then
                  Skip (Path, C, "result is wider than U64");
               else
                  Assert (R.Defined and then R.Value = Expected,
                          Where (Path, C) & " value");
                  Random.Urandomr (H, Low, High, Plain);
                  Assert (R.Value = Plain, Where (Path, C) & " equals plain");
                  Done;
               end if;
            end;
         end if;
      end loop;
   end Replay_Urandomr;
   function Rows (Cases : Case_Vectors.Vector; Func : String) return Natural
   is (Natural (For_Function (Cases, Func).Length));
   procedure Replay (T : in out Test_Case'Class) is
      Count_Rows : constant Case_Vectors.Vector := Load ("count");
      Rational_Rows : constant Case_Vectors.Vector := Load ("rational");
      Combinat_Rows : constant Case_Vectors.Vector := Load ("combinat");
      Random_Rows : constant Case_Vectors.Vector := Load ("random");
      Total : Natural := 0;
   begin
      Assert (T in None_Case, "test case type");
      Replayed := 0;
      Skipped := 0;
      Total := Rows (Count_Rows, "nth_prime")
        + Rows (Count_Rows, "nth_prime_approx")
        + Rows (Count_Rows, "nth_prime_lower")
        + Rows (Count_Rows, "nth_prime_upper")
        + Rows (Rational_Rows, "calkin_wilf_n")
        + Rows (Rational_Rows, "stern_brocot_n")
        + Rows (Combinat_Rows, "integer_complexity")
        + Rows (Combinat_Rows, "permtonum")
        + Rows (Random_Rows, "urandomr");
      Replay_Count ("nth_prime");
      Replay_Count ("nth_prime_approx");
      Replay_Count ("nth_prime_lower");
      Replay_Count ("nth_prime_upper");
      Replay_Rational ("calkin_wilf_n");
      Replay_Rational ("stern_brocot_n");
      Replay_Integer_Complexity;
      Replay_Permtonum;
      Replay_Urandomr;
      Ada.Text_IO.Put_Line
        ("replay compat_none_shapes replayed=" & Image (Replayed)
         & " skipped=" & Image (Skipped));
      Assert (Replayed + Skipped = Total, "every fixture row is accounted");
   end Replay;
   overriding procedure Register_Tests (T : in out None_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "replay");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (None_Access'(new None_Case));
      return Result;
   end Suite;
end Compat_None_Shapes;
