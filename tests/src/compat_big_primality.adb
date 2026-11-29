with Ada.Assertions;
with Ada.Containers;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Primality;
package body Compat_Big_Primality is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type AUnit.Message_String;
   package Pr renames Math_Prime_Util.Big.Primality;
   --  Rows of the nine functions in bigint_primality.tsv.
   Expected_Rows : constant := 1_802;
   type Primality_Case is new Test_Case with null record;
   overriding function Name (T : Primality_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Primality_Case);
   function Is_Replayed (F : String) return Boolean is
     (F in "lucas_sequence" | "is_lucas_pseudoprime"
        | "is_strong_lucas_pseudoprime" | "is_extra_strong_lucas_pseudoprime"
        | "is_almost_extra_strong_lucas_pseudoprime" | "is_pseudoprime"
        | "is_strong_pseudoprime" | "is_euler_pseudoprime"
        | "is_euler_plumb_pseudoprime");
   function Flag (B : Boolean) return String is (if B then "1" else "0");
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
      end if;
      return Flag (Pr.Is_Euler_Plumb_Pseudoprime (N));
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
   --  Every other row of the nine functions is replayed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_primality");
      Replayed, Skipped : Natural := 0;
   begin
      Assert (T.Name /= null, "named primality replay");
      for C of Rows loop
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
      Assert (Pr.Is_Lucas_Pseudoprime (V ("3")), "three");
      Assert (not Pr.Is_Strong_Pseudoprime (V ("1")), "one");
      Assert (Pr.Is_Strong_Pseudoprime (V ("2")), "two");
      Assert (Pr.Is_Euler_Plumb_Pseudoprime (V ("3")), "plumb three");
      Assert (Pr.Is_Almost_Extra_Strong_Lucas_Pseudoprime (V ("11")),
              "almost extra strong eleven");
   end Small_Values;
   overriding function Name (T : Primality_Case) return AUnit.Message_String is
     (AUnit.Format ("Big primality"));
   overriding procedure Register_Tests (T : in out Primality_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine
        (T, Contracts'Access, "contract errors");
      Registration.Register_Routine (T, Small_Values'Access, "small values");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Primality_Case));
      return Result;
   end Suite;
end Compat_Big_Primality;
