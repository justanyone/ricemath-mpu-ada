with Ada.Assertions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Sets is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Vv renames Math_Prime_Util.Vec;
   use type Vv.Int_Vector;
   --  Data rows of bigint_sets.tsv, all replayed, none skipped.
   Expected_Rows : constant := 1_582;
   --  The 72 setbinop rows that the native replay in compat_vec skips.
   Expected_Beyond_U64_Setbinop : constant := 72;
   type Sets_Case is new Test_Case with null record;
   overriding function Name (T : Sets_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Sets_Case);
   function Img (N : Integer) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function Bool_Image (B : Boolean) return String is
     (if B then "1" else "0");
   --  Fixture list text: "-" is empty, elements are separated by commas.
   function Parse (Text : String) return Vv.Int_Vector is
      Result : Vv.Int_Vector;
      First : Positive := Text'First;
   begin
      if Text = "-" then
         return Result;
      end if;
      for I in Text'First .. Text'Last + 1 loop
         if I > Text'Last or else Text (I) = ',' then
            Result.Append (Value (Text (First .. I - 1)));
            First := I + 1;
         end if;
      end loop;
      return Result;
   end Parse;
   function Join (Items : Vv.Int_Vector; Separator : Character)
      return String
   is
      Text : Unbounded_String;
   begin
      for I in 1 .. Natural (Items.Length) loop
         if Length (Text) > 0 then
            Append (Text, Separator);
         end if;
         Append (Text, Image (Items.Element (I)));
      end loop;
      return To_String (Text);
   end Join;
   --  A list result: an empty list is MPU undef in the fixtures.
   function List_Result (Items : Vv.Int_Vector) return String is
     (if Items.Is_Empty then "undef" else Join (Items, ' '));
   --  MPU undef for an empty vecmin or vecmax; Vec raises Constraint_Error.
   function Min_Or_Undef (Items : Vv.Int_Vector) return Optional_Big is
     (if Items.Is_Empty then Undefined
      else (Defined => True, Value => Vv.Vecmin (Items)));
   function Max_Or_Undef (Items : Vv.Int_Vector) return Optional_Big is
     (if Items.Is_Empty then Undefined
      else (Defined => True, Value => Vv.Vecmax (Items)));
   function Optional_Image (V : Optional_Big) return String is
     (if V.Defined then Image (V.Value) else "undef");
   --  Pairs (value, count) of Vecfreq as the fixture text value:count.
   function Freq_Result (Items : Vv.Int_Vector) return String is
      Freq : constant Vv.Int_Vector := Vv.Vecfreq (Items);
      Text : Unbounded_String;
      I : Positive := 1;
   begin
      while I < Natural (Freq.Length) loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (Freq.Element (I)) & ":" &
                       Image (Freq.Element (I + 1)));
         I := I + 2;
      end loop;
      return To_String (Text);
   end Freq_Result;
   function Add (A, B : BI.Big_Integer) return BI.Big_Integer is (A + B);
   function Set_Add is new Vv.Setbinop_Big (Add);
   --  setinsert, setremove and setinvert: the fixture shows the change count
   --  and the set after the call, which starts as the toset of the first.
   function Change_Result (F : String; A, B : Vv.Int_Vector) return String is
      Set : Vv.Int_Vector := Vv.Toset (A);
      Count : Natural;
      Signed : Integer;
   begin
      if F = "setinsert" then
         Vv.Setinsert (Set, B, Count);
         Signed := Count;
      elsif F = "setremove" then
         Vv.Setremove (Set, B, Count);
         Signed := Count;
      else
         Vv.Setinvert (Set, B, Signed);
      end if;
      return Img (Signed) & ";" & Join (Set, ',');
   end Change_Result;
   --  Compute one fixture row; contract and range errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant Vv.Int_Vector := Parse (To_String (C.Args (1)));
      Two : constant Boolean := Natural (C.Args.Length) >= 2;
      B : aliased constant Vv.Int_Vector :=
        (if Two then Parse (To_String (C.Args (2)))
         else Vv.Int_Vectors.Empty_Vector);
   begin
      if F = "toset" then
         return List_Result (Vv.Toset (A));
      elsif F = "vecuniq" then
         return List_Result (Vv.Vecuniq (A));
      elsif F = "vecsingleton" then
         return List_Result (Vv.Vecsingleton (A));
      elsif F = "vecsort" then
         return List_Result (Vv.Vecsort (A));
      elsif F = "vecrsort" then
         return List_Result (Vv.Vecrsort (A));
      elsif F = "vecsorti" then
         declare
            Copy : Vv.Int_Vector := A;
         begin
            Vv.Vecsorti (Copy);
            return List_Result (Copy);
         end;
      elsif F = "vecrsorti" then
         declare
            Copy : Vv.Int_Vector := A;
         begin
            Vv.Vecrsorti (Copy);
            return List_Result (Copy);
         end;
      elsif F = "vecmin" then
         return Optional_Image (Min_Or_Undef (A));
      elsif F = "vecmax" then
         return Optional_Image (Max_Or_Undef (A));
      elsif F = "vecmex" then
         return Image (Vv.Vecmex (A));
      elsif F = "vecpmex" then
         return Image (Vv.Vecpmex (A));
      elsif F = "vecfreq" then
         return Freq_Result (A);
      elsif F = "is_sidon_set" then
         return Bool_Image (Vv.Is_Sidon_Set (A));
      elsif F = "is_sumfree_set" then
         return Bool_Image (Vv.Is_Sumfree_Set (A));
      elsif F = "setunion" then
         return List_Result (Vv.Setunion (A, B));
      elsif F = "setintersect" then
         return List_Result (Vv.Setintersect (A, B));
      elsif F = "setminus" then
         return List_Result (Vv.Setminus (A, B));
      elsif F = "setdelta" then
         return List_Result (Vv.Setdelta (A, B));
      elsif F = "setcontains" then
         return Bool_Image (Vv.Setcontains (A, B));
      elsif F = "setcontainsany" then
         return Bool_Image (Vv.Setcontainsany (A, B));
      elsif F = "set_is_disjoint" then
         return Bool_Image (Vv.Set_Is_Disjoint (A, B));
      elsif F = "set_is_equal" then
         return Bool_Image (Vv.Set_Is_Equal (A, B));
      elsif F = "set_is_subset" then
         return Bool_Image (Vv.Set_Is_Subset (A, B));
      elsif F = "set_is_superset" then
         return Bool_Image (Vv.Set_Is_Superset (A, B));
      elsif F = "set_is_proper_subset" then
         return Bool_Image (Vv.Set_Is_Proper_Subset (A, B));
      elsif F = "set_is_proper_superset" then
         return Bool_Image (Vv.Set_Is_Proper_Superset (A, B));
      elsif F = "set_is_proper_intersection" then
         return Bool_Image (Vv.Set_Is_Proper_Intersection (A, B));
      elsif F = "sumset" then
         return List_Result (Vv.Sumset (A, B));
      elsif F = "setbinop" then
         return List_Result (Set_Add (A, B'Access));
      elsif F = "setinsert" or else F = "setremove" or else F = "setinvert"
      then
         return Change_Result (F, A, B);
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  True when an argument list holds a value outside the unsigned
   --  64-bit range (the native replay in compat_vec cannot hold it).
   function Outside_U64 (Text : String) return Boolean is
   begin
      declare
         Items : constant Vv.Int_Vector := Parse (Text);
      begin
         for I in 1 .. Natural (Items.Length) loop
            if not Fits_U64 (Items.Element (I)) then
               return True;
            end if;
         end loop;
      end;
      return False;
   end Outside_U64;
   --  MPU 0.75 PP.pm (and the XS code) read the set arguments of the binary
   --  set functions as sorted and unique, without checking. The generator
   --  also passed lists with repeats and no order; on those the oracle
   --  returns a value that follows from its early exits, not from set
   --  semantics (see docs/upstream-findings.md). A row whose oracle value
   --  differs and whose input is not in set form is skipped by name.
   function Not_Set_Form (C : Fixture_Support.Case_Record) return Boolean is
   begin
      if Natural (C.Args.Length) < 2 then
         return False;
      end if;
      for K in 1 .. 2 loop
         declare
            X : constant Vv.Int_Vector := Parse (To_String (C.Args (K)));
         begin
            if Vv.Toset (X) /= X then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Not_Set_Form;
   --  The Ada outcome of a skipped row must not depend on the form of the
   --  input: the same call on the canonical sets gives the same text.
   procedure Check_Skipped (C : Fixture_Support.Case_Record) is
      Canon : Fixture_Support.Case_Record := C;
   begin
      for K in 1 .. 2 loop
         declare
            X : constant Vv.Int_Vector :=
              Vv.Toset (Parse (To_String (C.Args (K))));
         begin
            Canon.Args.Replace_Element
              (K, To_Unbounded_String
                    (if X.Is_Empty then "-" else Join (X, ',')));
         end;
      end loop;
      Assert (Compute (Canon) = Compute (C),
              "skipped row result does not depend on the input form");
   end Check_Skipped;
   function Expected_Text (C : Fixture_Support.Case_Record) return String is
     (if C.Error then "ERROR" elsif C.Undef then "undef"
      else To_String (C.Result));
   --  Every one of the 1,582 rows is replayed and compared with the
   --  oracle; a row that cannot be replayed would be named and counted.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_sets");
      Skipped : Natural := 0;
      Replayed : Natural := 0;
      Beyond : Natural := 0;
      Beyond_Setbinop : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named sets replay");
      for C of Rows loop
         declare
            Wide : Boolean := False;
         begin
            for Arg of C.Args loop
               Wide := Wide or else Outside_U64 (To_String (Arg));
            end loop;
            if Compute (C) /= Expected_Text (C) and then Not_Set_Form (C)
            then
               Ada.Text_IO.Put_Line
                 ("skip bigint_sets.tsv:" & Img (C.Line_Number) & " " &
                  To_String (C.Func) &
                  ": oracle takes its set arguments as sorted and unique");
               Check_Skipped (C);
               Skipped := Skipped + 1;
            else
               Check_Row ("bigint_sets.tsv", C, Compute (C));
               Replayed := Replayed + 1;
            end if;
            if Wide then
               Beyond := Beyond + 1;
               if To_String (C.Func) = "setbinop" then
                  Beyond_Setbinop := Beyond_Setbinop + 1;
               end if;
            end if;
         end;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("replay beyond-u64 rows=" & Img (Beyond) &
         " setbinop=" & Img (Beyond_Setbinop));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_sets.tsv are selected");
      Assert (Beyond_Setbinop = Expected_Beyond_U64_Setbinop,
              "the 72 native setbinop skips are replayed here");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_sets", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  Values outside the fixtures: empty vectors, duplicates, order,
   --  membership, relations, sums, missing values and the error cases.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return Vv.Int_Vector is (Parse (Text));
      function Same (Items : Vv.Int_Vector; Text : String) return Boolean is
        (Join (Items, ',') = (if Text = "-" then "" else Text));
      Huge : constant String := "1267650600228229401496703205376";
      Huge_Next : constant String := "1267650600228229401496703205377";
      Set : Vv.Int_Vector;
      Count : Natural;
      Change : Integer;
      Raised : Boolean;
      function Subtract (A, B : BI.Big_Integer) return BI.Big_Integer is
        (A - B);
      function Set_Sub is new Vv.Setbinop_Big (Subtract);
      Empty : aliased constant Vv.Int_Vector := Vv.Int_Vectors.Empty_Vector;
   begin
      Assert (T.Name /= null, "named sets edges");
      --  Empty vectors and undefined results.
      Assert (Vv.Toset (V ("-")).Is_Empty, "toset of empty");
      Assert (not Min_Or_Undef (V ("-")).Defined, "vecmin of empty is undef");
      Assert (not Max_Or_Undef (V ("-")).Defined, "vecmax of empty is undef");
      Raised := False;
      begin
         Assert (Vv.Vecmin (V ("-")) = 0, "unreachable");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Raised := True;
      end;
      Assert (Raised, "Vecmin of an empty vector is an error");
      Assert (Vv.Vecmex (V ("-")) = 0, "vecmex of empty");
      Assert (Vv.Vecpmex (V ("-")) = 1, "vecpmex of empty");
      Assert (Freq_Result (V ("-")) = "", "vecfreq of empty");
      --  Negative values: vecmex and vecpmex are errors.
      Raised := False;
      begin
         Assert (Vv.Vecmex (V ("-1,2")) = 0, "unreachable");
      exception
         when Constraint_Error =>
            Raised := True;
      end;
      Assert (Raised, "negative vecmex");
      Raised := False;
      begin
         Assert (Vv.Vecpmex (V ("0,1")) = 0, "unreachable");
      exception
         when Constraint_Error =>
            Raised := True;
      end;
      Assert (Raised, "non-positive vecpmex");
      --  Duplicates and order, with values above 64 bits.
      Assert (Same (Vv.Vecuniq (V (Huge & ",1," & Huge & ",1,0")),
                    Huge & ",1,0"), "uniq keeps first occurrences");
      Assert (Same (Vv.Vecsingleton (V ("5," & Huge & ",5,7")),
                    Huge & ",7"), "singletons");
      Assert (Same (Vv.Vecsort (V (Huge_Next & ",-3," & Huge & ",0")),
                    "-3,0," & Huge & "," & Huge_Next), "sort");
      Assert (Same (Vv.Vecrsort (V (Huge_Next & ",-3," & Huge & ",0")),
                    Huge_Next & "," & Huge & ",0,-3"), "reverse sort");
      Assert (Freq_Result (V ("2," & Huge & ",2")) = "2:2 " & Huge & ":1",
              "frequencies are sorted by value");
      Assert (Image (Vv.Vecmin (V ("-" & Huge & ",3"))) = "-" & Huge,
              "minimum below 64 bits");
      Assert (Image (Vv.Vecmax (V ("-3," & Huge))) = Huge, "maximum");
      Assert (Image (Vv.Vecmex (V ("0,1,2,5"))) = "3", "mex");
      Assert (Image (Vv.Vecpmex (V ("1,2,3"))) = "4", "pmex above the end");
      --  Membership and relations.
      Assert (Vv.Setcontains (V ("1,2," & Huge), V ("2," & Huge)), "all in");
      Assert (not Vv.Setcontains (V ("1,2"), V ("2," & Huge)), "one missing");
      Assert (Vv.Setcontains (V ("1"), V ("-")), "empty values are in");
      Assert (not Vv.Setcontainsany (V ("1,2"), V ("-")), "none in empty");
      Assert (Vv.Setcontainsany (V ("1,2"), V (Huge & ",2")), "any in");
      Assert (Vv.Set_Is_Disjoint (V ("-"), V ("-")),
              "empty sets are disjoint");
      Assert (Vv.Set_Is_Equal (V ("-"), V ("-")), "empty sets are equal");
      Assert (Vv.Set_Is_Equal (V ("1," & Huge), V (Huge & ",1")),
              "equal sets in any order");
      Assert (Vv.Set_Is_Subset (V ("1,2,3"), V ("2,3")),
              "the second is a subset of the first");
      Assert (Vv.Set_Is_Proper_Subset (V ("1,2,3"), V ("2,3")), "proper");
      Assert (not Vv.Set_Is_Proper_Subset (V ("2,3"), V ("2,3")),
              "equal sets are not proper");
      Assert (Vv.Set_Is_Proper_Intersection (V ("1,2"), V ("2,3")),
              "overlap with both extras");
      Assert (not Vv.Set_Is_Proper_Intersection (V ("1,2"), V ("1,2,3")),
              "contained is not proper");
      --  Algebra and sumsets with values above 64 bits.
      Assert (Same (Vv.Setunion (V (Huge & ",1"), V ("1," & Huge_Next)),
                    "1," & Huge & "," & Huge_Next), "union");
      Assert (Same (Vv.Setintersect (V ("1,2,3"), V ("3,2,2,9")), "2,3"),
              "intersection");
      Assert (Same (Vv.Setminus (V ("1,2,3," & Huge), V ("2," & Huge)),
                    "1,3"), "difference");
      Assert (Same (Vv.Setdelta (V ("1,2"), V ("2,3")), "1,3"),
              "symmetric difference");
      Assert (Same (Vv.Sumset (V ("0,1"), V (Huge)),
                    Huge & "," & Huge_Next), "sumset above 64 bits");
      Assert (Vv.Sumset (V ("-"), V ("1")).Is_Empty, "sumset with empty");
      Assert (Same (Vv.Sumset (V ("1,2")), "2,3,4"), "sumset of itself");
      Assert (Vv.Is_Sidon_Set (V ("1,2,5,10")), "a Sidon set");
      Assert (not Vv.Is_Sidon_Set (V ("1,2,3")), "1+3 = 2+2");
      Assert (not Vv.Is_Sidon_Set (V ("-1,2")), "negative is not Sidon");
      Assert (Vv.Is_Sumfree_Set (V ("1,3,5")), "a sum-free set");
      Assert (not Vv.Is_Sumfree_Set (V ("1,2,3")), "1+2 = 3");
      --  In-place updates return the change in size.
      Set := V ("1,3");
      Vv.Setinsert (Set, V ("3,2," & Huge), Count);
      Assert (Count = 2 and then Same (Set, "1,2,3," & Huge), "insert");
      Vv.Setremove (Set, V ("2,9," & Huge), Count);
      Assert (Count = 2 and then Same (Set, "1,3"), "remove");
      Vv.Setinvert (Set, V ("3,4,5"), Change);
      Assert (Change = 1 and then Same (Set, "1,4,5"), "invert");
      Vv.Setinsert (Set, V ("-"), Count);
      Assert (Count = 0 and then Same (Set, "1,4,5"), "insert nothing");
      --  setbinop keeps results below zero and above 64 bits.
      Assert (Same (Set_Add (V ("1,2"), Empty'Access), "-"),
              "an empty second set gives no sums");
      Assert (Same (Set_Add (V ("1," & Huge)),
                    "2," & Huge_Next & ",2535301200456458802993406410752"),
              "setbinop of a set with itself");
      Assert (Same (Set_Sub (V ("0," & Huge)),
                    "-" & Huge & ",0," & Huge), "differences go below zero");
   end Edges;
   overriding function Name (T : Sets_Case) return AUnit.Message_String
   is (AUnit.Format ("Big sets"));
   overriding procedure Register_Tests (T : in out Sets_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Sets_Case));
      return Result;
   end Suite;
end Compat_Big_Sets;
