with Ada.Assertions;
with Ada.Containers.Generic_Array_Sort;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Math_Prime_Util.Vec.Folds;
with Prop_Support;

package body Prop_Vec is
   use AUnit.Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Vec;
   use Prop_Support;
   use type U64;
   use type BI.Big_Integer;
   use type Int_Vector;
   use type Ada.Containers.Count_Type;
   use type Ada.Strings.Unbounded.Unbounded_String;
   type Vector_Case is new Test_Case with null record;
   type Vector_Case_Access is access all Vector_Case;
   overriding function Name (T : Vector_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Vector_Case);
   overriding function Name (T : Vector_Case) return AUnit.Message_String is
     (AUnit.Format ("Prop_Vec seed 20261020"));
   procedure Assert (Good : Boolean; I : Positive; Law : String) is
   begin
      Check (Good, "Prop_Vec", Default_Seed, I, Law);
   end Assert;
   type Numbers is array (Positive range <>) of Integer;
   procedure Sort is new Ada.Containers.Generic_Array_Sort
     (Positive, Integer, Numbers);
   type Operation is (Union_Op, Intersect_Op, Minus_Op, Delta_Op, Sort_Op);
   procedure Lists (Op : Operation) is
      Seed : U64 := Default_Seed;
      Left, Right, Expected, Actual : Int_Vector;
      Raw : Numbers (1 .. 20);
      L, R : Boolean;
   begin
      for I in 1 .. Case_Count loop
         Left.Clear;
         Right.Clear;
         Expected.Clear;
         --  Force both empty inputs, either empty side, and then duplicates.
         for J in 1 .. (if I mod 4 = 1 then 0 else 20) loop
            Raw (J) := Integer (Below (Seed, 11)) - 5;
            Left.Append (BI.To_Big_Integer (Raw (J)));
         end loop;
         for J in 1 .. (if I mod 4 = 2 or else I = 1 then 0 else 20) loop
            Right.Append (BI.To_Big_Integer (Integer (Below (Seed, 11)) - 5));
         end loop;
         if Op = Sort_Op then
            if not Left.Is_Empty then
               Sort (Raw);
               for V of Raw loop
                  Expected.Append (BI.To_Big_Integer (V));
               end loop;
            end if;
         else
            --  Naive scans over the complete generated value domain.
            for V in -5 .. 5 loop
               L := Left.Contains (BI.To_Big_Integer (V));
               R := Right.Contains (BI.To_Big_Integer (V));
               if (case Op is
                     when Union_Op => L or else R,
                     when Intersect_Op => L and then R,
                     when Minus_Op => L and then not R,
                     when Delta_Op => L xor R,
                     when Sort_Op => False)
               then
                  Expected.Append (BI.To_Big_Integer (V));
               end if;
            end loop;
         end if;
         Actual := (case Op is
                      when Union_Op => Setunion (Left, Right),
                      when Intersect_Op => Setintersect (Left, Right),
                      when Minus_Op => Setminus (Left, Right),
                      when Delta_Op => Setdelta (Left, Right),
                      when Sort_Op => Vecsort (Left));
         Assert (Actual = Expected, I, Op'Image);
      end loop;
   end Lists;
   procedure Union_Law (Unused_T : in out Test_Case'Class) is
   begin
      Lists (Union_Op);
   end Union_Law;
   procedure Intersect_Law (Unused_T : in out Test_Case'Class) is
   begin
      Lists (Intersect_Op);
   end Intersect_Law;
   procedure Minus_Law (Unused_T : in out Test_Case'Class) is
   begin
      Lists (Minus_Op);
   end Minus_Law;
   procedure Delta_Law (Unused_T : in out Test_Case'Class) is
   begin
      Lists (Delta_Op);
   end Delta_Law;
   procedure Sort_Law (Unused_T : in out Test_Case'Class) is
   begin
      Lists (Sort_Op);
   end Sort_Law;
   procedure Boundaries (Unused_T : in out Test_Case'Class) is
      Empty, Values : Int_Vector;
      Big : constant BI.Big_Integer := BI.From_String ("18446744073709551615");
      Result : BI.Big_Integer := BI.To_Big_Integer (0);
      Rejected : Boolean;
   begin
      Assert (Vecsum (Empty) = 0 and then Vecprod (Empty) = 1,
              1, "empty folds");
      for Is_Min in Boolean loop
         Rejected := False;
         begin
            Result := (if Is_Min then Vecmin (Empty) else Vecmax (Empty));
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Rejected := True;
         end;
         Assert (Rejected, 1, "empty extrema " & Result'Image);
      end loop;
      Values.Append (Big);
      Values.Append (Big);
      Assert (Vecsum (Values) = Big * 2, 1, "sum beyond U64");
      Assert (Vecprod (Values) = Big * Big, 1, "product beyond U64");
   end Boundaries;
   procedure Windows (Unused_T : in out Test_Case'Class) is
      use Math_Prime_Util.Vec.Folds;
      use Ada.Strings.Unbounded;
      function Copy (W : Value_Array) return Value_Array is (W);
      function Window is new Vecwindow (Copy);
      function Add (A, B : U64) return U64 is (A + B);
      function Slide is new Vecslide (Add);
      Items : String_Vectors.Vector;
      Indexes : Int_Vector;
      Got : Extract_Vectors.Vector;
   begin
      Assert (Window (2, 2, [1, 2, 3, 4, 5]) = [1, 2, 3, 4], 1, "windows");
      Assert (Window (1, 6, [1, 2, 3, 4, 5])'Length = 0, 1, "large window");
      Assert (Window (1, 1, Value_Array'(1 .. 0 => 0))'Length = 0,
              1, "empty window");
      Assert (Slide ([U64'Last, 1]) = [0], 1, "modular callback overflow");
      Items.Append (To_Unbounded_String ("a"));
      Items.Append (To_Unbounded_String ("b"));
      Items.Append (To_Unbounded_String ("c"));
      for V of Numbers'[0, -1, 3, -4] loop
         Indexes.Append (BI.To_Big_Integer (V));
      end loop;
      Got := Vecextract (Items, Indexes);
      Assert (Got.Length = 4 and then Got.Element (1).Text = "a"
              and then Got.Element (2).Text = "c"
              and then Got.Element (3).Missing
              and then Got.Element (4).Missing, 1, "indexed extraction");
      Got := Vecextract (Items, BI.To_Big_Integer (13));
      Assert (Got.Length = 3 and then Got.Element (1).Text = "a"
              and then Got.Element (2).Text = "c"
              and then Got.Element (3).Missing,
              1, "mask extraction");
   end Windows;
   procedure Predicates (Unused_T : in out Test_Case'Class) is
      Visits : Natural := 0;
      Match : Boolean := True;
      function Predicate (V : BI.Big_Integer) return Boolean is
      begin
         Visits := Visits + 1;
         Assert (V = BI.To_Big_Integer (Visits), 1, "predicate order");
         return (if V = 2 then Match else not Match);
      end Predicate;
      function Any_Match is new Vecany (Predicate);
      function All_Match is new Vecall (Predicate);
      function None_Match is new Vecnone (Predicate);
      function Not_All is new Vecnotall (Predicate);
      function First_Index is new Vecfirstidx (Predicate);
      procedure First is new Vecfirst (Predicate);
      Values, Empty : Int_Vector;
      Found : Boolean;
      Value : BI.Big_Integer;
   begin
      for V in 1 .. 4 loop
         Values.Append (BI.To_Big_Integer (V));
      end loop;
      Assert (Any_Match (Values) and then Visits = 2, 1, "any stops");
      Visits := 0;
      Assert (not None_Match (Values) and then Visits = 2, 1, "none stops");
      Visits := 0;
      Assert (First_Index (Values) = 1 and then Visits = 2, 1, "index stops");
      Visits := 0;
      First (Values, Value, Found);
      Assert (Found and then Value = 2 and then Visits = 2, 1, "first stops");
      Visits := 0;
      Match := False;
      Assert (not All_Match (Values) and then Visits = 2, 1, "all stops");
      Visits := 0;
      Assert (Not_All (Values) and then Visits = 2, 1, "notall stops");
      Visits := 0;
      First (Empty, Value, Found);
      Assert (not Any_Match (Empty) and then All_Match (Empty)
              and then None_Match (Empty) and then not Not_All (Empty)
              and then First_Index (Empty) = -1
              and then not Found and then Value = 0
              and then Visits = 0, 1, "empty predicates");
   end Predicates;
   procedure Generator (Unused_T : in out Test_Case'Class) is
      type Seeds is array (Positive range <>) of U64;
      Seed, Reference, Value : U64;
      K : Natural := 0;
   begin
      for Initial of Seeds'[0, 1, Default_Seed, U64'Last] loop
         Seed := Initial;
         Reference := Initial;
         for I in 1 .. Case_Count loop
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Assert (Next_U64 (Seed) = Reference, I, "LCG reference");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Value := Below (Seed, 1);
            Assert (Value = 0 and then Seed = Reference, I, "unit bound");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Value := Below (Seed, U64'Last);
            Assert (Value = Reference mod U64'Last, I, "large bound");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Value := In_Range (Seed, U64'Last - 1, U64'Last);
            Assert (Value = U64'Last - 1 + Reference mod 2,
                    I, "high interval");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Value := In_Range (Seed, 0, U64'Last);
            Assert (Value = Reference, I, "full interval");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Value := In_Range (Seed, 7, 7);
            Assert (Value = 7 and then Seed = Reference,
                    I, "singleton interval");
            Reference := Reference * 6_364_136_223_846_793_005 + 1;
            Assert (Odd (Seed) = (Reference or 1), I, "odd draw");
         end loop;
      end loop;
      --  Independent sieve establishes every indexed prime and both endpoints.
      declare
         Composite : array (2 .. 9_999) of Boolean := [others => False];
      begin
         for N in Composite'Range loop
            if not Composite (N) then
               K := K + 1;
               Assert (Small_Prime (K) = U64 (N), K, "indexed prime");
               for M in 2 .. 9_999 / N loop
                  Composite (N * M) := True;
               end loop;
            end if;
         end loop;
      end;
      Assert (K = Prime_Index'Last, 1, "prime count");
   end Generator;
   procedure Diagnostics (T : in out Test_Case'Class) is
      Seen : Boolean := False;
      Failure : AUnit.Assertions.Failure_Iter;
   begin
      Ada.Text_IO.Put_Line ("property cases" & Case_Count'Image);
      begin
         Check (False, "diagnostic suite", 42, 7, "deliberate failure");
      exception
         when AUnit.Assertions.Assertion_Error =>
            Failure := AUnit.Assertions.First_Failure
              (AUnit.Assertions.Test (T));
            if AUnit.Assertions.Has_Failure (Failure) then
               Seen := AUnit.Assertions.Get_Failure (Failure).Message.all =
                   "diagnostic suite seed 42 case 7: deliberate failure";
            end if;
            AUnit.Assertions.Clear_Failures (AUnit.Assertions.Test (T));
      end;
      Assert (Seen, 1, "failure includes suite seed case");
   end Diagnostics;
   overriding procedure Register_Tests (T : in out Vector_Case) is
   begin
      Registration.Register_Routine (T, Union_Law'Access, "union");
      Registration.Register_Routine (T, Intersect_Law'Access, "intersection");
      Registration.Register_Routine (T, Minus_Law'Access, "minus");
      Registration.Register_Routine (T, Delta_Law'Access, "delta");
      Registration.Register_Routine (T, Sort_Law'Access, "sort");
      Registration.Register_Routine (T, Boundaries'Access, "boundaries");
      Registration.Register_Routine (T, Windows'Access, "windows");
      Registration.Register_Routine (T, Predicates'Access, "predicates");
      Registration.Register_Routine (T, Generator'Access, "generator");
      Registration.Register_Routine (T, Diagnostics'Access, "diagnostics");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
      Item : constant Vector_Case_Access := new Vector_Case;
   begin
      Result.Add_Test (Item);
      return Result;
   end Suite;
end Prop_Vec;
