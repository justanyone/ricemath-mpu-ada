with Ada.Characters.Handling;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Proving;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Proving;

with Test_Timing;
package body Compat_Big_Proving is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use type AUnit.Message_String;
   use type Math_Prime_Util.Primality.Prime_Result;
   use type Math_Prime_Util.Proving.Verify_Status;
   package Bp renames Math_Prime_Util.Big.Proving;
   package Nat renames Math_Prime_Util.Proving;
   package Bfs renames Big_Fixture_Support;
   package Fs renames Fixture_Support;
   package Ust renames Ada.Strings.Unbounded;

   --  The number of data rows of tests/fixtures/bigint_proving.tsv.
   Expected_Rows : constant := 273;
   Fixture_Name : constant String := "bigint_proving.tsv";

   type Proving_Case is new Test_Case with null record;
   overriding function Name (T : Proving_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Proving_Case);

   --  The fixture writes a space as ~ and a newline as |.
   function Decode (Text : String) return String;
   function Decode (Text : String) return String is
      Result : String := Text;
   begin
      for I in Result'Range loop
         if Result (I) = '~' then
            Result (I) := ' ';
         elsif Result (I) = '|' then
            Result (I) := ASCII.LF;
         end if;
      end loop;
      return Result;
   end Decode;

   function Encode (Text : String) return String;
   function Encode (Text : String) return String is
      Result : String := Text;
   begin
      for I in Result'Range loop
         if Result (I) = ' ' then
            Result (I) := '~';
         elsif Result (I) = ASCII.LF then
            Result (I) := '|';
         end if;
      end loop;
      return Result;
   end Encode;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   --  The certificate of a verify_prime row; an empty argument is text "".
   function Cert_Arg (C : Fs.Case_Record) return String is
     (if C.Args.Is_Empty then ""
      else Decode (Ust.To_String (C.Args.Element (1))));

   function Contains (Text, Part : String) return Boolean is
     (Ada.Strings.Fixed.Index (Text, Part) > 0);

   --  Name of the first proof kind of a certificate, in upper case.
   function First_Kind (Cert : String) return String;
   function First_Kind (Cert : String) return String is
      Start : constant Natural := Ada.Strings.Fixed.Index (Cert, "Type ");
      Last : Natural := Start + 4;
   begin
      if Start = 0 then
         return "";
      end if;
      while Last < Cert'Last and then Cert (Last + 1) not in ASCII.LF | ' '
      loop
         Last := Last + 1;
      end loop;
      return Ada.Characters.Handling.To_Upper (Cert (Start + 5 .. Last));
   end First_Kind;

   --  The outcome of one fixture row.
   type Row_Outcome is (Replayed_Row, Skip_Bignum_Limit);

   function Aks_Text (N : Math_Prime_Util.Big.BI.Big_Integer) return String;
   function Aks_Text (N : Math_Prime_Util.Big.BI.Big_Integer) return String is
   begin
      return (if Bp.Is_Aks_Prime (N) then "1" else "0");
   exception
      when Constraint_Error =>
         return "ERROR";
   end Aks_Text;

   function Status_Text (Status : Nat.Verify_Status) return String is
     (if Status = Nat.Proven then "1" else "0");

   procedure Replay_Row (C : Fs.Case_Record; Outcome : out Row_Outcome);
   procedure Replay_Row (C : Fs.Case_Record; Outcome : out Row_Outcome) is
      Func : constant String := Ust.To_String (C.Func);
   begin
      Outcome := Replayed_Row;
      if Func = "verify_prime" then
         declare
            Cert : constant String := Cert_Arg (C);
            Status : constant Nat.Verify_Status :=
              Bp.Verify_Prime_Status (Cert);
         begin
            Assert (Bp.Verify_Prime (Cert) = (Status = Nat.Proven),
                    "Verify_Prime agrees with Verify_Prime_Status");
            Bfs.Check_Row (Fixture_Name, C, Status_Text (Status));
         end;
      elsif Func = "is_aks_prime" then
         Bfs.Check_Row (Fixture_Name, C, Aks_Text (Bfs.Big_Arg (C, 1)));
      elsif Func = "is_provable_prime_with_cert" then
         declare
            R : constant Bp.Certified_Result :=
              Bp.Is_Provable_Prime_With_Cert (Bfs.Big_Arg (C, 1));
         begin
            Bfs.Check_Row
              (Fixture_Name, C,
               Img (Natural (R.Result)) & " " & Encode (R.Certificate));
         end;
      elsif Func = "is_provable_prime" then
         Bfs.Check_Row
           (Fixture_Name, C,
            Img (Natural (Bp.Is_Provable_Prime (Bfs.Big_Arg (C, 1)))));
      elsif Func = "prime_certificate" then
         Bfs.Check_Row
           (Fixture_Name, C,
            Encode (Bp.Prime_Certificate (Bfs.Big_Arg (C, 1))));
      else
         raise Constraint_Error with "unknown fixture function " & Func;
      end if;
   exception
      when Storage_Error =>
         --  The standard big integer package stops at 6432 bits.
         Outcome := Skip_Bignum_Limit;
   end Replay_Row;

   procedure Replay (T : in out Test_Case'Class) is
      Cases : constant Fs.Case_Vectors.Vector := Fs.Load ("bigint_proving");
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Replayed, Skipped, Limit : Natural := 0;
      Outcome : Row_Outcome;
      Seconds, Row_Time : Duration;
      Row_Start : Test_Timing.Stopwatch;
   begin
      Assert (T.Name /= null, "named case");
      Assert (Natural (Cases.Length) = Expected_Rows,
              "the fixture holds all data rows");
      for I in 1 .. Natural (Cases.Length) loop
         Row_Start := Test_Timing.Start_Watch;
         Replay_Row (Cases.Element (I), Outcome);
         Row_Time := Test_Timing.Wall_Seconds (Row_Start);
         if Row_Time >= 1.0 then
            Ada.Text_IO.Put_Line
              ("time " & Fixture_Name & ":"
               & Img (Cases.Element (I).Line_Number) & " seconds="
               & Img (Natural (Row_Time)));
            Ada.Text_IO.Flush;
         end if;
         case Outcome is
            when Replayed_Row =>
               Replayed := Replayed + 1;
            when Skip_Bignum_Limit =>
               Skipped := Skipped + 1;
               Limit := Limit + 1;
               Ada.Text_IO.Put_Line
                 ("skip " & Fixture_Name & ":"
                  & Img (Cases.Element (I).Line_Number)
                  & " Bignum_Limit: the standard big integer package stops at"
                  & " 6432 bits");
         end case;
      end loop;
      Ada.Text_IO.Put_Line
        ("skip classes Bignum_Limit=" & Img (Limit));
      Bfs.Report ("compat_big_proving", Replayed, Skipped, Expected_Rows);
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Img (Natural (Seconds)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
   end Replay;

   --  The status of every verify_prime row, by kind and by outcome, and
   --  its agreement with the native tier where the native tier answers.
   procedure Kinds (T : in out Test_Case'Class);
   procedure Kinds (T : in out Test_Case'Class) is
      Cases : constant Fs.Case_Vectors.Vector := Fs.Load ("bigint_proving");
      Counts : array (Nat.Verify_Status) of Natural := [others => 0];
      Small, Bls3, Bls5, Bls15, Pock, Lucas, Compared : Natural := 0;
      Ecpp, Ecpp3 : Natural := 0;
   begin
      Assert (T.Name /= null, "named case");
      for I in 1 .. Natural (Cases.Length) loop
         declare
            C : constant Fs.Case_Record := Cases.Element (I);
            Cert : constant String := Cert_Arg (C);
            Row : constant String := Fixture_Name & ":" & Img (C.Line_Number);
            Kind : constant String := First_Kind (Cert);
            Proven_Row : constant Boolean := Ust.To_String (C.Result) = "1";
            Status : Nat.Verify_Status;
            Native : Nat.Verify_Status;
         begin
            if Ust.To_String (C.Func) = "verify_prime" then
               Status := Bp.Verify_Prime_Status (Cert);
               Counts (Status) := Counts (Status) + 1;
               Assert ((Status = Nat.Proven) = Proven_Row,
                       Row & ": status " & Nat.Verify_Status'Image (Status));
               if Cert'Length = 0 or else Contains (Cert, "PRIMO")
                 or else Contains (Cert, "Base 16")
                 or else (Kind = "BLS5" and then not Contains (Cert, "----"))
               then
                  Assert (Status = Nat.Malformed, Row & ": malformed text");
               end if;
               if Kind = "LUCKY" then
                  Assert (Status = Nat.Unsupported, Row & ": unknown kind");
               end if;
               if Status = Nat.Proven then
                  Small := Small + Boolean'Pos (Kind = "SMALL");
                  Bls3 := Bls3 + Boolean'Pos (Kind = "BLS3");
                  Bls5 := Bls5 + Boolean'Pos (Kind = "BLS5");
                  Bls15 := Bls15 + Boolean'Pos (Kind = "BLS15");
                  Pock := Pock + Boolean'Pos (Kind = "POCKLINGTON");
                  Lucas := Lucas + Boolean'Pos (Kind = "LUCAS");
                  Ecpp := Ecpp + Boolean'Pos (Kind = "ECPP");
                  Ecpp3 := Ecpp3 + Boolean'Pos (Kind = "ECPP3");
               end if;
               --  The native tier answers only for a proof below 2**64.
               Native := Nat.Verify_Prime_Status (Cert);
               if Native /= Nat.Unsupported then
                  Compared := Compared + 1;
                  Assert ((Native = Nat.Proven) = (Status = Nat.Proven),
                          Row & ": the native tier agrees");
               end if;
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("kinds proven small=" & Img (Small) & " bls3=" & Img (Bls3)
         & " bls5=" & Img (Bls5) & " bls15=" & Img (Bls15)
         & " pocklington=" & Img (Pock) & " lucas=" & Img (Lucas)
         & " ecpp=" & Img (Ecpp) & " ecpp3=" & Img (Ecpp3));
      Ada.Text_IO.Put_Line
        ("statuses proven=" & Img (Counts (Nat.Proven))
         & " not_proven=" & Img (Counts (Nat.Not_Proven))
         & " malformed=" & Img (Counts (Nat.Malformed))
         & " unsupported=" & Img (Counts (Nat.Unsupported))
         & " native_compared=" & Img (Compared));
      Assert (Small > 0 and then Bls3 > 0 and then Bls5 > 0
              and then Bls15 > 0 and then Pock > 0 and then Lucas > 0
              and then Ecpp > 0 and then Ecpp3 > 0,
              "every certificate kind of the fixture is proven");
      Assert (Counts (Nat.Not_Proven) > 0 and then Counts (Nat.Malformed) > 0
              and then Counts (Nat.Unsupported) > 0,
              "every failing status occurs");
   end Kinds;

   --  Below 301 the unbounded unit agrees with the native tier on every
   --  function, including the certificate text and its verification.
   procedure Native_Agreement (T : in out Test_Case'Class);
   procedure Native_Agreement (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named case");
      for N in 0 .. 300 loop
         declare
            Value : constant Math_Prime_Util.Big.BI.Big_Integer :=
              Math_Prime_Util.Big.To_Big (Math_Prime_Util.U64 (N));
            Cert : constant String := Bp.Prime_Certificate (Value);
            Text : constant String := Img (N);
         begin
            Assert (Bp.Is_Provable_Prime (Value)
                    = Nat.Is_Provable_Prime (Math_Prime_Util.U64 (N)),
                    "Is_Provable_Prime " & Text);
            Assert (Cert = Nat.Prime_Certificate (Math_Prime_Util.U64 (N)),
                    "Prime_Certificate " & Text);
            Assert (Bp.Is_Aks_Prime (Value)
                    = Nat.Is_Aks_Prime (Math_Prime_Util.U64 (N)),
                    "Is_Aks_Prime " & Text);
            Assert (Bp.Verify_Prime_Status (Cert) = Nat.Verify_Prime_Status
                      (Cert), "Verify_Prime_Status " & Text);
         end;
      end loop;
      Assert (not Bp.Is_Aks_Prime
                (Math_Prime_Util.Big.BI.To_Big_Integer (-7)),
              "a negative number is not prime");
   end Native_Agreement;

   --  The certificate of the verify_prime row at a fixture line.
   function Fixture_Cert
     (Cases : Fs.Case_Vectors.Vector; Line : Positive) return String;
   function Fixture_Cert
     (Cases : Fs.Case_Vectors.Vector; Line : Positive) return String is
   begin
      for I in 1 .. Natural (Cases.Length) loop
         if Cases.Element (I).Line_Number = Line then
            Assert (Ust.To_String (Cases.Element (I).Func) = "verify_prime",
                    Fixture_Name & ":" & Img (Line) & " is verify_prime");
            return Cert_Arg (Cases.Element (I));
         end if;
      end loop;
      raise Constraint_Error with "no fixture line" & Positive'Image (Line);
   end Fixture_Cert;

   --  The place of the first line of Cert that starts with Name and a blank.
   function Field_Start (Cert, Name : String) return Positive;
   function Field_Start (Cert, Name : String) return Positive is
      At_Lf : constant Natural :=
        Ada.Strings.Fixed.Index (Cert, ASCII.LF & Name & " ");
   begin
      Assert (At_Lf > 0, "the certificate has the field " & Name);
      return At_Lf + 1;
   end Field_Start;

   --  The last place of the line that starts at First, before its LF.
   function Line_End (Cert : String; First : Positive) return Positive is
     (Ada.Strings.Fixed.Index (Cert (First .. Cert'Last), [1 => ASCII.LF])
      - 1);

   --  The value of the first field Name of Cert.
   function Field
     (Cert, Name : String) return Math_Prime_Util.Big.BI.Big_Integer;
   function Field
     (Cert, Name : String) return Math_Prime_Util.Big.BI.Big_Integer
   is
      First : constant Positive := Field_Start (Cert, Name);
   begin
      return Math_Prime_Util.Big.Value
        (Cert (First + Name'Length + 1 .. Line_End (Cert, First)));
   end Field;

   --  Cert with the first field Name set to Value.
   function Set_Field
     (Cert, Name : String; Value : Math_Prime_Util.Big.BI.Big_Integer)
      return String;
   function Set_Field
     (Cert, Name : String; Value : Math_Prime_Util.Big.BI.Big_Integer)
      return String
   is
      First : constant Positive := Field_Start (Cert, Name);
   begin
      return Cert (Cert'First .. First - 1) & Name & " "
        & Math_Prime_Util.Big.Image (Value)
        & Cert (Line_End (Cert, First) + 1 .. Cert'Last);
   end Set_Field;

   --  Cert without the line of the first field Name.
   function Drop_Field (Cert, Name : String) return String;
   function Drop_Field (Cert, Name : String) return String is
      First : constant Positive := Field_Start (Cert, Name);
   begin
      return Cert (Cert'First .. First - 1)
        & Cert (Line_End (Cert, First) + 2 .. Cert'Last);
   end Drop_Field;

   --  Cert with the line of the first field Name given two times.
   function Repeat_Field (Cert, Name : String) return String;
   function Repeat_Field (Cert, Name : String) return String is
      First : constant Positive := Field_Start (Cert, Name);
      Last : constant Positive := Line_End (Cert, First) + 1;
   begin
      return Cert (Cert'First .. Last) & Cert (First .. Last)
        & Cert (Last + 1 .. Cert'Last);
   end Repeat_Field;

   --  Check one certificate: print and assert its status.
   procedure Expect (Text, What : String; Status : Nat.Verify_Status);
   procedure Expect (Text, What : String; Status : Nat.Verify_Status) is
      Got : constant Nat.Verify_Status := Bp.Verify_Prime_Status (Text);
   begin
      Ada.Text_IO.Put_Line
        ("ecpp " & What & " status=" & Nat.Verify_Status'Image (Got));
      Assert (Got = Status, What & ": " & Nat.Verify_Status'Image (Got));
      Assert (Bp.Verify_Prime (Text) = (Got = Nat.Proven),
              What & ": Verify_Prime agrees");
   end Expect;

   --  Hand-made ECPP certificates, each made from a fixture certificate
   --  (lines 246, 256 and 258 of bigint_proving.tsv) with one change.
   procedure Ecpp_Checks (T : in out Test_Case'Class);
   procedure Ecpp_Checks (T : in out Test_Case'Class) is
      use type Math_Prime_Util.Big.BI.Big_Integer;
      package Ba renames Math_Prime_Util.Big.Arith;
      Cases : constant Fs.Case_Vectors.Vector := Fs.Load ("bigint_proving");
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Cert : constant String := Fixture_Cert (Cases, 246);
      Chain : constant String := Fixture_Cert (Cases, 256);
      Primo : constant String := Fixture_Cert (Cases, 258);
      N : constant Math_Prime_Util.Big.BI.Big_Integer := Field (Cert, "N");
      M : constant Math_Prime_Util.Big.BI.Big_Integer := Field (Cert, "M");
      Q : constant Math_Prime_Util.Big.BI.Big_Integer := Field (Cert, "Q");
      Root : constant Math_Prime_Util.Big.BI.Big_Integer :=
        Ba.Sqrtint (4 * N);
      Chain_Cut : constant Natural :=
        Ada.Strings.Fixed.Index (Chain, ASCII.LF & "Type BLS5");
      Kind : constant Natural := Ada.Strings.Fixed.Index (Primo, "Type ECPP3");
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named case");
      Expect (Cert, "line 246 as given", Nat.Proven);
      --  Criterion 2: Y + 1 is not on the curve (2Y + 1 is not 0 mod N).
      Expect (Set_Field (Cert, "Y", Field (Cert, "Y") + 1), "wrong Y",
              Nat.Not_Proven);
      --  Criterion 3: M just above and just below the Hasse interval.
      Expect (Set_Field (Cert, "M", N + 1 + Root + 1), "M above the interval",
              Nat.Not_Proven);
      Expect (Set_Field (Cert, "M", N + 1 - Root - 1), "M below the interval",
              Nat.Not_Proven);
      --  Criterion 3: Q + 2 passes the size checks but does not divide M.
      Assert (M mod (Q + 2) /= 0, "Q + 2 does not divide M");
      Expect (Set_Field (Cert, "Q", Q + 2), "Q does not divide M",
              Nat.Not_Proven);
      --  Criterion 4: the field Q missing or given two times.
      Expect (Drop_Field (Cert, "Q"), "Q missing", Nat.Malformed);
      Expect (Repeat_Field (Cert, "Q"), "Q repeated", Nat.Malformed);
      --  Criterion 5: the chain ECPP then BLS5 for Q, and without the BLS5.
      Expect (Chain, "line 256 chain", Nat.Proven);
      Assert (Chain_Cut > 0, "line 256 holds a BLS5 step");
      Expect (Chain (Chain'First .. Chain_Cut), "chain without BLS5",
              Nat.Not_Proven);
      --  ECPP3 and ECPP4 read their own fields: line 258 relabelled as
      --  ECPP4 has the fields A and B, which ECPP4 does not have.
      Expect (Primo, "line 258 as given", Nat.Proven);
      Assert (Kind > 0, "line 258 holds an ECPP3 step");
      declare
         Four : constant String :=
           Primo (Primo'First .. Kind + 8) & "4"
           & Primo (Kind + 10 .. Primo'Last);
         No_B : constant String := Drop_Field (Four, "B");
         At_A : constant Positive := Field_Start (No_B, "A");
      begin
         Expect (Four, "line 258 as ECPP4", Nat.Malformed);
         --  With A named J and B dropped the fields are those of ECPP4; the
         --  curve of J = 4 is another curve, so the proof fails.
         Expect (No_B (No_B'First .. At_A - 1) & "J"
                 & No_B (At_A + 1 .. No_B'Last),
                 "line 258 as ECPP4 with J", Nat.Not_Proven);
      end;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line ("timing ecpp seconds=" & Img (Natural (Seconds)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the ECPP checks stay under one minute");
   end Ecpp_Checks;

   overriding function Name (T : Proving_Case) return AUnit.Message_String
   is (AUnit.Format ("Big proving"));

   overriding procedure Register_Tests (T : in out Proving_Case) is
   begin
      Registration.Register_Routine
        (T, Native_Agreement'Access, "native agreement");
      Registration.Register_Routine (T, Kinds'Access, "certificate kinds");
      Registration.Register_Routine (T, Replay'Access, "fixture replay");
      Registration.Register_Routine
        (T, Ecpp_Checks'Access, "ECPP certificates");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Proving_Case));
      return Result;
   end Suite;
end Compat_Big_Proving;
