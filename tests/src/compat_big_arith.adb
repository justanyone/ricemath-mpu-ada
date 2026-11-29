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
   --  Compute one parent-family fixture row; errors map to ERROR.
   function Parent_Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      B : constant BI.Big_Integer := Big_Arg (C, 2);
      O : Optional_Big;
   begin
      if F = "gcdext" then
         declare
            E : constant Ar.Bezout_Result := Ar.Gcdext (A, B);
         begin
            return Image (E.D) & " " & Image (E.X) & " " & Image (E.Y);
         end;
      elsif F in "gcd" | "lcm" | "jacobi" | "kronecker" then
         return Image
           ((if F = "gcd" then Ar.Gcd (A, B)
             elsif F = "lcm" then Ar.Lcm (A, B)
             elsif F = "jacobi" then BI.To_Big_Integer (Ar.Jacobi (A, B))
             else BI.To_Big_Integer (Ar.Kronecker (A, B))));
      elsif F = "invmod" then
         O := Ar.Invmod (A, B);
      else
         declare
            N : constant BI.Big_Integer := Big_Arg (C, 3);
         begin
            O := (if F = "addmod" then Ar.Addmod (A, B, N)
                  elsif F = "mulmod" then Ar.Mulmod (A, B, N)
                  elsif F = "powmod" then Ar.Powmod (A, B, N)
                  else Ar.Divmod (A, B, N));
         end;
      end if;
      return (if O.Defined then Image (O.Value) else "undef");
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Parent_Compute;
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_arith");
      Modular, Euclidean, Symbols : Natural := 0;
   begin
      Assert (T.Name /= null, "named modular replay");
      for C of Rows loop
         declare
            F : constant String := To_String (C.Func);
         begin
            if F in "addmod" | "mulmod" | "powmod" | "invmod" | "divmod" then
               Check_Row ("bigint_arith.tsv", C, Parent_Compute (C));
               Modular := Modular + 1;
            elsif F in "gcd" | "lcm" | "gcdext" then
               Check_Row ("bigint_arith.tsv", C, Parent_Compute (C));
               Euclidean := Euclidean + 1;
            elsif F in "jacobi" | "kronecker" then
               Check_Row ("bigint_arith.tsv", C, Parent_Compute (C));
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
      Two : constant BI.Big_Integer := Value ("2");
      Seven : constant BI.Big_Integer := Value ("7");
      P : constant Optional_Big := Ar.Powmod (Two, -Two, Seven);
   begin
      Assert (T.Name /= null, "named modular edges");
      Assert (P.Defined and then P.Value = 2, "negative exponent inverse");
      Assert (not Ar.Powmod (Two, -Two, Two * Two).Defined,
              "negative power requires a unit");
      Assert (Ar.Invmod (-Two, -Seven).Value = 3, "signed inverse");
      Assert (Ar.Powmod (Value ("0"), -Two, Value ("1")).Value = 0,
              "zero negative power modulo one");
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
      declare
         A : constant BI.Big_Integer := Value ("2") ** 3_299 + Value ("1");
      begin
         Assert (Ar.Lcm (A, A) = A,
                 "large equal LCM avoids oversized postcondition product");
      end;
      for A of Values loop
         for B of Values loop
            declare
               E : constant Ar.Bezout_Result := Ar.Gcdext (-A, B);
               D : constant BI.Big_Integer := Ar.Gcd (A, B);
               L : constant BI.Big_Integer := Ar.Lcm (-A, -B);
            begin
               Assert (E.D = D and then -A * E.X + B * E.Y = D,
                       "extended GCD identity");
               Assert (L >= 0
                       and then (if A = 0 or else B = 0 then L = 0
                                 else L mod abs A = 0
                                   and then L mod abs B = 0
                                   and then L / abs A = abs B / D),
                       "LCM divisibility and quotient identity");
               Assert (Ar.Gcd (-B, -A) = D, "GCD sign and symmetry");

            end;
         end loop;
      end loop;
   end Euclidean_Edges;
   procedure Symbol_Edges (T : in out Test_Case'Class) is
      function K (A, B : Integer) return Integer is
        (Ar.Kronecker (BI.To_Big_Integer (A), BI.To_Big_Integer (B)));
      function Accepted (B : Integer) return Boolean is
      begin
         return Ar.Jacobi (Value ("1"), BI.To_Big_Integer (B)) in -1 .. 1;
      exception
         when Ada.Assertions.Assertion_Error => return False;
      end Accepted;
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
      Assert (not Accepted (0) and then not Accepted (-1)
              and then not Accepted (2), "invalid Jacobi denominator");
   end Symbol_Edges;
   type Complete_Case is new Test_Case with null record;
   overriding function Name (T : Complete_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Complete_Case);
   --  Compute one root, logarithm, power, valuation or combinatorics row.
   function New_Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      function Flag (B : Boolean) return String is (if B then "1" else "0");
      function Img (N : Natural) return String is
        (Image (BI.To_Big_Integer (N)));
   begin
      if F = "is_square" then
         return Flag (Ar.Is_Square (A));
      elsif F = "sqrtint" then
         return Image (Ar.Sqrtint (A));
      elsif F = "factorial" then
         return Image (Ar.Factorial (A));
      elsif F = "is_power_exp" then
         return Img (Ar.Is_Power_Exp (A));
      end if;
      declare
         B : constant BI.Big_Integer := Big_Arg (C, 2);
      begin
         if F = "rootint" then
            return Image (Ar.Rootint (A, B));
         elsif F = "logint" then
            return Img (Ar.Logint (A, B));
         elsif F = "is_power" then
            return Flag (Ar.Is_Power (A, B));
         elsif F = "binomial" then
            return Image (Ar.Binomial (A, B));
         end if;
         declare
            O : constant Optional_Big := Ar.Valuation (A, B);
         begin
            return (if O.Defined then Image (O.Value) else "undef");
         end;
      end;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end New_Compute;
   procedure Complete_Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_arith");
      Roots, Logs, Combinat, Parent : Natural := 0;
   begin
      Assert (T.Name /= null, "named complete replay");
      for C of Rows loop
         declare
            F : constant String := To_String (C.Func);
         begin
            if F in "is_square" | "sqrtint" | "rootint" then
               Check_Row ("bigint_arith.tsv", C, New_Compute (C));
               Roots := Roots + 1;
            elsif F in "logint" | "is_power" | "is_power_exp" then
               Check_Row ("bigint_arith.tsv", C, New_Compute (C));
               Logs := Logs + 1;
            elsif F in "valuation" | "factorial" | "binomial" then
               Check_Row ("bigint_arith.tsv", C, New_Compute (C));
               Combinat := Combinat + 1;
            else
               Check_Row ("bigint_arith.tsv", C, Parent_Compute (C));
               Parent := Parent + 1;
            end if;
         end;
      end loop;
      Assert (Roots = 163 and then Logs = 231 and then Combinat = 46
              and then Parent = 329, "row groups");
      Report ("big-arith-all", Roots + Logs + Combinat + Parent, 0, 769);
   end Complete_Replay;
   function Big (N : Integer) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   procedure Root_Edges (T : in out Test_Case'Class) is
      Two : constant BI.Big_Integer := Big (2);
      Bases : constant array (Positive range <>) of BI.Big_Integer :=
        [Big (0), Big (1), Big (2), Big (3), Big (10), Two ** 32 - 1,
         Two ** 32, Two ** 32 + 1, Two ** 63 + 1, Two ** 64 - 1,
         Two ** 64 + 1, Two ** 127 - 1];
   begin
      Assert (T.Name /= null, "named root edges");
      for R of Bases loop
         declare
            Sq : constant BI.Big_Integer := R * R;
         begin
            Assert (Ar.Is_Square (Sq), "exact square " & Image (R));
            Assert (Ar.Sqrtint (Sq) = R, "sqrt of exact square");
            Assert (Ar.Rootint (Sq, Two) = R, "square root by Rootint");
            Assert (Ar.Rootint (Sq * R, Big (3)) = R, "exact cube root");
            Assert (Ar.Is_Power (Sq * R, Big (3)), "exact cube");
            if R >= 2 then
               Assert (not Ar.Is_Square (Sq - 1), "square minus one");
               Assert (not Ar.Is_Square (Sq + 1), "square plus one");
               Assert (Ar.Sqrtint (Sq - 1) = R - 1, "floor below square");
               Assert (Ar.Sqrtint (Sq + 1) = R, "floor above square");
               Assert (Ar.Rootint (Sq * R - 1, Big (3)) = R - 1,
                       "floor below cube");
               Assert (Ar.Rootint (Sq * R + 1, Big (3)) = R,
                       "floor above cube");
               Assert (not Ar.Is_Power (Sq * R + 1, Big (3)),
                       "adjacent nonpower");
               Assert (not Ar.Is_Power (Sq * R - 1, Big (3)),
                       "adjacent nonpower below");
            end if;
         end;
      end loop;
      Assert (not Ar.Is_Square (Big (-1)) and then not Ar.Is_Square (Big (-4)),
              "negative is not a square");
      Assert (Ar.Is_Square (Big (0)) and then Ar.Is_Square (Big (1)),
              "zero and one are squares");
      Assert (not Ar.Is_Square (Big (2)) and then not Ar.Is_Square (Big (3)),
              "two and three are not squares");
      Assert (Ar.Sqrtint (Big (0)) = 0 and then Ar.Sqrtint (Big (1)) = 1
              and then Ar.Sqrtint (Big (3)) = 1
              and then Ar.Sqrtint (Big (4)) = 2, "small floor roots");
      Assert (Ar.Rootint (Big (0), Big (5)) = 0
              and then Ar.Rootint (Big (7), Big (1)) = 7
              and then Ar.Rootint (Big (7), Two ** 70) = 1
              and then Ar.Rootint (Two ** 64 - 1, Big (64)) = 1
              and then Ar.Rootint (Two ** 64, Big (64)) = 2,
              "root edge exponents");
      Assert (Ar.Rootint (Two ** 127, Big (127)) = 2
              and then Ar.Rootint (Two ** 127 - 1, Big (127)) = 1,
              "power of two boundary");
   end Root_Edges;
   procedure Power_Edges (T : in out Test_Case'Class) is
      Two : constant BI.Big_Integer := Big (2);
      Bases : constant array (Positive range <>) of Integer :=
        [2, 3, 5, 7, 10, 12];
      Helper_Bases : constant array (Positive range <>) of Integer :=
        [-7, -1, 0, 1, 9];
   begin
      Assert (T.Name /= null, "named power edges");
      for B in Helper_Bases'Range loop
         for E in 0 .. 8 loop
            declare
               Base : constant BI.Big_Integer := Big (Helper_Bases (B));
               Expected : BI.Big_Integer := Big (1);
            begin
               for I in 1 .. E loop
                  Expected := Expected * Base;
               end loop;
               Assert (Ar.Big_Power (Base, E) = Expected,
                       "Big_Power repeated product");
            end;
         end loop;
      end loop;
      Assert (Ar.Big_Power (Big (-7), 1) = Big (-7),
              "Big_Power preserves a negative base at exponent one");
      for B in Bases'Range loop
         for E in 2 .. 40 loop
            declare
               Base : constant BI.Big_Integer := Big (Bases (B));
               N : constant BI.Big_Integer := Base ** E;
            begin
               Assert (Ar.Logint (N, Base) = E, "log of exact power");
               Assert (Ar.Logint (N - 1, Base) = E - 1, "log below power");
               Assert (Ar.Logint (N + 1, Base) = E, "log above power");
               Assert (Ar.Is_Power (N, Big (E)), "exact power");
               Assert (not Ar.Is_Power (N + 1, Big (E)), "power plus one");
               Assert (not Ar.Is_Power (N - 1, Big (E)), "power minus one");
               Assert (Ar.Is_Power_Exp (N) mod E = 0
                       and then Ar.Is_Power_Exp (N) >= E, "maximal exponent");
               Assert (Ar.Is_Power (-N, Big (E)) = (E mod 2 = 1),
                       "negative power parity");
               Assert (Ar.Is_Power (N, Big (0)), "any power");
            end;
         end loop;
      end loop;
      Assert (Ar.Is_Power_Exp (Two ** 61) = 61
              and then Ar.Is_Power_Exp (Big (3) ** 40) = 40
              and then Ar.Is_Power_Exp (Big (6) ** 30) = 30
              and then Ar.Is_Power_Exp (-(Two ** 63)) = 63
              and then Ar.Is_Power_Exp (-(Two ** 64)) = 0,
              "exponent spot checks");
      Assert (Ar.Is_Power_Exp (-(Two ** 6)) = 3
              and then Ar.Is_Power_Exp (-(Big (4))) = 0
              and then Ar.Is_Power_Exp (-(Big (8))) = 3,
              "negative odd exponents only");
      for N in -3 .. 3 loop
         Assert (Ar.Is_Power_Exp (Big (N)) = 0, "small magnitudes");
      end loop;
      Assert (Ar.Is_Power_Exp (Big (4)) = 2
              and then Ar.Is_Power_Exp (Big (5)) = 0
              and then Ar.Is_Power_Exp (Big (9)) = 2
              and then Ar.Is_Power_Exp (Big (-27)) = 3, "first powers");
      Assert (Ar.Is_Power (Big (0), Big (5))
              and then Ar.Is_Power (Big (1), Big (5))
              and then Ar.Is_Power (Big (-1), Big (3))
              and then not Ar.Is_Power (Big (-1), Big (2))
              and then Ar.Is_Power (Big (-5), Big (1))
              and then not Ar.Is_Power (Big (2), Two ** 70)
              and then Ar.Is_Power (Big (1), Two ** 70)
              and then not Ar.Is_Power (Big (3), Big (0)),
              "zero and unit cases");
      Assert (Ar.Logint (Two ** 4_096, Two) = 4_096,
              "large logarithm beyond bigint intermediate limit");
      Assert (Ar.Logint (Big (10) ** 1_024, Big (10)) = 1_024
              and then Ar.Logint (Big (3) ** 2_048, Big (3)) = 2_048,
              "large exact logarithms by nonbinary bases");
      Assert (Ar.Logint (Big (1), Big (2)) = 0
              and then Ar.Logint (Big (2), Big (2)) = 1
              and then Ar.Logint (Two ** 64 - 1, Two) = 63
              and then Ar.Logint (Two ** 64, Two) = 64
              and then Ar.Logint (Two ** 128 + 1, Two ** 64) = 2
              and then Ar.Logint (Big (99), Big (100)) = 0,
              "logarithm boundaries");
   end Power_Edges;
   procedure Combinat_Edges (T : in out Test_Case'Class) is
      Two : constant BI.Big_Integer := Big (2);
      Fact : BI.Big_Integer := Big (1);
   begin
      Assert (T.Name /= null, "named combinatorics edges");
      for N in 0 .. 30 loop
         if N > 0 then
            Fact := Fact * Big (N);
         end if;
         Assert (Ar.Factorial (Big (N)) = Fact, "factorial recurrence");
         declare
            Row : BI.Big_Integer := Big (0);
         begin
            for K in 0 .. N loop
               Row := Row + Ar.Binomial (Big (N), Big (K));
               Assert (Ar.Binomial (Big (N), Big (K))
                       = Ar.Binomial (Big (N), Big (N - K)), "symmetry");
            end loop;
            Assert (Row = Two ** N, "row sum");
         end;
         Assert (Ar.Binomial (Big (N), Big (N + 1)) = 0
                 and then Ar.Binomial (Big (N), Big (-1)) = 0,
                 "outside the row");
      end loop;
      for N in -6 .. 10 loop
         for K in 1 .. 8 loop
            Assert (Ar.Binomial (Big (N), Big (K))
                    = Ar.Binomial (Big (N - 1), Big (K - 1))
                      + Ar.Binomial (Big (N - 1), Big (K)),
                    "Pascal rule for signed N");
         end loop;
         Assert (Ar.Binomial (Big (N), Big (0)) = 1, "zero index");
      end loop;
      for N in 1 .. 6 loop
         for K in 0 .. 6 loop
            Assert (Ar.Binomial (Big (-N), Big (K))
                    = (if K mod 2 = 0 then 1 else -1)
                      * Ar.Binomial (Big (N + K - 1), Big (K)),
                    "negative upper index");
         end loop;
      end loop;
      Assert (Ar.Binomial (Big (-3), Big (-5))
                = Ar.Binomial (Big (-3), Big (2))
              and then Ar.Binomial (Big (-3), Big (-2)) = 0,
              "negative index below negative upper");
      Assert (Ar.Factorial (Big (0)) = 1 and then Ar.Factorial (Big (1)) = 1,
              "factorial of zero and one");
      Assert (Ar.Binomial (Two ** 70, Two ** 70) = 1
              and then Ar.Binomial (Two ** 70, Two ** 70 - 1) = Two ** 70,
              "last two indices of a huge row");
      Assert (Ar.Binomial (Two ** 64 - 1, Big (1)) = Two ** 64 - 1
              and then Ar.Binomial (Two ** 64, Big (0)) = 1
              and then Ar.Binomial (Two ** 128, Big (1)) = Two ** 128
              and then Ar.Binomial (Two ** 64, Big (2))
                = Two ** 63 * (Two ** 64 - 1), "large upper index");
      for N in 1 .. 40 loop
         Assert (Ar.Valuation (Two ** N, Two).Value = Big (N)
                 and then Ar.Valuation (-(Big (3) ** N), Big (3)).Value
                         = Big (N)
                 and then Ar.Valuation (Big (10) ** N * 7, Big (10)).Value
                         = Big (N)
                 and then Ar.Valuation (Big (10) ** N * 7, Big (7)).Value = 1,
                 "valuation of exact powers");
      end loop;
      Assert (not Ar.Valuation (Big (0), Two).Defined
              and then Ar.Valuation (Big (1), Two).Value = 0
              and then Ar.Valuation (Big (-1), Big (5)).Value = 0
              and then Ar.Valuation (Big (9), Big (3) ** 2).Value = 1
              and then Ar.Valuation (Two ** 64 + 1, Two).Value = 0,
              "valuation zero and unit cases");
   end Combinat_Edges;
   procedure Contracts (T : in out Test_Case'Class) is
      Two : constant BI.Big_Integer := Big (2);
      function Try (Which : Positive) return BI.Big_Integer is
      begin
         case Which is
            when 1 => return Ar.Sqrtint (Big (-1));
            when 2 => return Ar.Rootint (Big (5), Big (0));
            when 3 => return Ar.Rootint (Big (-1), Two);
            when 4 => return Big (Ar.Logint (Big (0), Two));
            when 5 => return Big (Ar.Logint (Big (5), Big (1)));
            when 6 => return Ar.Valuation (Big (5), Big (1)).Value;
            when 7 => return Ar.Valuation (Big (5), Big (0)).Value;
            when 8 => return Ar.Factorial (Big (-1));
            when 9 => return Ar.Factorial (Two ** 64);
            when 10 => return Ar.Binomial (Two ** 70, Two ** 69);
            when others =>
               return Big (Boolean'Pos (Ar.Is_Power (Big (4), Big (-1))));
         end case;
      end Try;
   begin
      Assert (T.Name /= null, "named contract test");
      for Which in 1 .. 11 loop
         declare
            Raised : Boolean := False;
         begin
            begin
               Assert (Try (Which) /= Big (-12345), "unreachable");
            exception
               when Constraint_Error | Ada.Assertions.Assertion_Error =>
                  Raised := True;
            end;
            Assert (Raised, "contract error" & Which'Image);
         end;
      end loop;
   end Contracts;
   overriding function Name (T : Modular_Case) return AUnit.Message_String is
     (AUnit.Format ("Big modular"));
   overriding procedure Register_Tests (T : in out Modular_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine
        (T, Modular_Edges'Access, "modular edges");
      Registration.Register_Routine
        (T, Euclidean_Edges'Access, "Euclidean edges");
      Registration.Register_Routine (T, Symbol_Edges'Access, "symbol edges");
   end Register_Tests;
   overriding function Name (T : Complete_Case) return AUnit.Message_String is
     (AUnit.Format ("Big complete"));
   overriding procedure Register_Tests (T : in out Complete_Case) is
   begin
      Registration.Register_Routine
        (T, Complete_Replay'Access, "complete replay");
      Registration.Register_Routine (T, Root_Edges'Access, "root edges");
      Registration.Register_Routine (T, Power_Edges'Access, "power edges");
      Registration.Register_Routine
        (T, Combinat_Edges'Access, "combinatorics edges");
      Registration.Register_Routine (T, Contracts'Access, "contract errors");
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
      Result.Add_Test (Test_Case_Access'(new Big_Case));
      Result.Add_Test (Test_Case_Access'(new Modular_Case));
      Result.Add_Test (Test_Case_Access'(new Complete_Case));
      return Result;
   end Suite;
end Compat_Big_Arith;
