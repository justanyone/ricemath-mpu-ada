with Ada.Assertions;
with Ada.Exceptions;
with Ada.Containers;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util;
with Math_Prime_Util.Big;

package body Compat_Big_Arith is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type AUnit.Message_String;
   use type U64;
   use type U128;
   use type I128;

   type Big_Case is new Test_Case with null record;
   overriding function Name (T : Big_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Big_Case);

   procedure Decimal (T : in out Test_Case'Class) is
      procedure Round_Trip (Text : String) is
      begin
         Assert (Image (Value (Text)) = Text, "decimal round trip " & Text);
      end Round_Trip;
      procedure Reject (Text : String) is
      begin
         declare
            N : constant BI.Big_Integer := Value (Text);
         begin
            Assert (not BI.Is_Valid (N), "invalid input accepted: " & Text);
         end;
      exception
         when Constraint_Error => null;
      end Reject;
      Long : constant String (1 .. 1_000) := [others => '9'];
      Slice : constant String := "x-123y";
   begin
      Assert (T.Name /= null, "named Big test");
      Round_Trip ("0");
      Round_Trip ("1");
      Round_Trip ("2");
      Round_Trip ("-1");
      Round_Trip (Long);
      Round_Trip ("-" & Long);
      Assert (Image (Value (Slice (2 .. 5))) = "-123", "slice bounds");
      Assert (Image (Value ("00012")) = "12", "leading zeros");
      Assert (Image (Value ("-000")) = "0", "negative zero");
      Reject ("");
      Reject ("-");
      Reject ("+1");
      Reject (" 1");
      Reject ("1 ");
      Reject ("1" & ASCII.HT);
      Reject ("1" & ASCII.LF);
      Reject ("1_0");
      Reject ("16#FF#");
      Reject ("1a");
      Reject ("--1");
      Reject ("1-2");
   end Decimal;

   procedure Boundaries (T : in out Test_Case'Class) is
      type Big_Array is array (Positive range <>) of BI.Big_Integer;
      Values : constant Big_Array :=
        [Value ("0"), Value ("1"), Value ("2"),
         Value ("4294967295"), Value ("4294967296"),
         Value ("4294967297"), Value ("9223372036854775807"),
         Value ("9223372036854775808"), Value ("9223372036854775809"),
         Value ("18446744073709551615"),
         Value ("18446744073709551616"),
         Value ("340282366920938463463374607431768211455"),
         Value ("340282366920938463463374607431768211456"),
         Value ("-170141183460469231731687303715884105728"),
         Value ("170141183460469231731687303715884105727"),
         Value ("-170141183460469231731687303715884105729"),
         Value ("170141183460469231731687303715884105728"),
         Value ("-1")];
      procedure Reject_Narrowing (N : BI.Big_Integer; Kind : Positive) is
      begin
         if Kind = 1 then
            Assert (To_U64 (N) = 0, "rejected U64");
         elsif Kind = 2 then
            Assert (To_U128 (N) = 0, "rejected U128");
         else
            Assert (To_I128 (N) = 0, "rejected I128");
         end if;
         Assert (False, "out of range narrowing accepted");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error => null;
      end Reject_Narrowing;
   begin
      Assert (T.Name /= null, "named Big boundaries");
      for N of Values loop
         Assert (Fits_U64 (N) =
                   (N >= 0 and then N < BI.To_Big_Integer (2) ** 64),
                 "U64 range " & Image (N));
         Assert (Fits_U128 (N) =
                   (N >= 0 and then N < BI.To_Big_Integer (2) ** 128),
                 "U128 range " & Image (N));
         Assert (Fits_I128 (N) =
                   (N >= -(BI.To_Big_Integer (2) ** 127)
                    and then N < BI.To_Big_Integer (2) ** 127),
                 "I128 range " & Image (N));
         if Fits_U64 (N) then
            Assert (To_Big (To_U64 (N)) = N, "U64 exact");
         else
            Reject_Narrowing (N, 1);
         end if;
         if Fits_U128 (N) then
            Assert (To_Big (To_U128 (N)) = N, "U128 exact");
         else
            Reject_Narrowing (N, 2);
         end if;
         if Fits_I128 (N) then
            Assert (To_Big (To_I128 (N)) = N, "I128 exact");
         else
            Reject_Narrowing (N, 3);
         end if;
      end loop;
      Assert (Image (To_Big (U64'Last)) = "18446744073709551615",
              "U64 max");
      Assert (Image (To_Big (U128'Last)) =
                "340282366920938463463374607431768211455", "U128 max");
      Assert (Image (To_Big (I128'First)) =
                "-170141183460469231731687303715884105728", "I128 min");
      Assert (Image (To_Big (I128'Last)) =
                "170141183460469231731687303715884105727", "I128 max");
      Assert (not Undefined.Defined, "undefined has no payload");
      declare
         O : constant Optional_Big := (True, Values (13));
         Items : Int_Vector;
      begin
         Items.Append (O.Value);
         Assert (O.Defined and then Items.First_Element = Values (13),
                 "defined optional and shared vector");
      end;
   end Boundaries;

   procedure Helpers (T : in out Test_Case'Class) is
      C : Fixture_Support.Case_Record;
      function Number return BI.Big_Integer is
        (Value ("340282366920938463463374607431768211456"));
      function Bad_Number return BI.Big_Integer is (Value ("+1"));
      function Bad_Contract return BI.Big_Integer is
        (raise Ada.Assertions.Assertion_Error with "test contract");
      function Other_Error return BI.Big_Integer is
        (raise Program_Error with "test propagation");
      procedure Bad_Words (Text : String) is
      begin
         C.Result := To_Unbounded_String (Text);
         Assert (Result_Words (C).Is_Empty, "invalid words accepted");
         Assert (False, "invalid words must raise");
      exception
         when Constraint_Error => null;
      end Bad_Words;
   begin
      Assert (T.Name /= null, "named fixture helper test");
      C.Func := To_Unbounded_String ("parent_helper");
      C.Line_Number := 42;
      C.Args.Append (To_Unbounded_String (Image (Number)));
      Assert (Big_Arg (C, 1) = Number, "argument retains precision");
      C.Result := To_Unbounded_String ("-1 0 " & Image (Number));
      declare
         Words : constant Fixture_Support.String_Vectors.Vector :=
           Result_Words (C);
      begin
         Assert (Words.Length = 3 and then Words (1) = "-1"
                 and then Words (2) = "0"
                 and then Words (3) = Image (Number), "result words");
      end;
      C.Result := Null_Unbounded_String;
      Assert (Result_Words (C).Is_Empty, "empty list");
      C.Result := To_Unbounded_String ("123");
      Assert (Result_Words (C).Length = 1, "single word");
      Bad_Words (" 1");
      Bad_Words ("1 ");
      Bad_Words ("1  2");
      C.Result := To_Unbounded_String (Image (Number));
      Check_Row ("bigint_arith.tsv", C, Error_Or_Image (Number'Access));
      begin
         Check_Row ("bigint_arith.tsv", C, "wrong");
         Assert (False, "mismatch accepted");
      exception
         when E : Ada.Assertions.Assertion_Error =>
            declare
               Message : constant String :=
                 Ada.Exceptions.Exception_Message (E);
            begin
               Assert (Ada.Strings.Fixed.Index
                         (Message, "bigint_arith.tsv:42 parent_helper") > 0,
                       "diagnostic identifies fixture row: " & Message);
            end;
      end;
      Assert (Error_Or_Image (Bad_Number'Access) = "ERROR", "CE mapping");
      Assert (Error_Or_Image (Bad_Contract'Access) = "ERROR", "AE mapping");
      C.Error := True;
      Check_Row ("bigint_arith.tsv", C, "ERROR");
      C.Error := False;
      C.Undef := True;
      Check_Row ("bigint_arith.tsv", C, "undef");
      begin
         Assert (Error_Or_Image (Other_Error'Access) = "ERROR", "propagate");
         Assert (False, "program error swallowed");
      exception
         when Program_Error => null;
      end;
   end Helpers;

   procedure Accounting (T : in out Test_Case'Class) is
      procedure Reject (Replayed, Skipped, Expected : Natural) is
      begin
         begin
            Report ("big-foundation-invalid", Replayed, Skipped, Expected);
         exception
            when Ada.Assertions.Assertion_Error => return;
         end;
         Assert (False, "invalid accounting accepted");
      end Reject;
   begin
      Assert (T.Name /= null, "named accounting test");
      Report ("big-foundation", 2, 1, 3);
      Report ("big-foundation-empty", 0, 0, 0);
      Reject (1, 1, 3);
      Reject (4, 0, 3);
      Reject (Natural'Last, 1, Natural'Last);
   end Accounting;

   overriding function Name (T : Big_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Big foundation");
   end Name;

   overriding procedure Register_Tests (T : in out Big_Case) is
   begin
      Registration.Register_Routine (T, Decimal'Access, "decimal parsing");
      Registration.Register_Routine
        (T, Boundaries'Access, "native boundaries");
      Registration.Register_Routine (T, Helpers'Access, "fixture helpers");
      Registration.Register_Routine
        (T, Accounting'Access, "replay accounting");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      declare
         type Big_Case_Access is access all Big_Case;
         Item : constant Big_Case_Access := new Big_Case;
      begin
         Result.Add_Test (Item);
      end;
      return Result;
   end Suite;
end Compat_Big_Arith;
