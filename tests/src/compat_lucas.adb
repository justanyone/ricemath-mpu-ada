with AUnit.Assertions;
with Ada.Assertions;
with AUnit.Test_Cases;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Lucas;

package body Compat_Lucas is
   use AUnit.Test_Cases;
   use Fixture_Support;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use Math_Prime_Util.Lucas;
   use type U64;
   use type I64;
   use type I128;
   package BI renames Math_Prime_Util.Big.BI;
   use type BI.Big_Integer;
   type Lucas_Case is new Test_Case with null record;
   type Lucas_Case_Access is access all Lucas_Case;
   overriding function Name (T : Lucas_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Lucas_Case);

   function Image (V : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (V), Ada.Strings.Both));
   function Image (V : Optional_Integer) return String is
     (if V.Defined then Image (V.Value) else "undef");

   function Evaluate (C : Case_Record; Func : String) return String;
   function Evaluate (C : Case_Record; Func : String) return String is
      function Signed (I : Positive) return I64 is
        (I64'Value (To_String (C.Args (I))));
      function Unsigned (I : Positive) return U64 is
        (U64'Value (To_String (C.Args (I))));
      R : Residue_Pair;
      S : Sequence_Result;
      Pair : Integer_Pair;
   begin
      if Func = "fibonacci" then
         return Image (Fibonacci (Signed (1)));
      elsif Func = "lucas_number" then
         return Image (Lucas_Number (Signed (1)));
      elsif Func = "lucasu" then
         return Image (Lucasu (Signed (1), Signed (2), Unsigned (3)));
      elsif Func = "lucasv" then
         return Image (Lucasv (Signed (1), Signed (2), Unsigned (3)));
      elsif Func = "lucasuv" then
         Pair := Lucasuv (Signed (1), Signed (2), Unsigned (3));
         return Image (Pair.U) & " " & Image (Pair.V);
      elsif Func = "lucas_sequence" then
         S := Lucas_Sequence
           (Unsigned (1), Signed (2), Signed (3), Unsigned (4));
         return Image (I128 (S.U)) & " " & Image (I128 (S.V)) &
           " " & Image (I128 (S.Qk));
      elsif Func = "lucasumod" then
         return Image (I128 (Lucasumod
           (Signed (1), Signed (2), Unsigned (3), Unsigned (4))));
      elsif Func = "lucasvmod" then
         return Image (I128 (Lucasvmod
           (Signed (1), Signed (2), Unsigned (3), Unsigned (4))));
      else
         R := Lucasuvmod
           (Signed (1), Signed (2), Unsigned (3), Unsigned (4));
         return Image (I128 (R.U)) & " " & Image (I128 (R.V));
      end if;
   end Evaluate;

   procedure Replay (Func : String);
   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("lucas"), Func);
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         --  Zero modulus undef rows map to the API's checked precondition.
         if (Func = "lucasumod" or else Func = "lucasvmod" or else
             Func = "lucasuvmod") and then C.Args (4) = "0"
         then
            declare
               Raised : Boolean := False;
            begin
               begin
                  declare
                     Actual : constant String := Evaluate (C, Func);
                  begin
                     AUnit.Assertions.Assert
                       (Actual'Length = 0, "zero modulus accepted");
                  end;
               exception
                  when Constraint_Error | Ada.Assertions.Assertion_Error =>
                     Raised := True;
               end;
               AUnit.Assertions.Assert (Raised, "zero modulus rejected");
            end;
         else
            declare
               Actual : constant String := Evaluate (C, Func);
            begin
               AUnit.Assertions.Assert
                 (Actual = To_String (C.Result), Func & " row" &
                  Positive'Image (C.Line_Number) & " expected " &
                  To_String (C.Result) & " got " & Actual);
            end;
         end if;
      end loop;
   end Replay;

   overriding function Name (T : Lucas_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Lucas");
   end Name;

   procedure Test_Lucasu (T : in out Test_Case'Class);
   procedure Test_Lucasu (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasu");
   end Test_Lucasu;

   procedure Test_Lucasv (T : in out Test_Case'Class);
   procedure Test_Lucasv (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasv");
   end Test_Lucasv;

   procedure Test_Lucasuv (T : in out Test_Case'Class);
   procedure Test_Lucasuv (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasuv");
   end Test_Lucasuv;

   procedure Test_Lucasumod (T : in out Test_Case'Class);
   procedure Test_Lucasumod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasumod");
   end Test_Lucasumod;

   procedure Test_Lucasvmod (T : in out Test_Case'Class);
   procedure Test_Lucasvmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasvmod");
   end Test_Lucasvmod;

   procedure Test_Lucasuvmod (T : in out Test_Case'Class);
   procedure Test_Lucasuvmod (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucasuvmod");
   end Test_Lucasuvmod;

   procedure Test_Lucas_Sequence (T : in out Test_Case'Class);
   procedure Test_Lucas_Sequence (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucas_sequence");
   end Test_Lucas_Sequence;

   procedure Test_Fibonacci (T : in out Test_Case'Class);
   procedure Test_Fibonacci (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("fibonacci");
   end Test_Fibonacci;

   procedure Test_Lucas_Number (T : in out Test_Case'Class);
   procedure Test_Lucas_Number (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucas_number");
   end Test_Lucas_Number;

   --  Independent exact term: the recurrence T (J) = P * T (J - 1) -
   --  Q * T (J - 2) in Big_Integer arithmetic, from U (0) = 0, U (1) = 1
   --  or V (0) = 2, V (1) = P.
   function Recurrence
     (P, Q : I64; K : U64; Want_U : Boolean) return BI.Big_Integer;
   function Recurrence
     (P, Q : I64; K : U64; Want_U : Boolean) return BI.Big_Integer
   is
      Pb : constant BI.Big_Integer := Big.To_Big (I128 (P));
      Qb : constant BI.Big_Integer := Big.To_Big (I128 (Q));
      A : BI.Big_Integer := (if Want_U then 0 else 2);
      B : BI.Big_Integer := (if Want_U then 1 else Pb);
      C : BI.Big_Integer;
   begin
      if K = 0 then
         return A;
      end if;
      for J in 2 .. K loop
         C := Pb * B - Qb * A;
         A := B;
         B := C;
      end loop;
      return B;
   end Recurrence;
   --  Assert that one term is defined exactly when the recurrence value is
   --  in the native range -(2**64 - 1) .. 2**64 - 1, and equal to it then.
   procedure Check_Term
     (Actual : Optional_Integer; Expected : BI.Big_Integer; Label : String);
   procedure Check_Term
     (Actual : Optional_Integer; Expected : BI.Big_Integer; Label : String)
   is
      In_Range : constant Boolean :=
        abs Expected <= Big.To_Big (U64'Last);
   begin
      AUnit.Assertions.Assert
        (Actual.Defined = In_Range,
         Label & " defined" & Boolean'Image (Actual.Defined) &
         " expected " & Big.Image (Expected));
      if Actual.Defined then
         AUnit.Assertions.Assert
           (Big.To_Big (Actual.Value) = Expected,
            Label & " got " & Image (Actual.Value) & " expected " &
            Big.Image (Expected));
      end if;
   end Check_Term;
   --  Check Lucasu, Lucasv and Lucasuv of P, Q and K against the recurrence.
   procedure Check_Exact (P, Q : I64; K : U64);
   procedure Check_Exact (P, Q : I64; K : U64) is
      Label : constant String :=
        " (" & I64'Image (P) & "," & I64'Image (Q) & "," & U64'Image (K) &
        " )";
      Eu : constant BI.Big_Integer := Recurrence (P, Q, K, True);
      Ev : constant BI.Big_Integer := Recurrence (P, Q, K, False);
      Pair : constant Integer_Pair := Lucasuv (P, Q, K);
   begin
      Check_Term (Lucasu (P, Q, K), Eu, "lucasu" & Label);
      Check_Term (Lucasv (P, Q, K), Ev, "lucasv" & Label);
      Check_Term (Pair.U, Eu, "lucasuv U" & Label);
      Check_Term (Pair.V, Ev, "lucasuv V" & Label);
   end Check_Exact;
   --  review-a.md finding A2: a native intermediate (Q ** k in the ladder)
   --  passed the 128-bit range and the exact native result was undefined.
   procedure Test_Exact_After_Wide_Overflow (T : in out Test_Case'Class);
   procedure Test_Exact_After_Wide_Overflow (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Q40 : constant I64 := 2 ** 40;
      type Parameter_Pair is record
         P, Q : I64;
      end record;
      type Pair_Array is array (Positive range <>) of Parameter_Pair;
      --  Periodic zeros (P = 0, P**2 = Q, 2 Q, 3 Q), a zero discriminant
      --  (P**2 = 4 Q), growing sequences with large Q, and sequences with
      --  negative P or Q.
      Pairs : constant Pair_Array :=
        [(2, 4), (0, Q40), (0, -Q40), (1, 2 ** 62), (2, 2), (3, 3),
         (-3, 3), (-2, 4), (6, 18), (-4, 8), (2 ** 20, 2 ** 40),
         (6, 9), (-(2 ** 20), 2 ** 38), (1, -(2 ** 62)), (5, -3),
         (2 ** 31, 2 ** 62), (-(2 ** 31), 2 ** 61), (0, 2 ** 62 + 1)];
      Big_K : constant U64 := 3 * 2 ** 40;
      Prime : constant U64 := 18_446_744_073_709_551_557;
   begin
      --  The rows of the finding.
      AUnit.Assertions.Assert (Lucasu (2, 4, 300).Defined,
                               "lucasu (2, 4, 300) undefined");
      AUnit.Assertions.Assert (not Lucasv (2, 4, 300).Defined,
                               "lucasv (2, 4, 300) defined");
      AUnit.Assertions.Assert (Lucasu (0, Q40, 8).Defined,
                               "lucasu (0, 2**40, 8) undefined");
      AUnit.Assertions.Assert (Lucasv (0, Q40, 9).Defined,
                               "lucasv (0, 2**40, 9) undefined");
      Check_Exact (2, 4, 300);
      Check_Exact (0, Q40, 8);
      Check_Exact (0, Q40, 9);
      for I in Pairs'Range loop
         for K in U64 range 0 .. 200 loop
            Check_Exact (Pairs (I).P, Pairs (I).Q, K);
         end loop;
      end loop;
      --  An index beyond the recurrence: the modular ladder is the
      --  independent check of the zero terms.
      AUnit.Assertions.Assert
        (Lucasu (2, 4, Big_K).Defined
         and then Lucasu (2, 4, Big_K).Value = 0
         and then Lucasumod (2, 4, Big_K, Prime) = 0
         and then Lucasumod (2, 4, Big_K, 1_000_003) = 0,
         "lucasu (2, 4, 3 * 2**40)");
      AUnit.Assertions.Assert
        (not Lucasv (2, 4, Big_K).Defined, "lucasv (2, 4, 3 * 2**40)");
      AUnit.Assertions.Assert
        (Lucasv (0, Q40, Big_K + 1).Defined
         and then Lucasv (0, Q40, Big_K + 1).Value = 0
         and then Lucasvmod (0, Q40, Big_K + 1, Prime) = 0,
         "lucasv (0, 2**40, 3 * 2**40 + 1)");
      AUnit.Assertions.Assert
        (not Lucasu (0, Q40, Big_K + 1).Defined,
         "lucasu (0, 2**40, 3 * 2**40 + 1)");
   end Test_Exact_After_Wide_Overflow;
   overriding procedure Register_Tests (T : in out Lucas_Case) is
   begin
      Registration.Register_Routine
        (T, Test_Exact_After_Wide_Overflow'Access,
         "exact after wide overflow");
      Registration.Register_Routine
        (T, Test_Lucasu'Access, "lucasu");
      Registration.Register_Routine
        (T, Test_Lucasv'Access, "lucasv");
      Registration.Register_Routine
        (T, Test_Lucasuv'Access, "lucasuv");
      Registration.Register_Routine
        (T, Test_Lucasumod'Access, "lucasumod");
      Registration.Register_Routine
        (T, Test_Lucasvmod'Access, "lucasvmod");
      Registration.Register_Routine
        (T, Test_Lucasuvmod'Access, "lucasuvmod");
      Registration.Register_Routine
        (T, Test_Lucas_Sequence'Access, "lucas_sequence");
      Registration.Register_Routine
        (T, Test_Fibonacci'Access, "fibonacci");
      Registration.Register_Routine
        (T, Test_Lucas_Number'Access, "lucas_number");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Lucas_Case_Access'(new Lucas_Case));
      return Result;
   end Suite;
end Compat_Lucas;
