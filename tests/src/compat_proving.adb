with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Caller;
with AUnit.Test_Fixtures;
with Fixture_Support;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Proving; use Math_Prime_Util.Proving;

package body Compat_Proving is
   use Math_Prime_Util;
   use type U64;
   use type Primality.Prime_Result;
   type Proving_Case is new AUnit.Test_Fixtures.Test_Fixture with null record;
   package Caller is new AUnit.Test_Caller (Proving_Case);
   LF : constant Character := ASCII.LF;
   Header : constant String := "[MPU - Primality Certificate]" & LF &
     "Version 1.0" & LF & LF & "Proof for:" & LF;

   function Small (N, Body_N : String) return String;
   function Small (N, Body_N : String) return String is
     (Header & "N " & N & LF & "Type Small" & LF & "N " & Body_N & LF);
   function Bls (N, Body_N, Fields : String) return String;
   function Bls (N, Body_N, Fields : String) return String is
     (Header & "N " & N & LF & LF & "Type BLS5" & LF &
      "N " & Body_N & LF & Fields);

   procedure Check (Text : String; Expected : Verify_Status; Label : String);
   procedure Check (Text : String; Expected : Verify_Status; Label : String) is
   begin
      Assert (Verify_Prime_Status (Text) = Expected, Label & " status");
      Assert (Verify_Prime (Text) = (Expected = Proven), Label & " Boolean");
   end Check;

   --  proving_factor_bounds.tsv: U64 BLS3 and Pocklington certificates and
   --  MPU's verify_prime verdict. The columns encode space as ~ and LF as |.
   function Decode (Text : String) return String;
   function Decode (Text : String) return String is
      Result : String := Text;
   begin
      for C of Result loop
         if C = '~' then
            C := ' ';
         elsif C = '|' then
            C := LF;
         end if;
      end loop;
      return Result;
   end Decode;

   --  Check every fixture row with the given verdict; Count rows must exist.
   procedure Replay
     (Verdict : Character; Expected : Verify_Status; Count : Natural;
      Label : String);
   procedure Replay
     (Verdict : Character; Expected : Verify_Status; Count : Natural;
      Label : String)
   is
      use Ada.Strings.Unbounded;
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("proving_factor_bounds"), "verify_prime");
      Seen : Natural := 0;
   begin
      for Row of Rows loop
         if To_String (Row.Result) = [1 => Verdict] then
            Check (Decode (To_String (Row.Args (1))), Expected,
                   Label & Row.Line_Number'Image);
            Seen := Seen + 1;
         end if;
      end loop;
      Assert (Seen = Count, Label & " row count" & Seen'Image);
   end Replay;

   --  The first fixture certificate of one kind that MPU accepts.
   function First_Proven (Kind : String) return String;
   function First_Proven (Kind : String) return String is
      use Ada.Strings.Unbounded;
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("proving_factor_bounds"), "verify_prime");
   begin
      for Row of Rows loop
         if To_String (Row.Result) = "1"
           and then Ada.Strings.Fixed.Index
             (Decode (To_String (Row.Args (1))), "Type " & Kind & LF) > 0
         then
            return Decode (To_String (Row.Args (1)));
         end if;
      end loop;
      raise Constraint_Error with "no fixture certificate of kind " & Kind;
   end First_Proven;

   --  Position of the first character of the value after the Which-th
   --  Marker, and of the last character of that line.
   procedure Value_Span
     (Text, Marker : String; Which : Positive; First, Last : out Positive);
   procedure Value_Span
     (Text, Marker : String; Which : Positive; First, Last : out Positive)
   is
      From : Positive := Text'First;
      Found : Natural := 0;
   begin
      for K in 1 .. Which loop
         Found := Ada.Strings.Fixed.Index (Text, Marker, From);
         Assert (Found > 0, "marker " & Marker);
         From := Found + 1;
      end loop;
      First := Found + Marker'Length;
      Last := Ada.Strings.Fixed.Index (Text, [1 => LF], First) - 1;
   end Value_Span;

   --  Replace the value after the Which-th Marker.
   function Set_Value
     (Text, Marker : String; Which : Positive; Value : String) return String;
   function Set_Value
     (Text, Marker : String; Which : Positive; Value : String) return String
   is
      First, Last : Positive;
   begin
      Value_Span (Text, Marker, Which, First, Last);
      return Text (Text'First .. First - 1) & Value
        & Text (Last + 1 .. Text'Last);
   end Set_Value;

   --  Change the last digit of the value after the Which-th Marker: to
   --  the next digit, or to a letter.
   function Change_Digit
     (Text, Marker : String; Which : Positive; Letter : Boolean)
      return String;
   function Change_Digit
     (Text, Marker : String; Which : Positive; Letter : Boolean)
      return String
   is
      First, Last : Positive;
      Old : Character;
   begin
      Value_Span (Text, Marker, Which, First, Last);
      Old := Text (Last);
      return Text (Text'First .. Last - 1)
        & (if Letter then 'x'
           elsif Old = '9' then '8'
           else Character'Val (Character'Pos (Old) + 1))
        & Text (Last + 1 .. Text'Last);
   end Change_Digit;

   procedure Fixture_Proofs (Unused_T : in out Proving_Case);
   procedure Fixture_Proofs (Unused_T : in out Proving_Case) is
   begin
      Replay ('1', Proven, 39, "accepted fixture");
   end Fixture_Proofs;

   procedure Failed_Proofs (Unused_T : in out Proving_Case);
   procedure Failed_Proofs (Unused_T : in out Proving_Case) is
   begin
      Replay ('0', Not_Proven, 38, "refused fixture");
   end Failed_Proofs;

   --  Changed digits and other edits of one valid certificate per kind.
   procedure Changed_For (Kind : String);
   procedure Changed_For (Kind : String) is
      Good : constant String := First_Proven (Kind);
      Tag : constant String := Kind & " ";
      Large : constant String := "18446744073709551616";
   begin
      Check (Good, Proven, Tag & "unchanged");
      --  A failed proof: Q no longer divides N - 1, or N differs.
      Check (Change_Digit (Good, LF & "Q ", 1, False),
             Not_Proven, Tag & "Q digit");
      Check (Change_Digit (Good, LF & "N ", 2, False),
             Not_Proven, Tag & "proof N digit");
      Check (Set_Value (Good, LF & "N ", 2, "-5"),
             Not_Proven, Tag & "negative proof N");
      Check (Set_Value (Good, LF & "Q ", 1, "-5"),
             Not_Proven, Tag & "negative Q");
      Check (Set_Value (Good, LF & "Q ", 1, "0"),
             Not_Proven, Tag & "zero Q");
      --  A parse failure: a letter inside a number.
      Check (Change_Digit (Good, LF & "Q ", 1, True),
             Malformed, Tag & "Q letter");
      Check (Change_Digit (Good, LF & "A ", 1, True),
             Malformed, Tag & "A letter");
      Check (Change_Digit (Good, LF & "N ", 2, True),
             Malformed, Tag & "proof N letter");
      Check (Change_Digit (Good, LF & "N ", 1, True),
             Malformed, Tag & "candidate letter");
      Check (Set_Value (Good, LF & "A ", 1, "--5"),
             Malformed, Tag & "double sign");
      Check (Set_Value (Good, LF & "A ", 1, "5 5"),
             Malformed, Tag & "two numbers");
      --  Integers above U64 are outside the native proofs.
      Check (Set_Value (Good, LF & "Q ", 1, Large),
             Unsupported, Tag & "Q above U64");
      Check (Set_Value (Good, LF & "A ", 1, "-" & Large),
             Unsupported, Tag & "A above U64");
      --  Block layout: each of N, Q and A exactly once, nothing else.
      Check (Good & "A 3" & LF, Malformed, Tag & "repeated A");
      Check (Good & "extra" & LF, Malformed, Tag & "extra line");
      Check (Good & "----" & LF, Malformed, Tag & "BLS5 terminator");
      Check (Good & "Q[1] 5" & LF, Malformed, Tag & "indexed Q");
      Check (Good (Good'First ..
                   Ada.Strings.Fixed.Index (Good, LF & "A ")),
             Malformed, Tag & "missing A");
   end Changed_For;

   procedure Changed_Digits (Unused_T : in out Proving_Case);
   procedure Changed_Digits (Unused_T : in out Proving_Case) is
   begin
      Changed_For ("BLS3");
      Changed_For ("Pocklington");
   end Changed_Digits;

   procedure Outcomes (Unused_T : in out Proving_Case);
   procedure Outcomes (Unused_T : in out Proving_Case) is
      Edges : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 3, 4, 2 ** 32 - 1, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63 + 1, U64'Last,
         18_446_744_073_709_551_557];
      Large : constant String := "18446744073709551616";
      Shifted : String (Integer'Last - Header'Length + 1 .. Integer'Last);
   begin
      --  Replay compat_primality's native certificate and BLS5 cases.
      for N of Edges loop
         Check (Prime_Certificate (N),
           (if Primality.Is_Prime (N) = 2 then Proven else Malformed),
           "native edge" & N'Image);
      end loop;
      Check (Small ("2", "2"), Proven, "Small prime");
      Check (Small ("9", "9"), Not_Proven, "Small composite");
      Check (Small ("3", "2"), Not_Proven, "candidate mismatch");
      Check (Small (Large, "2"), Unsupported, "non-native candidate");
      Check (Small ("2", Large), Unsupported, "non-native proof");
      Check (Header & "N -2" & LF, Malformed, "signed candidate");
      Check ("garbage", Malformed, "bad header");
      Check ("", Malformed, "empty certificate");
      Check (Header, Malformed, "incomplete certificate");
      Check (Header & "N 2" & LF & "Type UNKNOWN" & LF,
             Unsupported, "unknown kind");
      Check (Header & "N 2" & LF & "invalid kind" & LF,
             Malformed, "missing Type keyword");
      Check (Bls ("101", "101", "----" & LF), Proven, "partial factors");
      Check (Bls ("13", "13", "----" & LF), Proven, "F above sqrt");
      Check (Bls ("101", "101", "Q[1] 5" & LF & "----" & LF),
             Proven, "complete factors");
      Check (Bls ("101", "101", ""), Malformed, "missing terminator");
      Check (Bls ("101", "103", "----"), Not_Proven, "BLS mismatch");
      Check (Bls ("101", "101", "Q[1] 25" & LF & "----"),
             Not_Proven, "composite factor");
      Check (Bls ("101", "101", "Q[1] 3" & LF & "----"),
             Not_Proven, "nondividing factor");
      Check (Bls ("101", "101", "Q[2] 5" & LF & "----"),
             Malformed, "missing index");
      Check (Bls ("101", "101", "Q[1] 2" & LF & "----"),
             Not_Proven, "duplicate factor");
      Check (Bls ("101", "101", "A[0] 1" & LF & "----"),
             Not_Proven, "witness range");
      Check (Bls ("101", "101", "A[0] 4" & LF & "----"),
             Not_Proven, "witness gcd");
      Check (Bls ("127", "127", "----"), Not_Proven, "insufficient factors");
      Check (Bls ("101", "101", "Q[999999999999999999999999] 5" & LF &
             "----"), Unsupported, "index overflow");
      Check (Bls ("101", "101", "Q[1" & LF & "----"),
             Malformed, "malformed field");
      Check (Bls ("101", "101", "Q[1] " & Large & LF & "----"),
             Unsupported, "factor overflow");
      Check (Bls ("101", "101", "A[0] " & Large & LF & "----"),
             Unsupported, "witness overflow");
      Check (Small (Large & "x", "2"), Malformed, "invalid decimal");
      Check (Small ("0", "0"), Not_Proven, "zero");
      Check (Small ("1", "1"), Not_Proven, "one");
      Check (Small ("18446744073709551615", "18446744073709551615"),
             Not_Proven, "U64 maximum");
      Check (Small ("340282366920938463463374607431768211455", "2"),
             Unsupported, "U128 maximum");
      Check (Bls ("91", "91", "----"), Not_Proven, "composite BLS5");
      Check (Bls ("101", "101", "A[0] 101" & LF & "----"),
             Not_Proven, "witness at modulus");
      Check (Bls ("101", "101", "A[0] 2" & LF & "A[0] 2" & LF &
             "----"), Malformed, "duplicate witness");
      Check (Bls ("101", "101", "A[1] 2" & LF & "----"),
             Malformed, "witness without factor");
      Check (Bls ("101", "101", "Q[64] 5" & LF & "----"),
             Malformed, "index outside proof array");
      Check (Bls ("101", "101", "Q[x] 5" & LF & "----"),
             Malformed, "invalid index");
      Check (Bls ("101", "101", "Q[1] x" & LF & "----"),
             Malformed, "invalid factor");
      Check (Bls ("101", "101", "----" & LF & "----"),
             Malformed, "extra proof data");
      Check (Small ("2", "2") & "extra", Malformed, "Small extra data");
      Check (Header & "N 2" & LF & "Type" & LF, Malformed, "missing kind");
      Check (Header & "N 2" & LF & "Type Small" & LF,
             Malformed, "missing proof N");
      Check (Small ("2x", "2"), Malformed, "invalid candidate");
      Check (Small ("2", "x"), Malformed, "invalid proof candidate");
      Shifted := Header;
      Check (Shifted, Malformed, "String upper bound");
      Check (" " & ASCII.HT & ASCII.CR, Malformed, "only whitespace");
      Check ("# comment" & LF & Prime_Certificate (2), Proven, "comment");
   end Outcomes;

   procedure Generated (Unused_T : in out Proving_Case);
   procedure Generated (Unused_T : in out Proving_Case) is
      Count : Natural := 0;
   begin
      for N in U64 range 2 .. 4_999 loop
         if Primality.Is_Prime (N) = 2 then
            Check (Prime_Certificate (N), Proven, "generated" & N'Image);
            Count := Count + 1;
         end if;
      end loop;
      Assert (Count = 669, "all primes below 5000");
   end Generated;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Caller.Create ("proving outcomes", Outcomes'Access));
      Result.Add_Test (Caller.Create ("proving generated", Generated'Access));
      Result.Add_Test
        (Caller.Create ("proving fixture proofs", Fixture_Proofs'Access));
      Result.Add_Test
        (Caller.Create ("proving failed proofs", Failed_Proofs'Access));
      Result.Add_Test
        (Caller.Create ("proving changed digits", Changed_Digits'Access));
      return Result;
   end Suite;
end Compat_Proving;
