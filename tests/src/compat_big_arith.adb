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
with Math_Prime_Util.Big.Arith;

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

   package Ar renames Math_Prime_Util.Big.Arith;
   type Modular_Case is new Test_Case with null record;
   overriding function Name (T : Modular_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Modular_Case);

   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_arith");
      Modular, Euclidean, Symbols : Natural := 0;
      function Compute (C : Fixture_Support.Case_Record) return String is
         F : constant String := To_String (C.Func);
         A : constant BI.Big_Integer := Big_Arg (C, 1);
         B : constant BI.Big_Integer := Big_Arg (C, 2);
         O : Optional_Big;
      begin
         if F = "gcd" then
            return Image (Ar.Gcd (A, B));
         elsif F = "lcm" then
            return Image (Ar.Lcm (A, B));
         elsif F = "gcdext" then
            declare
               E : constant Ar.Bezout_Result := Ar.Gcdext (A, B);
            begin
               return Image (E.D) & " " & Image (E.X) & " " & Image (E.Y);
            end;
         elsif F = "jacobi" then
            return Image (BI.To_Big_Integer (Ar.Jacobi (A, B)));
         elsif F = "kronecker" then
            return Image (BI.To_Big_Integer (Ar.Kronecker (A, B)));
         elsif F = "invmod" then
            O := Ar.Invmod (A, B);
         else
            declare
               N : constant BI.Big_Integer := Big_Arg (C, 3);
            begin
               if F = "addmod" then
                  O := Ar.Addmod (A, B, N);
               elsif F = "mulmod" then
                  O := Ar.Mulmod (A, B, N);
               elsif F = "powmod" then
                  O := Ar.Powmod (A, B, N);
               elsif F = "divmod" then
                  O := Ar.Divmod (A, B, N);
               else
                  raise Program_Error with "unknown replay function";
               end if;
            end;
         end if;
         return (if O.Defined then Image (O.Value) else "undef");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            return "ERROR";
      end Compute;
   begin
      Assert (T.Name /= null, "named modular replay");
      for C of Rows loop
         declare
            F : constant String := To_String (C.Func);
         begin
            if F in "addmod" | "mulmod" | "powmod" | "invmod" | "divmod" then
               Check_Row ("bigint_arith.tsv", C, Compute (C));
               Modular := Modular + 1;
            elsif F in "gcd" | "lcm" | "gcdext" then
               Check_Row ("bigint_arith.tsv", C, Compute (C));
               Euclidean := Euclidean + 1;
            elsif F in "jacobi" | "kronecker" then
               Check_Row ("bigint_arith.tsv", C, Compute (C));
               Symbols := Symbols + 1;
            end if;
         end;
      end loop;
      Report ("big-modular", Modular, 0, 130);
      Report ("big-euclidean", Euclidean, 0, 105);
      Report ("big-symbols", Symbols, 0, 94);
      Report ("big-arith", Modular + Euclidean + Symbols, 0, 329);
   end Replay;

   procedure Modular_Edges (T : in out Test_Case'Class) is
      Z : constant BI.Big_Integer := Value ("0");
      One : constant BI.Big_Integer := Value ("1");
      Two : constant BI.Big_Integer := Value ("2");
      Four : constant BI.Big_Integer := Value ("4");
      Seven : constant BI.Big_Integer := Value ("7");
      procedure Check (O : Optional_Big; Expected : String) is
      begin
         Assert (O.Defined and then Image (O.Value) = Expected,
                 "modular edge expected " & Expected);
      end Check;
   begin
      Assert (T.Name /= null, "named modular edges");
      Assert (not Ar.Addmod (One, Two, Z).Defined, "add zero modulus");
      Assert (not Ar.Mulmod (One, Two, Z).Defined, "mul zero modulus");
      Assert (not Ar.Powmod (One, Z, Z).Defined, "pow zero modulus");
      Assert (not Ar.Invmod (One, Z).Defined, "inv zero modulus");
      Assert (not Ar.Divmod (One, Two, Z).Defined, "div zero modulus");
      Check (Ar.Addmod (-One, -Two, -Seven), "4");
      Check (Ar.Mulmod (-Two, Four, -Seven), "6");
      Check (Ar.Powmod (Two, -Two, Seven), "2");
      Check (Ar.Powmod (-Two, Seven, Seven), "5");
      Check (Ar.Powmod (Z, Z, Seven), "1");
      Check (Ar.Powmod (Z, Two, Seven), "0");
      Check (Ar.Invmod (-Two, -Seven), "3");
      Check (Ar.Divmod (-One, Two, -Seven), "3");
      Assert (not Ar.Powmod (Two, -One, Four).Defined, "nonunit power");
      Assert (not Ar.Powmod (Z, -One, Seven).Defined, "zero inverse");
      Assert (not Ar.Invmod (Z, Seven).Defined, "zero nonunit");
      Assert (not Ar.Divmod (Z, Two, Four).Defined, "nonunit division");
      Check (Ar.Addmod (Two, Four, One), "0");
      Check (Ar.Mulmod (Two, Four, One), "0");
      Check (Ar.Powmod (Z, -One, -One), "0");
      Check (Ar.Invmod (Z, One), "0");
      Check (Ar.Divmod (Two, Z, One), "0");
   end Modular_Edges;

   procedure Euclidean_Edges (T : in out Test_Case'Class) is
      type Big_Array is array (Positive range <>) of BI.Big_Integer;
      Values : constant Big_Array :=
        [Value ("0"), Value ("1"), Value ("2"), Value ("-1"),
         Value ("4294967295"), Value ("4294967297"),
         Value ("9223372036854775807"), Value ("9223372036854775809"),
         Value ("18446744073709551615"),
         Value ("340282366920938463463374607431768211455"),
         Value ("340282366920938463463374607431768211456")];
   begin
      Assert (T.Name /= null, "named Euclidean edges");
      for A of Values loop
         for B of Values loop
            declare
               E : constant Ar.Bezout_Result := Ar.Gcdext (-A, B);
               D : constant BI.Big_Integer := Ar.Gcd (A, B);
               L : constant BI.Big_Integer := Ar.Lcm (-A, -B);
            begin
               Assert (E.D = D and then -A * E.X + B * E.Y = D,
                       "extended GCD identity");
               Assert (L >= 0 and then L * D = abs (A * B),
                       "LCM product identity");
               Assert (Ar.Gcd (-B, -A) = D, "GCD sign and then symmetry");
               if A = 0 or else B = 0 then
                  Assert (L = 0, "zero LCM");
               end if;
            end;
         end loop;
      end loop;
      declare
         E : constant Ar.Bezout_Result := Ar.Gcdext (Value ("0"), Value ("0"));
      begin
         Assert (E.D = 0 and then E.X = 0 and then E.Y = 0,
                 "zero Bezout result");
      end;
   end Euclidean_Edges;

   procedure Symbol_Edges (T : in out Test_Case'Class) is
      function K (A, B : Integer) return Integer is
        (Ar.Kronecker (BI.To_Big_Integer (A), BI.To_Big_Integer (B)));
      procedure Reject (B : Integer) is
      begin
         begin
            declare
               J : constant Integer :=
                 Ar.Jacobi (Value ("1"), BI.To_Big_Integer (B));
            begin
               Assert (J in -1 .. 1, "Jacobi result range");
            end;
         exception
            when Ada.Assertions.Assertion_Error => return;
         end;
         Assert (False, "Jacobi accepted invalid denominator");
      end Reject;
   begin
      Assert (T.Name /= null, "named symbol edges");
      Assert (K (0, 0) = 0 and then K (1, 0) = 1 and then K (-1, 0) = 1,
              "zero denominator");
      Assert (K (0, 1) = 1 and then K (0, -1) = 1 and then K (0, 3) = 0,
              "zero numerator");
      Assert (K (-3, -1) = -1 and then K (3, -1) = 1, "negative unit");
      Assert (K (2, 2) = 0 and then K (3, 2) = -1 and then K (5, 2) = -1
              and then K (7, 2) = 1 and then K (3, 4) = 1, "even denominator");
      Assert (K (-1, 3) = -1 and then K (-1, 5) = 1, "negative numerator");
      for A in -16 .. 16 loop
         for B in 0 .. 8 loop
            Assert (Ar.Jacobi (BI.To_Big_Integer (A),
                              BI.To_Big_Integer (2 * B + 1)) =
                      K (A, 2 * B + 1), "Jacobi agrees with Kronecker");
         end loop;
      end loop;
      Reject (0);
      Reject (-1);
      Reject (2);
   end Symbol_Edges;

   overriding function Name (T : Modular_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Big modular");
   end Name;

   overriding procedure Register_Tests (T : in out Modular_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine
        (T, Modular_Edges'Access, "modular edges");
      Registration.Register_Routine
        (T, Euclidean_Edges'Access, "Euclidean edges");
      Registration.Register_Routine (T, Symbol_Edges'Access, "symbol edges");
   end Register_Tests;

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
      declare
         type Modular_Case_Access is access all Modular_Case;
         Item : constant Modular_Case_Access := new Modular_Case;
      begin
         Result.Add_Test (Item);
      end;
      return Result;
   end Suite;
end Compat_Big_Arith;
