with Ada.Assertions;
with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Int;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;
with Prop_Support;
package body Compat_Big_Primality is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type Math_Prime_Util.U64;
   use type Math_Prime_Util.Primality.Prime_Result;
   use type AUnit.Message_String;
   package Pr renames Math_Prime_Util.Big.Primality;
   --  Rows of the fifteen functions in bigint_primality.tsv.
   Primality_Rows : constant := 2_310;
   --  Rows of the eight supplemental functions in bigint_moretests.tsv
   --  (the factoring rows of that file belong to other tasks).
   Supplemental_Rows : constant := 240;
   Expected_Rows : constant := Primality_Rows + Supplemental_Rows;
   type Primality_Case is new Test_Case with null record;
   overriding function Name (T : Primality_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Primality_Case);
   function Is_Replayed (F : String) return Boolean is
     (F in "lucas_sequence" | "is_lucas_pseudoprime"
        | "is_strong_lucas_pseudoprime" | "is_extra_strong_lucas_pseudoprime"
        | "is_almost_extra_strong_lucas_pseudoprime" | "is_pseudoprime"
        | "is_strong_pseudoprime" | "is_euler_pseudoprime"
        | "is_euler_plumb_pseudoprime"
        | "is_bpsw_prime" | "is_prime" | "is_prob_prime"
        | "is_mersenne_prime" | "next_prime" | "prev_prime");
   --  The eight supplemental functions of bigint_moretests.tsv.
   function Is_Supplemental (F : String) return Boolean is
     (F in "is_chen_prime" | "is_delicate_prime" | "is_safe_prime"
        | "is_gaussian_prime" | "is_perrin_pseudoprime"
        | "is_frobenius_pseudoprime" | "is_frobenius_khashin_pseudoprime"
        | "is_frobenius_underwood_pseudoprime");
   function Flag (B : Boolean) return String is (if B then "1" else "0");
   --  Primality class: 0 composite, 1 probable prime, 2 prime.
   function Class (R : Pr.Prime_Result) return String is
     (case R is when 0 => "0", when 1 => "1", when 2 => "2");
   --  A defined prime is its decimal text; MPU undef is "undef".
   function Prime_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   --  Arguments from the given index on, as a base list.
   function Bases_From
     (C : Fixture_Support.Case_Record; First : Positive) return Int_Vector
   is
      Result : Int_Vector;
   begin
      for I in First .. Positive (C.Args.Length) loop
         Result.Append (Big_Arg (C, I));
      end loop;
      return Result;
   end Bases_From;
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      N : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "lucas_sequence" then
         declare
            R : constant Pr.Sequence_Result :=
              Pr.Lucas_Sequence (N, Big_Arg (C, 2), Big_Arg (C, 3),
                                 Big_Arg (C, 4));
         begin
            return Image (R.U) & " " & Image (R.V) & " " & Image (R.Qk);
         end;
      elsif F = "is_lucas_pseudoprime" then
         return Flag (Pr.Is_Lucas_Pseudoprime (N));
      elsif F = "is_strong_lucas_pseudoprime" then
         return Flag (Pr.Is_Strong_Lucas_Pseudoprime (N));
      elsif F = "is_extra_strong_lucas_pseudoprime" then
         return Flag (Pr.Is_Extra_Strong_Lucas_Pseudoprime (N));
      elsif F = "is_almost_extra_strong_lucas_pseudoprime" then
         return Flag
           (if C.Args.Length >= 2
            then Pr.Is_Almost_Extra_Strong_Lucas_Pseudoprime
                   (N, Big_Arg (C, 2))
            else Pr.Is_Almost_Extra_Strong_Lucas_Pseudoprime (N));
      elsif F = "is_pseudoprime" then
         return Flag (Pr.Is_Pseudoprime (N, Bases_From (C, 2)));
      elsif F = "is_strong_pseudoprime" then
         return Flag (Pr.Is_Strong_Pseudoprime (N, Bases_From (C, 2)));
      elsif F = "is_euler_pseudoprime" then
         return Flag (Pr.Is_Euler_Pseudoprime (N, Bases_From (C, 2)));
      elsif F = "is_euler_plumb_pseudoprime" then
         return Flag (Pr.Is_Euler_Plumb_Pseudoprime (N));
      elsif F = "is_bpsw_prime" then
         return Class (Pr.Is_BPSW_Prime (N));
      elsif F = "is_prime" then
         return Class (Pr.Is_Prime (N));
      elsif F = "is_prob_prime" then
         return Class (Pr.Is_Prob_Prime (N));
      elsif F = "is_mersenne_prime" then
         return Flag (Pr.Is_Mersenne_Prime (N));
      elsif F = "next_prime" then
         return Image (Pr.Next_Prime (N));
      elsif F = "prev_prime" then
         return Prime_Image (Pr.Prev_Prime (N));
      elsif F = "is_chen_prime" then
         return Flag (Pr.Is_Chen_Prime (N));
      elsif F = "is_delicate_prime" then
         return Flag
           (if C.Args.Length >= 2 then Pr.Is_Delicate_Prime (N, Big_Arg (C, 2))
            else Pr.Is_Delicate_Prime (N));
      elsif F = "is_safe_prime" then
         return Flag (Pr.Is_Safe_Prime (N));
      elsif F = "is_gaussian_prime" then
         return Class (Pr.Is_Gaussian_Prime (N, Big_Arg (C, 2)));
      elsif F = "is_perrin_pseudoprime" then
         return Flag
           (if C.Args.Length >= 2
            then Pr.Is_Perrin_Pseudoprime (N, Big_Arg (C, 2))
            else Pr.Is_Perrin_Pseudoprime (N));
      elsif F = "is_frobenius_pseudoprime" then
         return Flag
           (if C.Args.Length >= 3
            then Pr.Is_Frobenius_Pseudoprime
                   (N, Big_Arg (C, 2), Big_Arg (C, 3))
            else Pr.Is_Frobenius_Pseudoprime (N));
      elsif F = "is_frobenius_khashin_pseudoprime" then
         return Flag (Pr.Is_Frobenius_Khashin_Pseudoprime (N));
      elsif F = "is_frobenius_underwood_pseudoprime" then
         return Flag (Pr.Is_Frobenius_Underwood_Pseudoprime (N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Named skips: PP.pm returns the empty string (Perl false) instead of 0
   --  from is_euler_plumb_pseudoprime when 2^((n-1)/2^e) is 1 or n - 1 but
   --  n mod 8 does not match (docs/upstream-findings.md item 14; XS gives
   --  0). The fixture records the empty string on these five composites:
   --  bigint_primality.tsv lines 1164, 1180, 1196, 1212 and 1228. Each is
   --  counted as skipped, and the correct value 0 is asserted instead.
   type Line_List is array (Positive range <>) of Positive;
   Empty_Result_Lines : constant Line_List :=
     [1_164, 1_180, 1_196, 1_212, 1_228];
   function Is_Empty_Result_Skip
     (C : Fixture_Support.Case_Record) return Boolean is
     (for some Line of Empty_Result_Lines => Line = C.Line_Number);
   --  Every other row of the fifteen functions is replayed, then every row
   --  of the eight supplemental functions in bigint_moretests.tsv (selected
   --  by function name; no row of that file is skipped). One line reports
   --  both files; each file's selected rows must equal its row count.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_primality");
      More : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_moretests");
      Replayed, Skipped, Selected_Primality, Selected_More : Natural := 0;
   begin
      Assert (T.Name /= null, "named primality replay");
      for C of Rows loop
         if Is_Replayed (To_String (C.Func)) then
            Selected_Primality := Selected_Primality + 1;
         end if;
         if Is_Replayed (To_String (C.Func))
           and then Is_Empty_Result_Skip (C)
         then
            Assert (To_String (C.Func) = "is_euler_plumb_pseudoprime"
                    and then Length (C.Result) = 0
                    and then Compute (C) = "0",
                    "skipped row has an empty oracle and the value 0");
            Skipped := Skipped + 1;
         elsif Is_Replayed (To_String (C.Func)) then
            Check_Row ("bigint_primality.tsv", C, Compute (C));
            Replayed := Replayed + 1;
         end if;
      end loop;
      for C of More loop
         if Is_Supplemental (To_String (C.Func)) then
            Selected_More := Selected_More + 1;
            Check_Row ("bigint_moretests.tsv", C, Compute (C));
            Replayed := Replayed + 1;
         end if;
      end loop;
      Assert (Selected_Primality = Primality_Rows,
              "all rows of bigint_primality.tsv are selected");
      Assert (Selected_More = Supplemental_Rows,
              "all supplemental rows of bigint_moretests.tsv are selected");
      Report ("compat_big_primality", Replayed, Skipped, Expected_Rows);
   end Replay;
   procedure Contracts (T : in out Test_Case'Class) is
      Two : constant BI.Big_Integer := Value ("2");
      Seven : constant BI.Big_Integer := Value ("7");
      Bad : Int_Vector;
      Raised : Boolean;
   begin
      Assert (T.Name /= null, "named primality contracts");
      Bad.Append (Value ("1"));
      Raised := False;
      begin
         Assert (not Pr.Is_Pseudoprime (Seven, Bad), "base one rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "base below two raises");
      Raised := False;
      begin
         Assert (not Pr.Is_Almost_Extra_Strong_Lucas_Pseudoprime
                   (Seven, Value ("0")), "increment zero rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "increment below one raises");
      Raised := False;
      begin
         Assert (Pr.Lucas_Sequence (Value ("0"), Two, Two, Two).U = 0,
                 "modulus zero rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "zero modulus raises");
      Raised := False;
      begin
         Assert (not Pr.Is_Perrin_Pseudoprime (Seven, Value ("4")),
                 "restriction four rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "restriction above three raises");
      Raised := False;
      begin
         Assert (not Pr.Is_Frobenius_Pseudoprime
                   (Seven, Value ("3"), Value ("2")),
                 "square discriminant rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "square discriminant raises");
      Raised := False;
      begin
         Assert (not Pr.Is_Delicate_Prime (Seven, Value ("1")),
                 "base one rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "delicate base below two raises");
      Raised := False;
      begin
         Assert (Pr.Next_Prime (Value ("-1")) = 2, "negative rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "negative next_prime raises");
      Raised := False;
      begin
         Assert (not Pr.Prev_Prime (Value ("-1")).Defined,
                 "negative rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "negative prev_prime raises");
   end Contracts;
   --  Small-number behavior that the large fixture rows do not isolate.
   procedure Small_Values (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      R : constant Pr.Sequence_Result :=
        Pr.Lucas_Sequence (V ("1"), V ("3"), V ("-1"), V ("9"));
      Z : constant Pr.Sequence_Result :=
        Pr.Lucas_Sequence (V ("10"), V ("3"), V ("-1"), V ("0"));
   begin
      Assert (T.Name /= null, "named small values");
      Assert (R.U = 0 and then R.V = 0 and then R.Qk = 0, "modulus one");
      Assert (Z.U = 0 and then Z.V = 2 and then Z.Qk = 1, "index zero");
      Assert (not Pr.Is_Lucas_Pseudoprime (V ("-7")), "negative");
      Assert (Pr.Is_Prime (V ("-7")) = 0, "negative is not prime");
      Assert (Pr.Is_BPSW_Prime (V ("7")) = 2, "seven is prime");
      Assert (Pr.Is_Prob_Prime (V ("10201")) = 0, "101 squared");
      Assert (Pr.Is_Prime (Pr.Next_Prime (V ("9999"))) = 2
              and then Pr.Prev_Prime (Pr.Next_Prime (V ("9999"))).Value
                <= V ("9999"), "successor at 9999");
      Assert (Pr.Is_Prime (Pr.Next_Prime (V ("10000"))) = 2
              and then Pr.Prev_Prime (Pr.Next_Prime (V ("10000"))).Value
                <= V ("10000"), "successor at 10000");
      Assert (Pr.Is_Lucas_Pseudoprime (V ("3")), "three");
      Assert (not Pr.Is_Strong_Pseudoprime (V ("1")), "one");
      Assert (Pr.Is_Strong_Pseudoprime (V ("2")), "two");
      Assert (Pr.Is_Euler_Plumb_Pseudoprime (V ("3")), "plumb three");
      Assert (Pr.Is_Almost_Extra_Strong_Lucas_Pseudoprime (V ("11")),
              "almost extra strong eleven");
      Assert (Pr.Is_Gaussian_Prime (V ("-3"), V ("0")) = 2, "3 is Gaussian");
      Assert (Pr.Is_Gaussian_Prime (V ("0"), V ("-7")) = 2, "7i is Gaussian");
      Assert (Pr.Is_Gaussian_Prime (V ("0"), V ("5")) = 0, "5i is not");
      Assert (Pr.Is_Gaussian_Prime (V ("1"), V ("-1")) = 2, "1-i is");
      Assert (not Pr.Is_Safe_Prime (V ("-7")), "negative is not safe");
      Assert (Pr.Is_Safe_Prime (V ("11")) and then Pr.Is_Safe_Prime (V ("23"))
              and then not Pr.Is_Safe_Prime (V ("13")), "safe primes");
      Assert (not Pr.Is_Chen_Prime (V ("-5"))
              and then Pr.Is_Chen_Prime (V ("5"))
              and then not Pr.Is_Chen_Prime (V ("9")), "Chen small");
      Assert (Pr.Is_Chen_Prime (V ("2")) and then Pr.Is_Chen_Prime (V ("23"))
              and then not Pr.Is_Chen_Prime (V ("43")),
              "Chen semiprime and prime successors");
      Assert (Pr.Is_Delicate_Prime (V ("294001"))
              and then not Pr.Is_Delicate_Prime (V ("-7"))
              and then not Pr.Is_Delicate_Prime (V ("11"))
              and then Pr.Is_Delicate_Prime (V ("2"), V ("3")),
              "delicate small");
      Assert (Pr.Is_Perrin_Pseudoprime (V ("101"), V ("3"))
              and then not Pr.Is_Perrin_Pseudoprime (V ("8"), V ("3"))
              and then Pr.Is_Perrin_Pseudoprime (V ("23"), V ("3")),
              "Perrin restricted");
      Assert (Pr.Is_Frobenius_Pseudoprime (V ("101"), V ("1"), V ("-1"))
              and then not Pr.Is_Frobenius_Pseudoprime
                             (V ("100"), V ("1"), V ("-1"))
              and then Pr.Is_Frobenius_Pseudoprime
                         (V ("3"), V ("1"), V ("-1")),
              "Frobenius with parameters");
      Assert (not Pr.Is_Frobenius_Khashin_Pseudoprime (V ("-7"))
              and then not Pr.Is_Frobenius_Underwood_Pseudoprime (V ("9")),
              "Frobenius variants on small composites");
   end Small_Values;
   --  Criterion 2: Is_Prime of the big tier against the native Is_Prime on
   --  2,000 values below 2**63 from the project's seeded generator (seed
   --  Prop_Support.Default_Seed). Every second value is moved to its
   --  predecessor prime so that primes are well represented.
   procedure Compare_Native (T : in out Test_Case'Class) is
      Sample_Count : constant := 2_000;
      Limit : constant Math_Prime_Util.U64 := 2 ** 63;
      Seed : Math_Prime_Util.U64 := Prop_Support.Default_Seed;
      V : Math_Prime_Util.U64;
      Primes_Seen : Natural := 0;
   begin
      Assert (T.Name /= null, "named native comparison");
      for I in 1 .. Sample_Count loop
         V := Prop_Support.Below (Seed, Limit);
         if I mod 2 = 0 then
            declare
               Prev : constant Math_Prime_Util.Int.Optional_U64 :=
                 Math_Prime_Util.Sieve.Prev_Prime (V);
            begin
               if Prev.Defined then
                  V := Prev.Value;
               end if;
            end;
         end if;
         declare
            Native : constant Math_Prime_Util.Primality.Prime_Result :=
              Math_Prime_Util.Primality.Is_Prime (V);
            Big : constant Pr.Prime_Result := Pr.Is_Prime (To_Big (V));
         begin
            Assert (Big = Native, "Is_Prime differs at draw" & I'Image
                    & " value " & Image (To_Big (V)));
            if Native /= 0 then
               Primes_Seen := Primes_Seen + 1;
            end if;
         end;
      end loop;
      Assert (Primes_Seen >= 1_000, "the sample holds many primes");
   end Compare_Native;
   --  Criterion 3: the fixture rows of next_prime and prev_prime on 99 to
   --  101 digit inputs (the 333-bit rows of the fixture generator)
   --  give the known adjacent primes. Each answer is checked against the
   --  row, and the neighbour on the other side must not skip over the input.
   procedure Adjacent_Primes (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_primality");
      Checked : Natural := 0;
   begin
      Assert (T.Name /= null, "named adjacent primes");
      for C of Rows loop
         declare
            F : constant String := To_String (C.Func);
            Digits_In : constant Natural := Length (C.Args.First_Element);
         begin
            if F in "next_prime" | "prev_prime"
              and then Digits_In in 99 .. 101
            then
               Check_Row ("bigint_primality.tsv", C, Compute (C));
               declare
                  N : constant BI.Big_Integer := Big_Arg (C, 1);
                  Answer : constant BI.Big_Integer :=
                    Value (To_String (C.Result));
               begin
                  if F = "next_prime" then
                     Assert (Pr.Prev_Prime (Answer).Value <= N,
                             "no prime between the input and its successor");
                  else
                     Assert (Pr.Next_Prime (Answer) >= N,
                             "no prime between the predecessor and the input");
                  end if;
               end;
               Checked := Checked + 1;
            end if;
         end;
      end loop;
      Assert (Checked >= 4, "100-digit rows of both searches were checked");
   end Adjacent_Primes;
   overriding function Name (T : Primality_Case) return AUnit.Message_String is
     (AUnit.Format ("Big primality"));
   overriding procedure Register_Tests (T : in out Primality_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine
        (T, Contracts'Access, "contract errors");
      Registration.Register_Routine (T, Small_Values'Access, "small values");
      Registration.Register_Routine
        (T, Compare_Native'Access, "native comparison");
      Registration.Register_Routine
        (T, Adjacent_Primes'Access, "100-digit neighbours");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Primality_Case));
      return Result;
   end Suite;
end Compat_Big_Primality;
