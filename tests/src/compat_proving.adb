with Ada.Characters.Handling;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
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
     (Family : String; Verdict : Character; Expected : Verify_Status;
      Count : Natural; Label : String);
   procedure Replay
     (Family : String; Verdict : Character; Expected : Verify_Status;
      Count : Natural; Label : String)
   is
      use Ada.Strings.Unbounded;
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load (Family), "verify_prime");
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
   function First_Proven (Family, Kind : String) return String;
   function First_Proven (Family, Kind : String) return String is
      use Ada.Strings.Unbounded;
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load (Family), "verify_prime");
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
      Replay ("proving_factor_bounds", '1', Proven, 39, "accepted fixture");
   end Fixture_Proofs;

   procedure Failed_Proofs (Unused_T : in out Proving_Case);
   procedure Failed_Proofs (Unused_T : in out Proving_Case) is
   begin
      Replay ("proving_factor_bounds", '0', Not_Proven, 38,
              "refused fixture");
   end Failed_Proofs;

   --  Changed digits and other edits of one valid certificate per kind.
   procedure Changed_For (Kind : String);
   procedure Changed_For (Kind : String) is
      Good : constant String :=
        First_Proven ("proving_factor_bounds", Kind);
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

   --  The fixture families that hold verify_prime certificates.
   function Family_Name (Index : Positive) return String is
     (case Index is
         when 1 => "bigint_proving",
         when 2 => "proving_factor_bounds",
         when others => "proving_bls15_lucas");

   --  The certificate text of one verify_prime fixture row; an empty
   --  argument column is the empty certificate.
   function Certificate_Of (Row : Fixture_Support.Case_Record) return String;
   function Certificate_Of (Row : Fixture_Support.Case_Record) return String
   is
      use Ada.Strings.Unbounded;
   begin
      return (if Row.Args.Is_Empty then ""
              else Decode (To_String (Row.Args (1))));
   end Certificate_Of;

   --  The integer of the "Proof for:" block, or "" when the text has none.
   function Header_Integer (Certificate : String) return String;
   function Header_Integer (Certificate : String) return String is
      Marker : constant String := "Proof for:" & LF & "N ";
      Start : constant Natural :=
        Ada.Strings.Fixed.Index (Certificate, Marker);
      Stop : Natural;
   begin
      if Start = 0 then
         return "";
      end if;
      Stop := Ada.Strings.Fixed.Index
        (Certificate, [1 => LF], Start + Marker'Length);
      return Certificate (Start + Marker'Length ..
                          (if Stop = 0 then Certificate'Last else Stop - 1));
   end Header_Integer;

   --  True for a decimal integer that does not fit U64: the native
   --  verifier cannot take it (MPUADA-BIG-PROVING-AND-RANDOM).
   function Above_U64 (Text : String) return Boolean;
   function Above_U64 (Text : String) return Boolean is
      Ignored : U64;
   begin
      return Text'Length > 0
        and then (for all C of Text => C in '0' .. '9')
        and then not Fixture_Support.Parse_U64 (Text, Ignored);
   end Above_U64;

   --  The kind name of the Type line, upper case, or "" without one.
   function Kind_Of (Certificate : String) return String;
   function Kind_Of (Certificate : String) return String is
      Marker : constant String := LF & "Type ";
      Start : constant Natural :=
        Ada.Strings.Fixed.Index (Certificate, Marker);
      Stop : Natural;
   begin
      if Start = 0 then
         return "";
      end if;
      Stop := Ada.Strings.Fixed.Index
        (Certificate, [1 => LF], Start + Marker'Length);
      return Ada.Characters.Handling.To_Upper
        (Certificate (Start + Marker'Length ..
                      (if Stop = 0 then Certificate'Last else Stop - 1)));
   end Kind_Of;

   type Kind_Name is
     (Kind_Small, Kind_Bls5, Kind_Bls3, Kind_Pocklington, Kind_Bls15,
      Kind_Lucas);

   function Kind_Text (Kind : Kind_Name) return String is
     (case Kind is
         when Kind_Small => "SMALL",
         when Kind_Bls5 => "BLS5",
         when Kind_Bls3 => "BLS3",
         when Kind_Pocklington => "POCKLINGTON",
         when Kind_Bls15 => "BLS15",
         when Kind_Lucas => "LUCAS");

   function Image (Count : Natural) return String is
     (Ada.Strings.Fixed.Trim (Count'Image, Ada.Strings.Left));

   --  Every certificate of the three fixture families that MPU accepts and
   --  whose integer fits U64 is Proven. The count of each kind is printed.
   --  The fixture bigint_proving.tsv holds no U64 BLS3, Pocklington, BLS15
   --  or Lucas row (its integers are above 2**64), so those kinds come from
   --  proving_factor_bounds.tsv and proving_bls15_lucas.tsv.
   procedure Kind_Counts (Unused_T : in out Proving_Case);
   procedure Kind_Counts (Unused_T : in out Proving_Case) is
      Counts : array (Kind_Name) of Natural := [others => 0];
   begin
      for Index in 1 .. 3 loop
         for Row of Fixture_Support.For_Function
           (Fixture_Support.Load (Family_Name (Index)), "verify_prime")
         loop
            declare
               Text : constant String := Certificate_Of (Row);
               Kind : constant String := Kind_Of (Text);
            begin
               if Ada.Strings.Unbounded.To_String (Row.Result) = "1"
                 and then not Above_U64 (Header_Integer (Text))
               then
                  Check (Text, Proven,
                         Family_Name (Index) & Row.Line_Number'Image);
                  for K in Kind_Name loop
                     if Kind = Kind_Text (K) then
                        Counts (K) := Counts (K) + 1;
                     end if;
                  end loop;
               end if;
            end;
         end loop;
      end loop;
      for K in Kind_Name loop
         Ada.Text_IO.Put_Line
           ("kind " & Kind_Text (K) & " proven=" & Image (Counts (K)));
      end loop;
      Assert (Counts (Kind_Small) = 5, "Small count");
      Assert (Counts (Kind_Bls5) = 0, "BLS5 count");
      Assert (Counts (Kind_Bls3) = 18, "BLS3 count");
      Assert (Counts (Kind_Pocklington) = 21, "Pocklington count");
      Assert (Counts (Kind_Bls15) = 38, "BLS15 count");
      Assert (Counts (Kind_Lucas) = 32, "Lucas count");
   end Kind_Counts;

   --  Failed BLS15 Lucas-sequence checks and Lucas proofs with incomplete
   --  factorization or an invalid witness: Not_Proven, never Malformed.
   procedure Failed_Checks (Unused_T : in out Proving_Case);
   procedure Failed_Checks (Unused_T : in out Proving_Case) is
      Bls15 : constant String :=
        First_Proven ("proving_bls15_lucas", "BLS15");
      Lucas : constant String :=
        First_Proven ("proving_bls15_lucas", "Lucas");
   begin
      Replay ("proving_bls15_lucas", '0', Not_Proven, 58,
              "refused BLS15 and Lucas");
      --  D = LP**2 - 4*LQ is zero: no sequence check can pass.
      Check (Set_Value (Set_Value (Bls15, LF & "LP ", 1, "6"),
                        LF & "LQ ", 1, "9"),
             Not_Proven, "BLS15 D = 0");
      --  Lucas: the witness must lie in 2 .. N - 1.
      Check (Set_Value (Lucas, LF & "A ", 1, "1"),
             Not_Proven, "Lucas witness 1");
      Check (Set_Value (Lucas, LF & "A ", 1, "0"),
             Not_Proven, "Lucas witness 0");
      Check (Set_Value (Lucas, LF & "A ", 1,
                        Header_Integer (Lucas)),
             Not_Proven, "Lucas witness N");
      --  Lucas: a missing prime factor leaves a part of N - 1 uncovered.
      Check (Change_Digit (Lucas, LF & "Q[1] ", 1, False),
             Not_Proven, "Lucas changed Q[1]");
   end Failed_Checks;

   --  The documented status of a replayed result-0 row of bigint_proving.
   --  MPU returns 0 for a failed proof and also for a certificate that its
   --  parser refuses with a carp; the Ada status for each such row follows.
   function Expected_Status (Row : Fixture_Support.Case_Record)
     return Verify_Status;
   function Expected_Status (Row : Fixture_Support.Case_Record)
     return Verify_Status
   is
      use Ada.Strings.Unbounded;
   begin
      if To_String (Row.Result) = "1" then
         return Proven;
      end if;
      return
        (case Row.Line_Number is
            --  Empty text: no certificate at all.
            when 260 => Malformed,
            --  The header line alone: the Proof for block is missing.
            when 261 => Malformed,
            --  A PRIMO certificate: only the MPU layout is read here.
            when 263 => Malformed,
            --  An MPU certificate without a Proof for block.
            when 264 => Malformed,
            --  Base 16: only decimal certificates are read here.
            when 265 => Malformed,
            --  Every other result-0 row is a well-formed refused proof.
            when others => Not_Proven);
   end Expected_Status;

   --  All verify_prime rows of bigint_proving.tsv. A row whose integer is
   --  at least 2**64 is skipped by name; every other row is checked against
   --  its expected result. No verify_prime row has the result ERROR (the
   --  three ERROR rows of the file are is_aks_prime); a later ERROR row
   --  fails this test until its Malformed or Unsupported status is
   --  documented in Expected_Status.
   procedure Full_Replay (Unused_T : in out Proving_Case);
   procedure Full_Replay (Unused_T : in out Proving_Case) is
      Path : constant String := "tests/fixtures/bigint_proving.tsv";
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("bigint_proving"), "verify_prime");
      Replayed, Skipped : Natural := 0;
   begin
      for Row of Rows loop
         Assert (not Row.Error,
                 "undocumented ERROR row" & Row.Line_Number'Image);
         declare
            Text : constant String := Certificate_Of (Row);
            Number : constant String := Header_Integer (Text);
         begin
            if Above_U64 (Number) then
               Skipped := Skipped + 1;
               Ada.Text_IO.Put_Line
                 ("skip " & Path & ":" & Image (Row.Line_Number)
                  & " MPUADA-BIG-PROVING-AND-RANDOM: integer " & Number
                  & " is at least 2**64");
            else
               Check (Text, Expected_Status (Row),
                      "bigint_proving" & Row.Line_Number'Image);
               Replayed := Replayed + 1;
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("replay Compat_Proving replayed=" & Image (Replayed)
         & " skipped=" & Image (Skipped));
      Assert (Replayed + Skipped = 144, "144 verify_prime rows");
      Assert (Replayed + Skipped = Natural (Rows.Length),
              "every verify_prime row of the file");
      Assert (Replayed = 14, "replayed rows");
   end Full_Replay;

   --  A BLS15 certificate: changed digits and edits, with the status of
   --  each. Not_Proven where the text is well formed and the proof fails.
   procedure Changed_Bls15;
   procedure Changed_Bls15 is
      Good : constant String := First_Proven ("proving_bls15_lucas", "BLS15");
      Tag : constant String := "BLS15 ";
      Large : constant String := "18446744073709551616";
   begin
      Check (Good, Proven, Tag & "unchanged");
      Check (Change_Digit (Good, LF & "Q ", 1, False),
             Not_Proven, Tag & "Q digit");
      Check (Change_Digit (Good, LF & "N ", 2, False),
             Not_Proven, Tag & "proof N digit");
      Check (Change_Digit (Good, LF & "N ", 1, False),
             Not_Proven, Tag & "candidate digit");
      Check (Set_Value (Good, LF & "Q ", 1, "-5"),
             Not_Proven, Tag & "negative Q");
      Check (Set_Value (Good, LF & "Q ", 1, "0"),
             Not_Proven, Tag & "zero Q");
      Check (Set_Value (Good, LF & "Q ", 1, "2"),
             Not_Proven, Tag & "Q = 2");
      Check (Set_Value (Set_Value (Good, LF & "LP ", 1, "2"),
                        LF & "LQ ", 1, "1"),
             Not_Proven, Tag & "D = 0");
      Check (Change_Digit (Good, LF & "Q ", 1, True),
             Malformed, Tag & "Q letter");
      Check (Change_Digit (Good, LF & "LP ", 1, True),
             Malformed, Tag & "LP letter");
      Check (Change_Digit (Good, LF & "LQ ", 1, True),
             Malformed, Tag & "LQ letter");
      Check (Change_Digit (Good, LF & "N ", 2, True),
             Malformed, Tag & "proof N letter");
      Check (Change_Digit (Good, LF & "N ", 1, True),
             Malformed, Tag & "candidate letter");
      Check (Set_Value (Good, LF & "LQ ", 1, "--5"),
             Malformed, Tag & "double sign");
      Check (Set_Value (Good, LF & "LP ", 1, Large),
             Unsupported, Tag & "LP above U64");
      Check (Set_Value (Good, LF & "LQ ", 1, "-" & Large),
             Unsupported, Tag & "LQ above U64");
      Check (Set_Value (Good, LF & "Q ", 1, Large),
             Unsupported, Tag & "Q above U64");
      Check (Good & "LP 3" & LF, Malformed, Tag & "repeated LP");
      Check (Good & "extra" & LF, Malformed, Tag & "extra line");
      Check (Good & "A 3" & LF, Malformed, Tag & "inappropriate A");
      Check (Good & "----" & LF, Malformed, Tag & "BLS5 terminator");
      Check (Good (Good'First ..
                   Ada.Strings.Fixed.Index (Good, LF & "LQ ")),
             Malformed, Tag & "missing LQ");
   end Changed_Bls15;

   --  A Lucas certificate: changed digits and edits, with the status of
   --  each. The proof ends at the A line and needs N before it.
   procedure Changed_Lucas;
   procedure Changed_Lucas is
      Good : constant String := First_Proven ("proving_bls15_lucas", "Lucas");
      Tag : constant String := "Lucas ";
      Large : constant String := "18446744073709551616";
      Cut : constant Natural := Ada.Strings.Fixed.Index (Good, LF & "A ");
      Count : constant Natural := Ada.Strings.Fixed.Count (Good, LF & "Q[");
      Last_Q : constant String := LF & "Q[" & Image (Count) & "] ";
   begin
      Check (Good, Proven, Tag & "unchanged");
      Check (Change_Digit (Good, LF & "N ", 2, False),
             Not_Proven, Tag & "proof N digit");
      Check (Change_Digit (Good, LF & "N ", 1, False),
             Not_Proven, Tag & "candidate digit");
      Check (Change_Digit (Good, LF & "Q[1] ", 1, False),
             Not_Proven, Tag & "Q[1] digit");
      Check (Change_Digit (Good, Last_Q, 1, False),
             Not_Proven, Tag & "last Q digit");
      Check (Set_Value (Good, LF & "A ", 1, "1"),
             Not_Proven, Tag & "A = 1");
      Check (Set_Value (Good, LF & "Q[1] ", 1, "1"),
             Not_Proven, Tag & "Q[1] = 1");
      Check (Change_Digit (Good, LF & "Q[1] ", 1, True),
             Malformed, Tag & "Q letter");
      Check (Change_Digit (Good, LF & "A ", 1, True),
             Malformed, Tag & "A letter");
      Check (Change_Digit (Good, LF & "N ", 2, True),
             Malformed, Tag & "proof N letter");
      Check (Change_Digit (Good, LF & "N ", 1, True),
             Malformed, Tag & "candidate letter");
      Check (Set_Value (Good, LF & "A ", 1, "-5"),
             Malformed, Tag & "signed A");
      Check (Set_Value (Good, LF & "Q[1] ", 1, "-2"),
             Malformed, Tag & "signed Q");
      Check (Set_Value (Good, LF & "A ", 1, Large),
             Unsupported, Tag & "A above U64");
      Check (Set_Value (Good, LF & "Q[1] ", 1, Large),
             Unsupported, Tag & "Q above U64");
      Check (Good & "extra" & LF, Malformed, Tag & "line after A");
      Check (Good & "A 3" & LF, Malformed, Tag & "second A");
      Check (Good & "Q[" & Image (Count + 1) & "] 2" & LF,
             Malformed, Tag & "Q after A");
      Check (Good (Good'First .. Cut), Malformed, Tag & "missing A");
      Check (Good & "N 3" & LF, Malformed, Tag & "N after A");
      Check (Good & "----" & LF, Malformed, Tag & "BLS5 terminator");
      Check (Good (Good'First .. Cut) & "A[0] 2" & LF,
             Malformed, Tag & "indexed A");
      Check (Good (Good'First .. Cut) & "Q[" & Image (Count + 2) & "] 2"
             & LF & "A 2" & LF,
             Malformed, Tag & "skipped index");
      Check (Header & "N 7" & LF & LF & "Type Lucas" & LF & "A 3" & LF,
             Malformed, Tag & "A before N");
      Check (Header & "N 7" & LF & LF & "Type Lucas" & LF & "N 7" & LF
             & "N 7" & LF & "A 3" & LF,
             Malformed, Tag & "repeated N");
   end Changed_Lucas;

   --  One hand-made changed-digit case for each kind, and the empty text.
   procedure Changed_All_Kinds (Unused_T : in out Proving_Case);
   procedure Changed_All_Kinds (Unused_T : in out Proving_Case) is
   begin
      --  Small: the proof N 103 is prime, but the header N 101 differs.
      Check (Small ("101", "101"), Proven, "Small unchanged");
      Check (Small ("101", "103"), Not_Proven, "Small changed digit");
      Check (Small ("101", "10x"), Malformed, "Small letter");
      --  BLS5: a changed digit of the proof N.
      Check (Bls ("101", "101", "Q[1] 5" & LF & "----" & LF),
             Proven, "BLS5 unchanged");
      Check (Bls ("101", "101", "Q[1] 7" & LF & "----" & LF),
             Not_Proven, "BLS5 changed Q digit");
      Check (Bls ("101", "103", "Q[1] 5" & LF & "----" & LF),
             Not_Proven, "BLS5 changed N digit");
      Check (Bls ("101", "101", "Q[1] 5x" & LF & "----" & LF),
             Malformed, "BLS5 letter");
      Changed_For ("BLS3");
      Changed_For ("Pocklington");
      Changed_Bls15;
      Changed_Lucas;
      Check ("", Malformed, "empty text");
      Assert (not Verify_Prime (""), "empty text is not a proof");
   end Changed_All_Kinds;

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
      --  Q[1] 2 repeats the implicit Q[0] 2; PrimalityProving.pm accepts it.
      Check (Bls ("101", "101", "Q[1] 2" & LF & "----"),
             (if Primality.Is_Prime (101) = 2 then Proven else Not_Proven),
             "repeated implicit factor");
      --  A repeated Q does not change F or R (PrimalityProving.pm
      --  _verify_bls5). The independent verdict is Is_Prime of N.
      Check (Bls ("13", "13", "Q[1] 3" & LF & "Q[2] 3" & LF & "----" & LF),
             (if Primality.Is_Prime (13) = 2 then Proven else Not_Proven),
             "repeated factor prime");
      Check (Bls ("15", "15", "Q[1] 3" & LF & "Q[2] 3" & LF & "----" & LF),
             (if Primality.Is_Prime (15) = 2 then Proven else Not_Proven),
             "repeated factor composite");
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
      Result.Add_Test
        (Caller.Create ("proving kind counts", Kind_Counts'Access));
      Result.Add_Test
        (Caller.Create ("proving failed checks", Failed_Checks'Access));
      Result.Add_Test
        (Caller.Create ("proving full replay", Full_Replay'Access));
      Result.Add_Test
        (Caller.Create ("proving changed digits all kinds",
                        Changed_All_Kinds'Access));
      return Result;
   end Suite;
end Compat_Proving;
