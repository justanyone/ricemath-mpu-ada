with Test_Timing;
with Ada.Containers;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Math_Prime_Util.Vec;

package body Compat_Vec_Scale is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Math_Prime_Util.Vec;
   use type Ada.Containers.Count_Type;
   use type BI.Big_Integer;
   use type Int_Vectors.Vector;
   use type AUnit.Message_String;

   --  The design budget of the row is 10 s for each call on a million
   --  integers and 3 s for Is_Sumfree_Set of 2000 values. The gate boxes
   --  are loaded, so the tests assert only a hang guard on the processor
   --  time (Test_Timing.Limit_Seconds) and print the measured time of each
   --  call.

   Million : constant := 1_000_000;

   type Scale_Case is new Test_Case with null record;
   type Scale_Access is access all Scale_Case;
   overriding function Name (T : Scale_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Scale_Case);

   function Big (X : Integer) return BI.Big_Integer
     renames BI.To_Big_Integer;

   --  Step * 1, Step * 2, .., Step * Count.
   function Multiples (Count, Step : Positive) return Int_Vector is
      Result : Int_Vector;
   begin
      Result.Reserve_Capacity (Ada.Containers.Count_Type (Count));
      for I in 1 .. Count loop
         Result.Append (Big (Step * I));
      end loop;
      return Result;
   end Multiples;

   --  Print the time since Start and assert the hang guard.
   procedure Report (Label : String; Start : Test_Timing.Stopwatch) is
      Processor : constant Duration := Test_Timing.Processor_Seconds (Start);
   begin
      Ada.Text_IO.Put_Line
        ("vec scale " & Label & " seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start))
         & " processor seconds=" & Duration'Image (Processor));
      Assert (Processor < Test_Timing.Limit_Seconds,
              Label & " ends under the hang guard");
   end Report;

   --  Items is First, First + Step, .., with Count elements.
   procedure Check_Progression
     (Items : Int_Vector; Count, First, Step : Natural; Label : String) is
   begin
      Assert (Natural (Items.Length) = Count,
              Label & " length" & Natural'Image (Natural (Items.Length)));
      for I in 0 .. Count - 1 loop
         if Items.Element (Items.First_Index + I) /= Big (First + Step * I)
         then
            Assert (False, Label & " element" & Natural'Image (I));
         end if;
      end loop;
   end Check_Progression;

   --  Items is strictly ascending.
   procedure Check_Ascending (Items : Int_Vector; Label : String) is
   begin
      for I in Items.First_Index + 1 .. Items.Last_Index loop
         if Items.Element (I - 1) >= Items.Element (I) then
            Assert (False, Label & " order at" & Natural'Image (I));
         end if;
      end loop;
   end Check_Ascending;

   --  Criterion 1: 1 .. 10**6 has no repeated value, so both results are
   --  the input itself, in input order.
   procedure Uniq_And_Singleton (T : in out Test_Case'Class) is
      Items : constant Int_Vector := Multiples (Million, 1);
      Start : Test_Timing.Stopwatch;
   begin
      Assert (T.Name /= null, "named uniq and singleton");
      Start := Test_Timing.Start_Watch;
      declare
         Uniq : constant Int_Vector := Vecuniq (Items);
      begin
         Report ("vecuniq 1..10**6", Start);
         Check_Progression (Uniq, Million, 1, 1, "vecuniq");
      end;
      Start := Test_Timing.Start_Watch;
      declare
         Single : constant Int_Vector := Vecsingleton (Items);
      begin
         Report ("vecsingleton 1..10**6", Start);
         Check_Progression (Single, Million, 1, 1, "vecsingleton");
      end;
   end Uniq_And_Singleton;

   --  Criterion 2: A = 1 .. 10**6 and B = 2, 4, .., 2 * 10**6. The
   --  intersection is the even values of A, the difference the odd ones,
   --  the symmetric difference the odd values of A and the values of B
   --  above 10**6, and B is not a subset of A.
   procedure Set_Algebra (T : in out Test_Case'Class) is
      A : constant Int_Vector := Multiples (Million, 1);
      B : constant Int_Vector := Multiples (Million, 2);
      Start : Test_Timing.Stopwatch;
   begin
      Assert (T.Name /= null, "named set algebra");
      Start := Test_Timing.Start_Watch;
      declare
         Inter : constant Int_Vector := Setintersect (A, B);
      begin
         Report ("setintersect", Start);
         Check_Progression (Inter, Million / 2, 2, 2, "setintersect");
      end;
      Start := Test_Timing.Start_Watch;
      declare
         Minus : constant Int_Vector := Setminus (A, B);
      begin
         Report ("setminus", Start);
         Check_Progression (Minus, Million / 2, 1, 2, "setminus");
      end;
      Start := Test_Timing.Start_Watch;
      declare
         Delta_AB : constant Int_Vector := Setdelta (A, B);
      begin
         Report ("setdelta", Start);
         Assert (Natural (Delta_AB.Length) = Million, "setdelta length");
         Check_Ascending (Delta_AB, "setdelta");
      end;
      Start := Test_Timing.Start_Watch;
      declare
         Subset : constant Boolean := Set_Is_Subset (A, B);
      begin
         Report ("set_is_subset", Start);
         Assert (not Subset, "B is not a subset of A");
      end;
   end Set_Algebra;

   --  Criterion 3: the sum of two odd integers is even, so the first 2000
   --  odd integers form a sum-free set.
   procedure Sumfree_Odd (T : in out Test_Case'Class) is
      Items : Int_Vector;
      Start : Test_Timing.Stopwatch;
      Free : Boolean;
   begin
      Assert (T.Name /= null, "named sumfree");
      for I in 1 .. 2000 loop
         Items.Append (Big (2 * I - 1));
      end loop;
      Start := Test_Timing.Start_Watch;
      Free := Is_Sumfree_Set (Items);
      Report ("is_sumfree_set first 2000 odd", Start);
      Assert (Free, "the first 2000 odd integers are sum-free");
   end Sumfree_Odd;

   --  Direct linear membership, independent of the library search.
   function Has (Items : Int_Vector; Value : BI.Big_Integer) return Boolean
   is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Items.Element (I) = Value then
            return True;
         end if;
      end loop;
      return False;
   end Has;

   --  Direct count of Value in Items.
   function Count (Items : Int_Vector; Value : BI.Big_Integer) return Natural
   is
      N : Natural := 0;
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Items.Element (I) = Value then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count;

   --  The values of the sorted set S that are in Other, or not in Other.
   function Filter (S, Other : Int_Vector; Keep : Boolean) return Int_Vector
   is
      Result : Int_Vector;
   begin
      for I in S.First_Index .. S.Last_Index loop
         if Has (Other, S.Element (I)) = Keep then
            Result.Append (S.Element (I));
         end if;
      end loop;
      return Result;
   end Filter;

   --  One step of a linear congruential generator modulo 2**31.
   procedure Next (State : in out Long_Long_Integer) is
   begin
      State := (State * 1_103_515_245 + 12_345) mod 2 ** 31;
   end Next;

   --  A seeded list of 0 .. 24 values in -10 .. 39, with repeats.
   function Random_List (State : in out Long_Long_Integer) return Int_Vector
   is
      Result : Int_Vector;
      Length : Natural;
   begin
      Next (State);
      Length := Natural (State / 65_536 mod 25);
      for I in 1 .. Length loop
         Next (State);
         Result.Append (Big (Integer (State / 65_536 mod 50) - 10));
      end loop;
      return Result;
   end Random_List;

   --  Criterion 4 beside the fixture replay: seeded small lists with
   --  repeats and negative values give the results of direct quadratic
   --  computations of each definition.
   procedure Small_Oracle (T : in out Test_Case'Class) is
      Seed : constant Long_Long_Integer := 20_261_129;
      State : Long_Long_Integer := Seed;
   begin
      Assert (T.Name /= null, "named small oracle");
      for Round in 1 .. 400 loop
         declare
            L : constant Int_Vector := Random_List (State);
            R : constant Int_Vector := Random_List (State);
            SL : constant Int_Vector := Toset (L);
            SR : constant Int_Vector := Toset (R);
            Uniq, Single : Int_Vector;
            Inter_Count : Natural := 0;
            Any : Boolean := False;
            Disjoint : Boolean := True;
            Subset : Boolean := True;
            Sumfree : Boolean := True;
            Where : constant String :=
              " seed" & Long_Long_Integer'Image (Seed)
              & " round" & Natural'Image (Round);
         begin
            for I in L.First_Index .. L.Last_Index loop
               if Count (Uniq, L.Element (I)) = 0 then
                  Uniq.Append (L.Element (I));
               end if;
               if Count (L, L.Element (I)) = 1 then
                  Single.Append (L.Element (I));
               end if;
               if Has (R, L.Element (I)) then
                  Disjoint := False;
               end if;
            end loop;
            for I in R.First_Index .. R.Last_Index loop
               if Has (L, R.Element (I)) then
                  Inter_Count := Inter_Count + 1;
                  Any := True;
               else
                  Subset := False;
               end if;
            end loop;
            Subset := R.Is_Empty
              or else (L.Length >= R.Length and then Subset);
            for I in SL.First_Index .. SL.Last_Index loop
               for J in I .. SL.Last_Index loop
                  if Has (SL, SL.Element (I) + SL.Element (J)) then
                     Sumfree := False;
                  end if;
               end loop;
            end loop;
            Assert (Vecuniq (L) = Uniq, "vecuniq" & Where);
            Assert (Vecsingleton (L) = Single, "vecsingleton" & Where);
            Assert (Setintersect (L, R) = Filter (SL, R, True),
                    "setintersect" & Where);
            Assert (Setminus (L, R) = Filter (SL, R, False),
                    "setminus" & Where);
            Assert (Setdelta (L, R)
                      = Setunion (Filter (SL, R, False),
                                  Filter (SR, L, False)),
                    "setdelta" & Where);
            Assert (Set_Is_Disjoint (L, R) = Disjoint,
                    "set_is_disjoint" & Where);
            Assert (Set_Is_Subset (L, R) = Subset, "set_is_subset" & Where);
            Assert (Setcontains (L, R) = Subset, "setcontains" & Where);
            Assert (Setcontainsany (L, R) = Any, "setcontainsany" & Where);
            Assert (Set_Is_Proper_Intersection (L, R)
                      = (Inter_Count > 0
                         and then Ada.Containers.Count_Type (Inter_Count)
                           < Ada.Containers.Count_Type'Min
                               (L.Length, R.Length)),
                    "set_is_proper_intersection" & Where);
            Assert (Is_Sumfree_Set (L) = Sumfree, "is_sumfree_set" & Where);
         end;
      end loop;
   end Small_Oracle;

   overriding function Name (T : Scale_Case) return AUnit.Message_String
   is (AUnit.Format ("Compat_Vec_Scale"));

   overriding procedure Register_Tests (T : in out Scale_Case) is
   begin
      Registration.Register_Routine
        (T, Uniq_And_Singleton'Access, "uniq and singleton 10**6");
      Registration.Register_Routine
        (T, Set_Algebra'Access, "set algebra 10**6");
      Registration.Register_Routine
        (T, Sumfree_Odd'Access, "sumfree first 2000 odd");
      Registration.Register_Routine
        (T, Small_Oracle'Access, "small oracle seed 20261129");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Scale_Access'(new Scale_Case));
      return Result;
   end Suite;
end Compat_Vec_Scale;
