with Ada.Assertions;
with Ada.Calendar;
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
with Math_Prime_Util.Big.Modular;
with Math_Prime_Util.Big.Primality;
package body Compat_Big_Modular is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Mo renames Math_Prime_Util.Big.Modular;
   package Pr renames Math_Prime_Util.Big.Primality;
   use type Pr.Prime_Result;
   --  Selected data rows: the eleven foundational functions of
   --  bigint_modular.tsv and bigint_modhelpers.tsv, and the seven wide
   --  functions of modular.tsv. Counts are asserted against the files.
   Expected_Modular_Rows : constant := 623;
   Expected_Helper_Rows : constant := 18;
   Expected_Arith_Rows : constant := 3_568;
   Expected_Owner_Rows : constant := 2_667;
   Expected_Excluded_Rows : constant := 371;
   --  Root, residue and Cornacchia rows: sqrtmod, allsqrtmod, rootmod,
   --  allrootmod, is_qr, qnr and cornacchia of the two bigint fixtures,
   --  and the wide sqrtmod, allsqrtmod, rootmod and allrootmod rows of
   --  modular.tsv (a row is wide when an argument does not fit U64).
   Expected_Root_Modular_Rows : constant := 560;
   Expected_Root_Helper_Rows : constant := 30;
   Expected_Root_Wide_Rows : constant := 22;
   Expected_Root_Excluded_Rows : constant := 1_100;
   --  Rows whose oracle value is wrong (docs/upstream-findings.md finding
   --  19, PP.pm floating point overflow in _allsqrtmodpk). The lines are
   --  rootmod and allsqrtmod of a modulus with the factor 2**65 in
   --  bigint_modular.tsv; the unit asserts the correct roots instead.
   Expected_Root_Skips : constant := 4;
   --  Composite moduli of 40 digits or more with a sqrtmod or rootmod row.
   Expected_Composite_Sqrt_Rows : constant := 36;
   Expected_Composite_Root_Rows : constant := 46;
   Expected_Rows : constant :=
     Expected_Modular_Rows + Expected_Helper_Rows
     + Expected_Arith_Rows + Expected_Owner_Rows
     + Expected_Root_Modular_Rows + Expected_Root_Helper_Rows
     + Expected_Root_Wide_Rows;
   --  Measured on trillian the replay takes seconds; the bound only guards
   --  against a hang and is no performance claim.
   Time_Limit : constant := 60.0;
   type Modular_Case is new Test_Case with null record;
   overriding function Name (T : Modular_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Modular_Case);
   function Nat_Image (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function Optional_Image (V : Optional_Big) return String is
     (if V.Defined then Image (V.Value) else "undef");
   function Chinese_Image (R : Mo.Chinese_Result) return String is
     (if R.Defined then Image (R.Remainder) & " " & Image (R.Modulus)
      else "undef");
   function Pair_Image (R : Mo.Lucas_Pair) return String is
     (if R.Defined then Image (R.U) & " " & Image (R.V) else "undef");
   --  The arguments of a chinese row are residue and modulus in turn.
   function Chinese_List (C : Fixture_Support.Case_Record)
      return Mo.Congruence_List
   is
      Count : constant Natural := Natural (C.Args.Length);
   begin
      if Count mod 2 = 1 then
         raise Constraint_Error with "odd congruence list";
      end if;
      declare
         Result : Mo.Congruence_List (1 .. Count / 2);
      begin
         for I in Result'Range loop
            Result (I) := (Big_Arg (C, 2 * I - 1), Big_Arg (C, 2 * I));
         end loop;
         return Result;
      end;
   end Chinese_List;
   function Is_Foundation (F : String) return Boolean is
     (F in "binomialmod" | "chinese" | "chinese2" | "factorialmod"
        | "lucasumod" | "lucasvmod" | "lucasuvmod" | "muladdmod"
        | "mulsubmod" | "negmod" | "submod");
   function Is_Root_Function (F : String) return Boolean is
     (F in "sqrtmod" | "allsqrtmod" | "rootmod" | "allrootmod" | "is_qr"
        | "qnr" | "cornacchia");
   function Is_Wide_Root (F : String) return Boolean is
     (F in "sqrtmod" | "allsqrtmod" | "rootmod" | "allrootmod");
   --  Named skips: bigint_modular.tsv lines 294 and 438 (rootmod) and 295
   --  and 439 (allsqrtmod), finding 19 of docs/upstream-findings.md.
   function Is_Named_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (C.Line_Number in 294 | 295 | 438 | 439
      and then To_String (C.Func) in "rootmod" | "allsqrtmod");
   function List_Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in 1 .. Natural (V.Length) loop
         if I > 1 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end List_Image;
   function Is_Wide_Function (F : String) return Boolean is
     (F in "addmod" | "mulmod" | "powmod" | "divmod" | "submod"
        | "muladdmod" | "mulsubmod");
   --  Compute one foundational row; contract and parse errors map to ERROR.
   function Foundation_Compute (C : Fixture_Support.Case_Record)
      return String
   is
      F : constant String := To_String (C.Func);
      function A (I : Positive) return BI.Big_Integer is (Big_Arg (C, I));
   begin
      if F = "binomialmod" then
         return Optional_Image (Mo.Binomialmod (A (1), A (2), A (3)));
      elsif F = "chinese" then
         return Optional_Image (Mo.Chinese (Chinese_List (C)));
      elsif F = "chinese2" then
         return Chinese_Image (Mo.Chinese2 (Chinese_List (C)));
      elsif F = "factorialmod" then
         return Optional_Image (Mo.Factorialmod (A (1), A (2)));
      elsif F = "lucasumod" then
         return Optional_Image (Mo.Lucasumod (A (1), A (2), A (3), A (4)));
      elsif F = "lucasvmod" then
         return Optional_Image (Mo.Lucasvmod (A (1), A (2), A (3), A (4)));
      elsif F = "lucasuvmod" then
         return Pair_Image (Mo.Lucasuvmod (A (1), A (2), A (3), A (4)));
      elsif F = "muladdmod" then
         return Optional_Image (Mo.Muladdmod (A (1), A (2), A (3), A (4)));
      elsif F = "mulsubmod" then
         return Optional_Image (Mo.Mulsubmod (A (1), A (2), A (3), A (4)));
      elsif F = "negmod" then
         return Optional_Image (Mo.Negmod (A (1), A (2)));
      elsif F = "submod" then
         return Optional_Image (Mo.Submod (A (1), A (2), A (3)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Foundation_Compute;
   --  Compute one root, residue or Cornacchia row; contract errors map to
   --  ERROR.
   function Root_Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function A (I : Positive) return BI.Big_Integer is (Big_Arg (C, I));
   begin
      if F = "sqrtmod" then
         return Optional_Image (Mo.Sqrtmod (A (1), A (2)));
      elsif F = "allsqrtmod" then
         return List_Image (Mo.Allsqrtmod (A (1), A (2)));
      elsif F = "rootmod" then
         return Optional_Image (Mo.Rootmod (A (1), A (2), A (3)));
      elsif F = "allrootmod" then
         return List_Image (Mo.Allrootmod (A (1), A (2), A (3)));
      elsif F = "is_qr" then
         return (if Mo.Is_Qr (A (1), A (2)) then "1" else "0");
      elsif F = "qnr" then
         return Optional_Image (Mo.Qnr (A (1)));
      elsif F = "cornacchia" then
         declare
            R : constant Mo.Cornacchia_Result :=
              Mo.Cornacchia (A (1), A (2));
         begin
            return (if R.Defined then Image (R.X) & " " & Image (R.Y)
                    else "undef");
         end;
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Root_Compute;
   --  A named skip asserts the correct value instead of the oracle value:
   --  rootmod has a root that squares back, and allsqrtmod lists distinct
   --  ascending roots that square back, as many as the oracle lists, and
   --  every valid root of the oracle list.
   procedure Check_Skipped_Root (C : Fixture_Support.Case_Record) is
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      N : constant BI.Big_Integer := Big_Arg (C, Natural (C.Args.Length));
   begin
      if To_String (C.Func) = "rootmod" then
         declare
            R : constant Optional_Big := Mo.Rootmod (A, 2, N);
         begin
            Assert (R.Defined and then (R.Value * R.Value - A) mod N = 0,
                    "skipped rootmod row has a root");
         end;
         return;
      end if;
      declare
         V : constant Int_Vector := Mo.Allsqrtmod (A, N);
         W : constant Fixture_Support.String_Vectors.Vector :=
           Result_Words (C);
         Found : Boolean;
      begin
         Assert (Natural (V.Length) = Natural (W.Length),
                 "skipped allsqrtmod row has as many roots as listed");
         for I in 1 .. Natural (V.Length) loop
            Assert (V.Element (I) < N
                    and then (V.Element (I) * V.Element (I) - A) mod N = 0,
                    "each root squares back below the modulus");
            Assert (I = 1 or else V.Element (I - 1) < V.Element (I),
                    "roots are distinct and ascending");
         end loop;
         for I in 1 .. Natural (W.Length) loop
            declare
               X : constant BI.Big_Integer :=
                 Value (To_String (W.Element (I)));
            begin
               if X < N and then (X * X - A) mod N = 0 then
                  Found := False;
                  for J in 1 .. Natural (V.Length) loop
                     Found := Found or else V.Element (J) = X;
                  end loop;
                  Assert (Found, "each valid oracle root is listed");
               end if;
            end;
         end loop;
      end;
   end Check_Skipped_Root;
   --  True when the row goes to Big.Arith (addmod, mulmod, powmod, divmod);
   --  the other wide functions belong to Big.Modular.
   function Owned_By_Arith (F : String) return Boolean is
     (F in "addmod" | "mulmod" | "powmod" | "divmod");
   --  Compute one wide row through the package that owns the function.
   function Wide_Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function A (I : Positive) return BI.Big_Integer is (Big_Arg (C, I));
   begin
      if F = "addmod" then
         return Optional_Image (Ar.Addmod (A (1), A (2), A (3)));
      elsif F = "mulmod" then
         return Optional_Image (Ar.Mulmod (A (1), A (2), A (3)));
      elsif F = "powmod" then
         return Optional_Image (Ar.Powmod (A (1), A (2), A (3)));
      elsif F = "divmod" then
         return Optional_Image (Ar.Divmod (A (1), A (2), A (3)));
      elsif F = "submod" then
         return Optional_Image (Mo.Submod (A (1), A (2), A (3)));
      elsif F = "muladdmod" then
         return Optional_Image (Mo.Muladdmod (A (1), A (2), A (3), A (4)));
      elsif F = "mulsubmod" then
         return Optional_Image (Mo.Mulsubmod (A (1), A (2), A (3), A (4)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Wide_Compute;
   --  True when every argument of the row fits the native U64 range.
   function All_Fit_U64 (C : Fixture_Support.Case_Record) return Boolean is
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         if not Fits_U64 (Big_Arg (C, I)) then
            return False;
         end if;
      end loop;
      return True;
   end All_Fit_U64;
   --  No selected row is skipped: each one is replayed and compared with
   --  its oracle, and the whole replay is timed. The three groups are the
   --  foundational rows, the wide rows of Big.Arith and the wide rows of
   --  Big.Modular; one summary line carries the total accounting.
   procedure Replay (T : in out Test_Case'Class) is
      Modular_Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_modular");
      Helper_Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_modhelpers");
      Wide_Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("modular");
      Skipped : Natural := 0;
      Modular, Helpers, Arith_Wide, Owner_Wide, Excluded : Natural := 0;
      Root_Modular, Root_Helpers, Root_Wide, Root_Excluded : Natural := 0;
      Composite_Sqrt, Composite_Root : Natural := 0;
      --  Replay one root row, or check the correct value of a named skip.
      procedure Replay_Root
        (File : String; C : Fixture_Support.Case_Record;
         Counter : in out Natural) is
      begin
         if File = "bigint_modular.tsv" and then Is_Named_Skip (C) then
            Check_Skipped_Root (C);
            Skipped := Skipped + 1;
         else
            Check_Row (File, C, Root_Compute (C));
            Counter := Counter + 1;
         end if;
      end Replay_Root;
      --  Count the sqrtmod and rootmod rows of composite moduli with 40
      --  digits or more (none of them is a named skip).
      procedure Count_Composite (C : Fixture_Support.Case_Record) is
         F : constant String := To_String (C.Func);
         N : constant BI.Big_Integer := Big_Arg (C, Natural (C.Args.Length));
      begin
         if F in "sqrtmod" | "rootmod" and then Image (N)'Length >= 40
           and then Pr.Is_Prime (N) = 0
         then
            Assert (not Is_Named_Skip (C), "composite rows are not skipped");
            if F = "sqrtmod" then
               Composite_Sqrt := Composite_Sqrt + 1;
            else
               Composite_Root := Composite_Root + 1;
            end if;
         end if;
      end Count_Composite;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named modular replay");
      for C of Modular_Rows loop
         if Is_Foundation (To_String (C.Func)) then
            Check_Row ("bigint_modular.tsv", C, Foundation_Compute (C));
            Modular := Modular + 1;
         elsif Is_Root_Function (To_String (C.Func)) then
            Count_Composite (C);
            Replay_Root ("bigint_modular.tsv", C, Root_Modular);
         end if;
      end loop;
      for C of Helper_Rows loop
         if Is_Foundation (To_String (C.Func)) then
            Check_Row ("bigint_modhelpers.tsv", C, Foundation_Compute (C));
            Helpers := Helpers + 1;
         elsif Is_Root_Function (To_String (C.Func)) then
            Replay_Root ("bigint_modhelpers.tsv", C, Root_Helpers);
         end if;
      end loop;
      for C of Wide_Rows loop
         declare
            F : constant String := To_String (C.Func);
         begin
            if Is_Wide_Root (F) then
               if All_Fit_U64 (C) then
                  Root_Excluded := Root_Excluded + 1;
               else
                  Replay_Root ("modular.tsv", C, Root_Wide);
               end if;
            elsif not Is_Wide_Function (F) then
               null;
            elsif All_Fit_U64 (C) then
               Excluded := Excluded + 1;
            else
               Check_Row ("modular.tsv", C, Wide_Compute (C));
               if Owned_By_Arith (F) then
                  Arith_Wide := Arith_Wide + 1;
               else
                  Owner_Wide := Owner_Wide + 1;
               end if;
            end if;
         end;
      end loop;
      Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Nat_Image (Natural (Seconds)));
      Ada.Text_IO.Put_Line
        ("rows foundation bigint_modular=" & Nat_Image (Modular)
         & " bigint_modhelpers=" & Nat_Image (Helpers));
      Ada.Text_IO.Put_Line
        ("rows wide Big.Arith=" & Nat_Image (Arith_Wide)
         & " Big.Modular=" & Nat_Image (Owner_Wide)
         & " excluded_u64=" & Nat_Image (Excluded));
      Ada.Text_IO.Put_Line
        ("rows roots bigint_modular=" & Nat_Image (Root_Modular)
         & " bigint_modhelpers=" & Nat_Image (Root_Helpers)
         & " wide_modular=" & Nat_Image (Root_Wide)
         & " excluded_u64=" & Nat_Image (Root_Excluded));
      Ada.Text_IO.Put_Line
        ("rows composite40 sqrtmod=" & Nat_Image (Composite_Sqrt)
         & " rootmod=" & Nat_Image (Composite_Root) & " skipped=0");
      Ada.Text_IO.Put_Line
        ("skips foundation none; roots named " & Nat_Image (Skipped)
         & " (finding 19: bigint_modular.tsv lines 294 295 438 439)");
      Assert (Modular = Expected_Modular_Rows,
              "all assigned rows of bigint_modular.tsv are selected");
      Assert (Helpers = Expected_Helper_Rows,
              "all assigned rows of bigint_modhelpers.tsv are selected");
      Assert (Arith_Wide = Expected_Arith_Rows,
              "all wide Big.Arith rows of modular.tsv are selected");
      Assert (Owner_Wide = Expected_Owner_Rows,
              "all wide Big.Modular rows of modular.tsv are selected");
      Assert (Excluded = Expected_Excluded_Rows,
              "the rows that fit U64 are the excluded ones");
      Assert (Root_Modular + Skipped = Expected_Root_Modular_Rows,
              "all root rows of bigint_modular.tsv are selected");
      Assert (Root_Helpers = Expected_Root_Helper_Rows,
              "all root rows of bigint_modhelpers.tsv are selected");
      Assert (Root_Wide = Expected_Root_Wide_Rows,
              "all wide root rows of modular.tsv are selected");
      Assert (Root_Excluded = Expected_Root_Excluded_Rows,
              "the native root rows are the excluded ones");
      Assert (Skipped = Expected_Root_Skips, "the named skips are counted");
      Assert (Composite_Sqrt = Expected_Composite_Sqrt_Rows
              and then Composite_Root = Expected_Composite_Root_Rows,
              "the composite 40 digit rows are all replayed");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
      Report ("compat_big_modular", Modular + Helpers + Arith_Wide
              + Owner_Wide + Root_Modular + Root_Helpers + Root_Wide,
              Skipped, Expected_Rows);
   end Replay;
   --  Values outside the fixtures: signed and zero moduli, ranges, errors.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      function Is_Val (R : Optional_Big; Expected : Integer) return Boolean is
        (R.Defined and then R.Value = BI.To_Big_Integer (Expected));
      function Outcome
        (Compute : not null access function return Optional_Big)
         return String
      is
      begin
         return Optional_Image (Compute.all);
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            return "ERROR";
      end Outcome;
      function Negative_K return Optional_Big is
        (Mo.Lucasumod (1, -1, -1, 7));
      function Negative_N return Optional_Big is
        (Mo.Factorialmod (-1, 7));
      function Unreachable return Optional_Big is
        (Mo.Factorialmod (2_000_000, 10_000_019));
      function Big_Binomial return Optional_Big is
        (Mo.Binomialmod (V ("100000000000000000000"), 200, 7));
      function Big_Binomial_Index return Optional_Big is
        (Mo.Binomialmod (-5, V ("100000000000000000000"), 7));
      Pairs_2 : constant Mo.Congruence_List := [(2, 3), (3, 5)];
      Pairs_Neg : constant Mo.Congruence_List := [(2, -3), (3, -5)];
      Pairs_Zero : constant Mo.Congruence_List := [(2, 3), (3, 0)];
      Pairs_Bad : constant Mo.Congruence_List := [(1, 2), (2, 4)];
      Pairs_Share : constant Mo.Congruence_List := [(1, 2), (3, 4)];
      Pairs_One : constant Mo.Congruence_List := [(-1, 5)];
      No_Pairs : constant Mo.Congruence_List (1 .. 0) := [];
   begin
      Assert (T.Name /= null, "named modular edges");
      --  Negmod, Submod, Muladdmod, Mulsubmod: signed and zero moduli.
      Assert (Is_Val (Mo.Negmod (5, -7), 2), "negmod of a negative modulus");
      Assert (Is_Val (Mo.Negmod (-5, 7), 5), "negmod of a negative value");
      Assert (Is_Val (Mo.Negmod (0, 7), 0), "negmod of zero");
      Assert (Is_Val (Mo.Negmod (5, 1), 0), "negmod modulo one");
      Assert (not Mo.Negmod (5, 0).Defined, "negmod modulo zero is undef");
      Assert (Is_Val (Mo.Submod (3, 5, -7), 5), "submod, negative modulus");
      Assert (Is_Val (Mo.Submod (-3, -5, 7), 2), "submod of negative values");
      Assert (Is_Val (Mo.Submod (3, 5, -1), 0), "submod modulo minus one");
      Assert (not Mo.Submod (3, 5, 0).Defined, "submod modulo zero is undef");
      Assert (Is_Val (Mo.Muladdmod (3, 4, 5, -7), 3), "muladdmod, modulus -7");
      Assert (Is_Val (Mo.Muladdmod (-3, 4, 5, 7), 0), "muladdmod negative A");
      Assert (not Mo.Muladdmod (3, 4, 5, 0).Defined, "muladdmod modulo zero");
      Assert (Is_Val (Mo.Mulsubmod (3, 4, 5, -7), 0), "mulsubmod, modulus -7");
      Assert (Is_Val (Mo.Mulsubmod (-3, 4, 5, 7), 4), "mulsubmod negative A");
      Assert (Is_Val (Mo.Mulsubmod (3, 4, 5, 1), 0), "mulsubmod modulo one");
      Assert (not Mo.Mulsubmod (3, 4, 5, 0).Defined, "mulsubmod modulo zero");
      --  Chinese and Chinese2.
      Assert (Mo.Chinese2 (Pairs_2).Remainder = 8
              and then Mo.Chinese2 (Pairs_2).Modulus = 15, "chinese2 coprime");
      Assert (Is_Val (Mo.Chinese (Pairs_Neg), 8), "negative moduli");
      Assert (not Mo.Chinese2 (Pairs_Zero).Defined, "zero modulus is undef");
      Assert (not Mo.Chinese (Pairs_Zero).Defined, "chinese zero modulus");
      Assert (not Mo.Chinese2 (Pairs_Bad).Defined, "inconsistent system");
      Assert (Mo.Chinese2 (Pairs_Share).Remainder = 3
              and then Mo.Chinese2 (Pairs_Share).Modulus = 4,
              "shared factor, consistent system");
      Assert (Is_Val (Mo.Chinese (Pairs_One), 4), "one negative residue");
      Assert (Mo.Chinese2 (No_Pairs).Defined
              and then Mo.Chinese2 (No_Pairs).Remainder = 0
              and then Mo.Chinese2 (No_Pairs).Modulus = 0,
              "empty list gives zero and zero");
      Assert (Is_Val (Mo.Chinese (No_Pairs), 0), "empty chinese is zero");
      --  Factorialmod.
      Assert (Is_Val (Mo.Factorialmod (5, 7), 1), "5! modulo 7");
      Assert (Is_Val (Mo.Factorialmod (5, -7), 1), "negative modulus");
      Assert (Is_Val (Mo.Factorialmod (7, 7), 0), "N at the modulus");
      Assert (Is_Val (Mo.Factorialmod (5, 1), 0), "modulo one");
      Assert (not Mo.Factorialmod (5, 0).Defined, "modulo zero is undef");
      Assert (Is_Val (Mo.Factorialmod (0, 2), 1), "0! modulo two");
      Assert (Is_Val (Mo.Factorialmod (20_007, 20_011), 16_676),
              "Wilson reflection of a prime modulus");
      Assert (Is_Val (Mo.Factorialmod (15_000, 1_048_576), 0),
              "a power of two divides a large factorial");
      Assert (Is_Val (Mo.Factorialmod (15_000, 400_640_231), 197_069_294),
              "a composite modulus without a zero bound");
      Assert (Outcome (Negative_N'Access) = "ERROR", "negative N is refused");
      Assert (Outcome (Unreachable'Access) = "ERROR",
              "N beyond the direct product is refused");
      --  Binomialmod.
      Assert (Is_Val (Mo.Binomialmod (10, 3, 7), 1), "C(10,3) modulo 7");
      Assert (Is_Val (Mo.Binomialmod (10, 3, -7), 1), "negative modulus");
      Assert (Is_Val (Mo.Binomialmod (10, 3, 1), 0), "modulo one");
      Assert (not Mo.Binomialmod (10, 3, 0).Defined, "modulo zero is undef");
      Assert (Is_Val (Mo.Binomialmod (10, 3, 2), 0), "C(10,3) is even");
      Assert (Is_Val (Mo.Binomialmod (7, 3, 2), 1), "C(7,3) is odd");
      Assert (Is_Val (Mo.Binomialmod (7, 3, -2), 1), "odd, modulus -2");
      Assert (Is_Val (Mo.Binomialmod (-5, 2, 7), 1), "negative N");
      Assert (Is_Val (Mo.Binomialmod (-5, 3, 7), 0), "negative N, odd K");
      Assert (Is_Val (Mo.Binomialmod (10, -1, 7), 0), "negative K");
      Assert (Is_Val (Mo.Binomialmod (10, 11, 7), 0), "K above N");
      Assert (Is_Val (Mo.Binomialmod (-5, -3, 7), 0), "K between N and zero");
      Assert (Is_Val (Mo.Binomialmod (-5, -7, 7), 1), "K below negative N");
      Assert (Is_Val (Mo.Binomialmod (10, 10, 7), 1), "K equal to N");
      Assert (Is_Val (Mo.Binomialmod (10, 0, 7), 1), "K of zero");
      Assert (Outcome (Big_Binomial'Access) = "ERROR",
              "a bigint binomial with large K is refused");
      Assert (Outcome (Big_Binomial_Index'Access) = "ERROR",
              "a negative N with an index beyond U64 is refused");
      --  Lucas residues.
      Assert (Is_Val (Mo.Lucasumod (1, -1, 10, 1_000), 55), "F10");
      Assert (Is_Val (Mo.Lucasvmod (1, -1, 10, 1_000), 123), "L10");
      Assert (Is_Val (Mo.Lucasumod (1, -1, 10, -1_000), 55), "modulus -1000");
      Assert (Is_Val (Mo.Lucasvmod (1, -1, 10, -1_000), 123), "V, mod -1000");
      Assert (not Mo.Lucasumod (1, -1, 10, 0).Defined, "U modulo zero");
      Assert (not Mo.Lucasvmod (1, -1, 10, 0).Defined, "V modulo zero");
      Assert (not Mo.Lucasuvmod (1, -1, 10, 0).Defined, "pair modulo zero");
      Assert (Is_Val (Mo.Lucasumod (1, -1, 10, 1), 0), "U modulo one");
      Assert (Is_Val (Mo.Lucasvmod (1, -1, 10, -1), 0), "V modulo minus one");
      Assert (Is_Val (Mo.Lucasvmod (1, -1, 0, 7), 2), "V0 is two");
      Assert (Is_Val (Mo.Lucasvmod (1, -1, 0, 2), 0), "V0 modulo two");
      Assert (Is_Val (Mo.Lucasumod (1, -1, 0, 7), 0), "U0 is zero");
      Assert (Mo.Lucasuvmod (-3, 5, 4, 100).U = 3
              and then Mo.Lucasuvmod (-3, 5, 4, 100).V = 51,
              "negative P modulo 100");
      Assert (Outcome (Negative_K'Access) = "ERROR", "negative K is refused");
   end Edges;
   overriding function Name (T : Modular_Case) return AUnit.Message_String
   is (AUnit.Format ("Big mod helpers"));
   overriding procedure Register_Tests (T : in out Modular_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Modular_Case));
      return Result;
   end Suite;
end Compat_Big_Modular;
