with Ada.Assertions;
with Ada.Exceptions;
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
with Math_Prime_Util.Factor.Classes;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;
with Test_Timing;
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
   package Nm renames Math_Prime_Util.Modular;
   package Cl renames Math_Prime_Util.Factor.Classes;
   subtype U64 is Math_Prime_Util.U64;
   use type Pr.Prime_Result;
   --  Selected data rows: the eleven foundational functions of
   --  bigint_modular.tsv and bigint_modhelpers.tsv, and the seven wide
   --  functions of modular.tsv. Counts are asserted against the files.
   --  bigint_modular.tsv holds 623 such rows; 34 of them are the named
   --  binomialmod skips below and the other 589 are replayed.
   Expected_Modular_Rows : constant := 589;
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
   --  The binomialmod rows of bigint_modular.tsv that PP.pm cannot compute
   --  (entry 8 of docs/upstream-findings.md: Math::BigInt bnok fails for a
   --  bigint N with K of 100 or more, so the oracle is ERROR). The unit
   --  asserts the exact binomial reduced modulo m instead.
   Expected_Binomial_Skips : constant := 34;
   --  Composite moduli of 40 digits or more with a sqrtmod or rootmod row.
   Expected_Composite_Sqrt_Rows : constant := 36;
   Expected_Composite_Root_Rows : constant := 46;
   --  Unit-group rows: is_carmichael, is_primitive_root,
   --  is_quasi_carmichael, znlog, znorder and znprimroot of
   --  bigint_modular.tsv, pisano_period of bigint_modhelpers.tsv, and the
   --  wide rows of modular.tsv that the native unit skips by name or does
   --  not hold (znlog modulus 1000000000000000000117, the znorder row of
   --  that modulus, the two pisano_period rows above U64'Last, factorialmod
   --  modulus 18446744082299486209, binomialmod N 36893488147419103231 and
   --  the invmod row of modulus -19446744073709551616). A row is wide when
   --  an argument has 2**64 or more as its absolute value.
   Expected_Group_Modular_Rows : constant := 422;
   Expected_Group_Helper_Rows : constant := 3;
   Expected_Group_Wide_Rows : constant := 7;
   Expected_Wide_Rows : constant := 1_290;
   --  Znlog and znorder rows of composite moduli. No znlog row has a
   --  composite modulus of 40 digits; its largest have 26 digits.
   Expected_Composite_Znlog_40 : constant := 0;
   Expected_Composite_Znorder_40 : constant := 16;
   Expected_Composite_Znlog_20 : constant := 9;
   Expected_Composite_Znorder_20 : constant := 64;
   Expected_Rows : constant :=
     Expected_Modular_Rows + Expected_Helper_Rows
     + Expected_Arith_Rows + Expected_Owner_Rows
     + Expected_Root_Modular_Rows + Expected_Root_Helper_Rows
     + Expected_Root_Wide_Rows + Expected_Group_Modular_Rows
     + Expected_Group_Helper_Rows + Expected_Group_Wide_Rows
     + Expected_Binomial_Skips;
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
   function Is_Group_Function (F : String) return Boolean is
     (F in "is_carmichael" | "is_primitive_root" | "is_quasi_carmichael"
        | "pisano_period" | "znlog" | "znorder" | "znprimroot");
   --  Wide functions of modular.tsv that no earlier group replays.
   function Is_Extra_Wide (F : String) return Boolean is
     (F in "binomialmod" | "factorialmod" | "invmod" | "pisano_period"
        | "znlog" | "znorder");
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
   function Bool_Image (B : Boolean) return String is
     (if B then "1" else "0");
   --  Compute one unit-group row, or one of the other wide rows that the
   --  native unit does not hold; contract errors map to ERROR. MPU gives
   --  undef for is_primitive_root with a zero modulus, where the native
   --  function and Big.Modular give False.
   function Group_Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      function A (I : Positive) return BI.Big_Integer is (Big_Arg (C, I));
   begin
      if F = "znlog" then
         return Optional_Image (Mo.Znlog (A (1), A (2), A (3)));
      elsif F = "znorder" then
         return Optional_Image (Mo.Znorder (A (1), A (2)));
      elsif F = "znprimroot" then
         return Optional_Image (Mo.Znprimroot (A (1)));
      elsif F = "is_primitive_root" then
         return (if A (2) = 0 then "undef"
                 else Bool_Image (Mo.Is_Primitive_Root (A (1), A (2))));
      elsif F = "is_carmichael" then
         return Bool_Image (Mo.Is_Carmichael (A (1)));
      elsif F = "is_quasi_carmichael" then
         return Nat_Image (Mo.Is_Quasi_Carmichael (A (1)));
      elsif F = "pisano_period" then
         return Optional_Image (Mo.Pisano_Period (A (1)));
      elsif F in "factorialmod" | "binomialmod" then
         return Foundation_Compute (C);
      elsif F = "invmod" then
         return Optional_Image (Ar.Invmod (A (1), A (2)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Group_Compute;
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
   --  Named skips: the binomialmod rows of bigint_modular.tsv whose oracle
   --  value is ERROR, entry 8 of docs/upstream-findings.md.
   function Is_Binomial_Skip (C : Fixture_Support.Case_Record) return Boolean
   is (To_String (C.Func) = "binomialmod" and then C.Error);
   --  C (N, K) modulo |M| for 0 < K < N by a route that differs from the
   --  package: the factors of the numerator are multiplied modulo |M| * L,
   --  where L is the part of the index factorial that is made of primes of
   --  |M|; that product is divided exactly by L, and the rest of the
   --  factorial is inverted modulo |M|. No number grows beyond |M| * L.
   function Reference_Binomial (N, K, M : BI.Big_Integer)
      return BI.Big_Integer
   is
      Md : constant BI.Big_Integer := abs M;
      Index : constant BI.Big_Integer := BI.Min (K, N - K);
      Count : constant Natural := Natural (BI.To_Integer (Index));
      Top : constant BI.Big_Integer := N - Index;
      Primes : Int_Vector;
      Rest : BI.Big_Integer := Md;
      L : BI.Big_Integer := 1;
      U : BI.Big_Integer := 1;
      Prod : BI.Big_Integer := 1;
   begin
      for P in 2 .. Count loop
         if Rest mod BI.To_Big_Integer (P) = 0 then
            Primes.Append (BI.To_Big_Integer (P));
            while Rest mod BI.To_Big_Integer (P) = 0 loop
               Rest := Rest / BI.To_Big_Integer (P);
            end loop;
         end if;
      end loop;
      for I in 1 .. Natural (Primes.Length) loop
         declare
            P : constant Natural :=
              Natural (BI.To_Integer (Primes.Element (I)));
            Q : Natural := Count;
            V : Natural := 0;
         begin
            while Q > 0 loop
               Q := Q / P;
               V := V + Q;
            end loop;
            L := L * Primes.Element (I) ** V;
         end;
      end loop;
      for I in 1 .. Count loop
         Prod := Prod * (Top + BI.To_Big_Integer (I)) mod (Md * L);
         declare
            X : BI.Big_Integer := BI.To_Big_Integer (I);
         begin
            for J in 1 .. Natural (Primes.Length) loop
               while X mod Primes.Element (J) = 0 loop
                  X := X / Primes.Element (J);
               end loop;
            end loop;
            U := U * X mod Md;
         end;
      end loop;
      Assert (Prod mod L = 0, "the reference product is divisible by L");
      return (Prod / L) * Ar.Invmod (U mod Md, Md).Value mod Md;
   end Reference_Binomial;
   --  Lucas theorem: C (N, K) modulo the prime P, from the base P digits.
   function Lucas_Binomial (N, K : BI.Big_Integer; P : Natural)
      return BI.Big_Integer
   is
      PB : constant BI.Big_Integer := BI.To_Big_Integer (P);
      A : BI.Big_Integer := N;
      B : BI.Big_Integer := K;
      R : BI.Big_Integer := 1;
   begin
      while B > 0 loop
         R := R * Ar.Binomial (A mod PB, B mod PB) mod PB;
         A := A / PB;
         B := B / PB;
      end loop;
      return R;
   end Lucas_Binomial;
   --  Assert the value of a binomialmod row that PP.pm cannot compute: the
   --  exact binomial reduced modulo m (the reference above), and the
   --  residue modulo each prime below 100 that divides m (Lucas theorem).
   procedure Check_Skipped_Binomial (C : Fixture_Support.Case_Record) is
      N : constant BI.Big_Integer := Big_Arg (C, 1);
      K : constant BI.Big_Integer := Big_Arg (C, 2);
      M : constant BI.Big_Integer := Big_Arg (C, 3);
      R : constant Optional_Big := Mo.Binomialmod (N, K, M);
   begin
      Assert (N > To_Big (U64'Last) and then K >= 100 and then K < N - 1,
              "a skipped binomialmod row has N above U64 and K from 100");
      Assert (R.Defined and then R.Value = Reference_Binomial (N, K, M),
              "skipped binomialmod row has the exact binomial modulo m");
      for P in 2 .. 97 loop
         if M mod BI.To_Big_Integer (P) = 0
           and then Pr.Is_Prime (BI.To_Big_Integer (P)) /= 0
         then
            Assert (R.Value mod BI.To_Big_Integer (P)
                    = Lucas_Binomial (N, K, P),
                    "skipped binomialmod row agrees with Lucas theorem");
         end if;
      end loop;
   end Check_Skipped_Binomial;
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
   --  True when an argument of the row has 2**64 or more as its absolute
   --  value.
   function Any_Wide (C : Fixture_Support.Case_Record) return Boolean is
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         if not Fits_U64 (abs Big_Arg (C, I)) then
            return True;
         end if;
      end loop;
      return False;
   end Any_Wide;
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
      Skipped, Binomial_Skipped : Natural := 0;
      Modular, Helpers, Arith_Wide, Owner_Wide, Excluded : Natural := 0;
      Root_Modular, Root_Helpers, Root_Wide, Root_Excluded : Natural := 0;
      Composite_Sqrt, Composite_Root : Natural := 0;
      Group_Modular, Group_Helpers, Group_Wide : Natural := 0;
      Wide_Total, Wide_Replayed : Natural := 0;
      Znlog_40, Znorder_40, Znlog_20, Znorder_20 : Natural := 0;
      --  Replay one root row, or check the correct value of a named skip.
      procedure Replay_Root
        (File : String; C : Fixture_Support.Case_Record;
         Counter : in out Natural) is
      begin
         if File = "bigint_modular.tsv" and then Is_Named_Skip (C) then
            Check_Skipped_Root (C);
            Skipped := Skipped + 1;
            Ada.Text_IO.Put_Line
              ("skip " & File & ":" & Nat_Image (C.Line_Number) & " "
               & To_String (C.Func) & " finding 19 of docs/upstream-findings"
               & ".md: PP.pm overflow gives a wrong oracle root; the correct"
               & " value is asserted");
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
      --  Count the znlog and znorder rows of composite moduli with 40 or
      --  20 digits or more.
      procedure Count_Group_Composite (C : Fixture_Support.Case_Record) is
         F : constant String := To_String (C.Func);
         N : constant BI.Big_Integer :=
           abs Big_Arg (C, Natural (C.Args.Length));
      begin
         if F in "znlog" | "znorder" and then Image (N)'Length >= 20
           and then Pr.Is_Prime (N) = 0
         then
            if F = "znlog" then
               Znlog_20 := Znlog_20 + 1;
               Znlog_40 := Znlog_40 + Boolean'Pos (Image (N)'Length >= 40);
            else
               Znorder_20 := Znorder_20 + 1;
               Znorder_40 := Znorder_40 + Boolean'Pos (Image (N)'Length >= 40);
            end if;
         end if;
      end Count_Group_Composite;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named modular replay");
      for C of Modular_Rows loop
         if Is_Foundation (To_String (C.Func)) and then Is_Binomial_Skip (C)
         then
            Check_Skipped_Binomial (C);
            Binomial_Skipped := Binomial_Skipped + 1;
            Ada.Text_IO.Put_Line
              ("named skip bigint_modular.tsv:" & Nat_Image (C.Line_Number)
               & " binomialmod finding 8 of docs/upstream-findings.md:"
               & " Math::BigInt bnok fails in PP.pm; the exact binomial"
               & " modulo m is asserted");
         elsif Is_Foundation (To_String (C.Func)) then
            Check_Row ("bigint_modular.tsv", C, Foundation_Compute (C));
            Modular := Modular + 1;
         elsif Is_Root_Function (To_String (C.Func)) then
            Count_Composite (C);
            Replay_Root ("bigint_modular.tsv", C, Root_Modular);
         elsif Is_Group_Function (To_String (C.Func)) then
            Count_Group_Composite (C);
            Check_Row ("bigint_modular.tsv", C, Group_Compute (C));
            Group_Modular := Group_Modular + 1;
         end if;
      end loop;
      for C of Helper_Rows loop
         if Is_Foundation (To_String (C.Func)) then
            Check_Row ("bigint_modhelpers.tsv", C, Foundation_Compute (C));
            Helpers := Helpers + 1;
         elsif Is_Root_Function (To_String (C.Func)) then
            Replay_Root ("bigint_modhelpers.tsv", C, Root_Helpers);
         elsif Is_Group_Function (To_String (C.Func)) then
            Check_Row ("bigint_modhelpers.tsv", C, Group_Compute (C));
            Group_Helpers := Group_Helpers + 1;
         end if;
      end loop;
      for C of Wide_Rows loop
         declare
            F : constant String := To_String (C.Func);
            Wide : constant Boolean := Any_Wide (C);
            Done : Boolean := True;
         begin
            if Wide then
               Wide_Total := Wide_Total + 1;
            end if;
            if Is_Wide_Root (F) then
               if All_Fit_U64 (C) then
                  Root_Excluded := Root_Excluded + 1;
                  Done := False;
               else
                  Replay_Root ("modular.tsv", C, Root_Wide);
               end if;
            elsif Is_Extra_Wide (F) then
               if Wide then
                  Check_Row ("modular.tsv", C, Group_Compute (C));
                  Group_Wide := Group_Wide + 1;
               else
                  Done := False;
               end if;
            elsif not Is_Wide_Function (F) then
               Done := False;
            elsif All_Fit_U64 (C) then
               Excluded := Excluded + 1;
               Done := False;
            else
               Check_Row ("modular.tsv", C, Wide_Compute (C));
               if Owned_By_Arith (F) then
                  Arith_Wide := Arith_Wide + 1;
               else
                  Owner_Wide := Owner_Wide + 1;
               end if;
            end if;
            if Wide and then Done then
               Wide_Replayed := Wide_Replayed + 1;
            end if;
         end;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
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
        ("skips foundation binomialmod named " & Nat_Image (Binomial_Skipped)
         & " (finding 8); roots named " & Nat_Image (Skipped)
         & " (finding 19: bigint_modular.tsv lines 294 295 438 439)");
      Ada.Text_IO.Put_Line
        ("rows groups bigint_modular=" & Nat_Image (Group_Modular)
         & " bigint_modhelpers=" & Nat_Image (Group_Helpers)
         & " wide_modular=" & Nat_Image (Group_Wide));
      Ada.Text_IO.Put_Line
        ("rows wide modular.tsv total=" & Nat_Image (Wide_Total)
         & " replayed=" & Nat_Image (Wide_Replayed) & " skipped="
         & Nat_Image (Wide_Total - Wide_Replayed));
      Ada.Text_IO.Put_Line
        ("rows composite40 znlog=" & Nat_Image (Znlog_40)
         & " znorder=" & Nat_Image (Znorder_40) & " skipped=0");
      Ada.Text_IO.Put_Line
        ("rows composite20 znlog=" & Nat_Image (Znlog_20)
         & " znorder=" & Nat_Image (Znorder_20) & " skipped=0");
      Assert (Group_Modular = Expected_Group_Modular_Rows,
              "all unit-group rows of bigint_modular.tsv are selected");
      Assert (Group_Helpers = Expected_Group_Helper_Rows,
              "all pisano_period rows of bigint_modhelpers.tsv are selected");
      Assert (Group_Wide = Expected_Group_Wide_Rows,
              "all wide unit-group rows of modular.tsv are selected");
      Assert (Wide_Total = Expected_Wide_Rows
              and then Wide_Replayed = Wide_Total,
              "every wide row of modular.tsv is replayed");
      Assert (Znlog_40 = Expected_Composite_Znlog_40
              and then Znorder_40 = Expected_Composite_Znorder_40
              and then Znlog_20 = Expected_Composite_Znlog_20
              and then Znorder_20 = Expected_Composite_Znorder_20,
              "the composite znlog and znorder rows are all replayed");
      Assert (Binomial_Skipped = Expected_Binomial_Skips,
              "the binomialmod rows of finding 8 are the named skips");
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
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_modular", Modular + Helpers + Arith_Wide
              + Owner_Wide + Root_Modular + Root_Helpers + Root_Wide
              + Group_Modular + Group_Helpers + Group_Wide,
              Skipped + Binomial_Skipped, Expected_Rows);
   end Replay;
   function Native_Image (R : Math_Prime_Util.Int.Optional_U64) return String
   is (if R.Defined then Image (To_Big (R.Value)) else "undef");
   --  The unit-group functions against their native counterparts over a
   --  small range of moduli, with negative and oversize A.
   procedure Cross_Check_Small is
      N, M : BI.Big_Integer;
   begin
      for I in 0 .. 3_000 loop
         N := BI.To_Big_Integer (I);
         Assert (Mo.Is_Carmichael (N) = Cl.Is_Carmichael (U64 (I)),
                 "is_carmichael against the native function");
         Assert (Mo.Is_Quasi_Carmichael (N)
                 = Natural (Cl.Is_Quasi_Carmichael (U64 (I))),
                 "is_quasi_carmichael against the native function");
      end loop;
      for I in 0 .. 200 loop
         M := BI.To_Big_Integer (I);
         Assert (Optional_Image (Mo.Znprimroot (M))
                 = Native_Image (Nm.Znprimroot (U64 (I))),
                 "znprimroot against the native function");
         Assert (Optional_Image (Mo.Pisano_Period (M))
                 = Native_Image (Nm.Pisano_Period (U64 (I))),
                 "pisano_period against the native function");
         for A in -3 .. I + 3 loop
            N := BI.To_Big_Integer (A);
            Assert (Optional_Image (Mo.Znorder (N, M))
                    = Native_Image (Nm.Znorder (I128 (A), U64 (I))),
                    "znorder against the native function");
            Assert (Mo.Is_Primitive_Root (N, M)
                    = Nm.Is_Primitive_Root (I128 (A), U64 (I)),
                    "is_primitive_root against the native function");
         end loop;
      end loop;
      for I in 0 .. 30 loop
         M := BI.To_Big_Integer (I);
         for A in 0 .. I + 2 loop
            for G in 0 .. I + 2 loop
               Assert (Optional_Image (Mo.Znlog (BI.To_Big_Integer (A),
                                                 BI.To_Big_Integer (G), M))
                       = Native_Image (Nm.Znlog (U64 (A), U64 (G), U64 (I))),
                       "znlog against the native function");
            end loop;
         end loop;
      end loop;
   end Cross_Check_Small;
   --  Values outside the fixtures: signed and zero moduli, ranges, errors.
   --  Rootmod: faults 1 and 2 of row MPUADA-BIG-MODULAR-ROOTMOD-AND-
   --  BINOMIALMOD-FAULTS. A root is proven by raising it to the power K;
   --  a missing root is proven by the power test of the group of units.
   Failures : Natural := 0;
   procedure Expect (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         Failures := Failures + 1;
         Ada.Text_IO.Put_Line ("FAIL " & Message);
      end if;
   end Expect;
   procedure Check_Root_Faults is
      procedure Try
        (A, K, N : BI.Big_Integer; R : out Optional_Big;
         Raised : out Boolean) is
      begin
         R := Mo.Rootmod (A, K, N);
         Raised := False;
      exception
         when E : others =>
            Ada.Text_IO.Put_Line
              ("rootmod (" & Image (A) & ", " & Image (K) & ", " & Image (N)
               & ") raised " & Ada.Exceptions.Exception_Name (E) & ": "
               & Ada.Exceptions.Exception_Message (E));
            R := Undefined;
            Raised := True;
      end Try;
      --  Rootmod has no root and raises nothing.
      function No_Root (A, K, N : BI.Big_Integer) return Boolean is
         R : Optional_Big;
         Raised : Boolean;
      begin
         Try (A, K, N, R, Raised);
         return not Raised and then not R.Defined;
      end No_Root;
      --  Rootmod has a root, it raises nothing, and R**K = A modulo N.
      function Has_Root (A, K, N : BI.Big_Integer) return Boolean is
         R : Optional_Big;
         Raised : Boolean;
      begin
         Try (A, K, N, R, Raised);
         return not Raised and then R.Defined
           and then R.Value < N
           and then Ar.Powmod (R.Value, K, N).Value = A mod N;
      end Has_Root;
      --  The first prime of 100 bits with Q**2 dividing P - 1.
      function Prime_With_Square (Q : Natural) return BI.Big_Integer is
         P : BI.Big_Integer := Pr.Next_Prime (BI.To_Big_Integer (2) ** 99);
      begin
         while (P - 1) mod BI.To_Big_Integer (Q * Q) /= 0 loop
            P := Pr.Next_Prime (P);
         end loop;
         return P;
      end Prime_With_Square;
      --  The first A that is no Q-th power modulo the prime P, where Q
      --  divides P - 1: A**((P - 1) / Q) is not one (Euler's criterion).
      function Non_Power (P : BI.Big_Integer; Q : Natural)
         return BI.Big_Integer
      is
         A : BI.Big_Integer := 2;
      begin
         while Ar.Powmod (A, (P - 1) / BI.To_Big_Integer (Q), P).Value = 1
         loop
            A := A + 1;
         end loop;
         return A;
      end Non_Power;
      P2 : constant BI.Big_Integer := Prime_With_Square (2);
      P3 : constant BI.Big_Integer := Prime_With_Square (3);
      A2 : constant BI.Big_Integer := Non_Power (P2, 2);
      A3 : constant BI.Big_Integer := Non_Power (P3, 3);
      Big_P : constant BI.Big_Integer := 1_000_003;
      Cube : constant BI.Big_Integer := BI.To_Big_Integer (100) ** 3;
      Seven : constant BI.Big_Integer := 7;
   begin
      Ada.Text_IO.Put_Line ("rootmod fault 1 primes " & Image (P2) & " "
                            & Image (P3));
      --  Fault 1: a non-residue gave the second call of the prime loop a
      --  zero, and the inverse of zero raised Constraint_Error.
      Expect (No_Root (2, 4, 13), "rootmod (2, 4, 13) has no root");
      Expect (Pr.Is_Prime (P2) /= 0 and then Pr.Is_Prime (P3) /= 0
              and then (P2 - 1) mod 4 = 0 and then (P3 - 1) mod 9 = 0,
              "the searched primes have the wanted square divisor");
      Expect (No_Root (A2, 8, P2), "no 8th root of a non-square, 100 bits");
      Expect (No_Root (A3, 9, P3), "no 9th root of a non-cube, 100 bits");
      Expect (Has_Root (3, 4, 13), "rootmod (3, 4, 13) has a root");
      --  Fault 2: a modulus with more than 1_000_000 roots.
      Expect (Pr.Is_Prime (Big_P) /= 0, "1000003 is prime");
      Expect (Mo.Sqrtmod (13 * Big_P ** 2, Big_P ** 3).Defined,
              "sqrtmod has a root of 13 * p**2 modulo p**3");
      Expect (Has_Root (13 * Big_P ** 2, 2, Big_P ** 3),
              "rootmod over p**3 does not list all roots");
      --  More than a million roots for K = 3 and K = 6: p**7 with A a
      --  multiple of p**3 or p**6, so the reduction by p**K, the lift and
      --  the root modulo p all run without the list of roots.
      Expect (Has_Root ((13 * Big_P) ** 3, 3, Big_P ** 7),
              "cube root modulo p**7 of a multiple of p**3");
      Expect (Has_Root ((13 * Big_P) ** 6, 6, Big_P ** 7),
              "sixth root modulo p**7 of a multiple of p**6");
      --  Other prime power moduli reach the Hensel lift: a cube modulo
      --  7**4, a 7th power modulo 7**3 (K is the prime), a multiple of
      --  7**3, a composite K, and a number that is no cube.
      Expect (Has_Root (Cube, 3, Seven ** 4), "cube root modulo 7**4");
      Expect (Has_Root (BI.To_Big_Integer (3) ** 7, 7, Seven ** 3),
              "7th root modulo 7**3");
      Expect (Has_Root (BI.To_Big_Integer (14) ** 3, 3, Seven ** 5),
              "cube root of a multiple of 7**3");
      Expect (Has_Root (BI.To_Big_Integer (4) ** 6, 6, Seven ** 3),
              "sixth root modulo 7**3");
      Expect (No_Root (3, 3, Seven ** 3), "3 is no cube modulo 7**3");
   end Check_Root_Faults;
   --  Binomialmod: fault 3. Where the binomial itself fits the Ada big
   --  integer limit (6432 bits) Big.Arith.Binomial is the oracle; where it
   --  does not, the reference of the named skips is.
   procedure Check_Binomial_Faults is
      function Safe_Binomial (N, K, M : BI.Big_Integer) return Optional_Big is
      begin
         return Mo.Binomialmod (N, K, M);
      exception
         when E : others =>
            Ada.Text_IO.Put_Line
              ("binomialmod (" & Image (N) & ", " & Image (K) & ", "
               & Image (M) & ") raised " & Ada.Exceptions.Exception_Name (E)
               & ": " & Ada.Exceptions.Exception_Message (E));
            return Undefined;
      end Safe_Binomial;
      Two64 : constant BI.Big_Integer := BI.To_Big_Integer (2) ** 64;
      Two70 : constant BI.Big_Integer := BI.To_Big_Integer (2) ** 70;
      Moduli : constant array (1 .. 4) of BI.Big_Integer :=
        [7, 1_000, 1_000_000_007, 4_611_686_018_427_387_847];
      Indexes : constant array (1 .. 4) of BI.Big_Integer :=
        [100, 101, Two64 - 100, Two64 - 101];
   begin
      for I in Moduli'Range loop
         for J in Indexes'Range loop
            declare
               R : constant Optional_Big :=
                 Safe_Binomial (Two64, Indexes (J), Moduli (I));
            begin
               Expect (R.Defined
                       and then R.Value
                         = Ar.Binomial (Two64, Indexes (J)) mod Moduli (I),
                       "binomialmod equals Big.Arith.Binomial reduced");
            end;
         end loop;
      end loop;
      --  The criterion value C (2**70, 200) modulo 7: C (2**70, 200) has
      --  about 12750 bits, more than Big.Arith.Binomial can hold.
      Expect (Safe_Binomial (Two70, 200, 7).Defined
              and then Safe_Binomial (Two70, 200, 7).Value
                = Reference_Binomial (Two70, 200, 7),
              "binomialmod (2**70, 200, 7)");
      Expect (Safe_Binomial (Two70, Two70 - 200, 7).Defined
              and then Safe_Binomial (Two70, Two70 - 200, 7).Value
                = Reference_Binomial (Two70, 200, 7),
              "binomialmod reflects K to N - K");
      begin
         Expect (not Mo.Binomialmod (BI.To_Big_Integer (2) ** 200,
                                     BI.To_Big_Integer (2) ** 100, 7).Defined,
                 "an index beyond U64 has no value");
      exception
         when Constraint_Error =>
            null;
      end;
   end Check_Binomial_Faults;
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
      function Big_Binomial_Index return Optional_Big is
        (Mo.Binomialmod (-5, V ("100000000000000000000"), 7));
      Pairs_2 : constant Mo.Congruence_List := [(2, 3), (3, 5)];
      Pairs_Neg : constant Mo.Congruence_List := [(2, -3), (3, -5)];
      Pairs_Zero : constant Mo.Congruence_List := [(2, 3), (3, 0)];
      Pairs_Bad : constant Mo.Congruence_List := [(1, 2), (2, 4)];
      Pairs_Share : constant Mo.Congruence_List := [(1, 2), (3, 4)];
      Pairs_One : constant Mo.Congruence_List := [(-1, 5)];
      No_Pairs : constant Mo.Congruence_List (1 .. 0) := [];
      function Negative_Quasi return Optional_Big is
        (Optional_Big'(True, BI.To_Big_Integer (Mo.Is_Quasi_Carmichael (-1))));
      function Negative_Pisano return Optional_Big is
        (Mo.Pisano_Period (-1));
      --  A logarithm that the search finds: it raises the base back to the
      --  target and is no larger than the exponent that made the target.
      function Round_Trip (Base, Exponent, Modulus : BI.Big_Integer)
         return Boolean
      is
         Target : constant BI.Big_Integer :=
           Ar.Powmod (Base, Exponent, Modulus).Value;
         R : constant Optional_Big := Mo.Znlog (Target, Base, Modulus);
      begin
         return R.Defined and then R.Value <= Exponent
           and then Ar.Powmod (Base, R.Value, Modulus).Value = Target;
      end Round_Trip;
   begin
      Assert (T.Name /= null, "named modular edges");
      Failures := 0;
      Check_Root_Faults;
      Check_Binomial_Faults;
      Assert (Failures = 0, "rootmod and binomialmod faults, see FAIL");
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
      Assert (Mo.Binomialmod (V ("100000000000000000000"), 200, 7).Defined
              and then Mo.Binomialmod (V ("100000000000000000000"), 200, 7)
                .Value = Reference_Binomial
                  (V ("100000000000000000000"), 200, 7),
              "a bigint binomial with large K has its value");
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
      --  Unit-group functions: signed and zero moduli, known values.
      Assert (Is_Val (Mo.Znorder (2, 7), 3), "order of 2 modulo 7");
      Assert (Is_Val (Mo.Znorder (3, -7), 6), "order modulo a negative N");
      Assert (Is_Val (Mo.Znorder (-1, 7), 2), "order of a negative A");
      Assert (Is_Val (Mo.Znorder (5, 16), 4), "order of 5 modulo 16");
      Assert (Is_Val (Mo.Znorder (5, 1), 1), "order modulo one");
      Assert (not Mo.Znorder (0, 7).Defined, "order of zero");
      Assert (not Mo.Znorder (4, 8).Defined, "order of a non-unit");
      Assert (not Mo.Znorder (2, 0).Defined, "order modulo zero");
      Assert (Is_Val (Mo.Znlog (8, 2, 13), 3), "2**3 = 8 modulo 13");
      Assert (Is_Val (Mo.Znlog (1, 5, -13), 0), "log of one");
      Assert (Is_Val (Mo.Znlog (0, 2, 8), 3), "0 = 2**3 modulo 8");
      Assert (Is_Val (Mo.Znlog (0, 0, 7), 1), "0 = 0**1");
      Assert (Is_Val (Mo.Znlog (5, 3, 1), 0), "log modulo one");
      Assert (not Mo.Znlog (3, 2, 7).Defined, "3 is not a power of 2");
      Assert (not Mo.Znlog (2, 0, 7).Defined, "no power of zero is 2");
      Assert (not Mo.Znlog (5, 3, 0).Defined, "log modulo zero");
      Assert (Round_Trip (5, V ("123456789012345678"), 1_000_000_007),
              "baby-step giant-step modulo a prime");
      Assert (Round_Trip (3, V ("918273645546372819"),
                          V ("2305843009213693951")),
              "Pohlig-Hellman modulo 2**61 - 1");
      Assert (not Mo.Znprimroot (0).Defined, "no root modulo zero");
      Assert (Is_Val (Mo.Znprimroot (1), 0), "root modulo one");
      Assert (Is_Val (Mo.Znprimroot (4), 3), "root modulo four");
      Assert (Is_Val (Mo.Znprimroot (-7), 3), "root modulo a negative N");
      Assert (Is_Val (Mo.Znprimroot (6), 5), "root modulo six");
      Assert (Is_Val (Mo.Znprimroot (25), 2), "root modulo 25");
      Assert (not Mo.Znprimroot (12).Defined, "no root modulo 12");
      Assert (not Mo.Znprimroot (15).Defined, "no root modulo 15");
      Assert (Mo.Is_Primitive_Root (3, 7), "3 modulo 7");
      Assert (not Mo.Is_Primitive_Root (2, 7), "2 modulo 7");
      Assert (Mo.Is_Primitive_Root (7, -10), "7 modulo -10");
      Assert (not Mo.Is_Primitive_Root (9, 10), "9 modulo 10");
      Assert (Mo.Is_Primitive_Root (0, 1), "every A modulo one");
      Assert (not Mo.Is_Primitive_Root (5, 0), "modulo zero");
      Assert (Mo.Is_Carmichael (561) and then Mo.Is_Carmichael (1_105)
              and then Mo.Is_Carmichael (41_041), "Carmichael numbers");
      Assert (not Mo.Is_Carmichael (560) and then not Mo.Is_Carmichael (-561)
              and then not Mo.Is_Carmichael (1_000_003), "other numbers");
      Assert (Is_Val (Mo.Pisano_Period (100), 300), "pi (100)");
      Assert (Is_Val (Mo.Pisano_Period (1_000), 1_500), "pi (1000)");
      Assert (Is_Val (Mo.Pisano_Period (0), 0), "pi (0)");
      Assert (Outcome (Negative_Quasi'Access) = "ERROR",
              "negative is_quasi_carmichael is refused");
      Assert (Outcome (Negative_Pisano'Access) = "ERROR",
              "negative pisano_period is refused");
      Cross_Check_Small;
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
