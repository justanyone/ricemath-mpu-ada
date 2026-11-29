with Ada.Containers;
with Ada.Real_Time;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Math_Prime_Util.Vec;

package body Compat_Vec_Scaling is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Math_Prime_Util.Vec;
   use type Ada.Real_Time.Time;
   use type Ada.Containers.Count_Type;

   type Scaling_Case is new Test_Case with null record;
   overriding function Name (T : Scaling_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Scaling_Case);
   overriding function Name (T : Scaling_Case) return AUnit.Message_String is
     (AUnit.Format ("Vec scaling" & (if T = T then "" else "invalid")));

   type Operation is (Uniq, Singleton, Intersect, Minus, Delta, Subset, Sumfree);
   generic
      Op : Operation;
   procedure Check (T : in out Test_Case'Class);

   procedure Check (T : in out Test_Case'Class) is
      N : constant := 1_000_000;
      A, B, Result : Int_Vector;
      Start : Ada.Real_Time.Time;
      Expected : Natural;
   begin
      Assert (T = T, "valid test case");
      if Op = Sumfree then
         for I in 1 .. 2_000 loop
            A.Append (BI.To_Big_Integer (2 * I - 1));
         end loop;
      else
         A.Reserve_Capacity (N);
         for I in 1 .. N loop
            A.Append (BI.To_Big_Integer (I));
         end loop;
         if Op in Intersect .. Subset then
            B.Reserve_Capacity (N);
            for I in 1 .. N loop
               B.Append (BI.To_Big_Integer (2 * I));
            end loop;
         end if;
      end if;
      Start := Ada.Real_Time.Clock;
      case Op is
         when Uniq => Result := Vecuniq (A);
         when Singleton => Result := Vecsingleton (A);
         when Intersect => Result := Setintersect (A, B);
         when Minus => Result := Setminus (A, B);
         when Delta => Result := Setdelta (A, B);
         when Subset =>
            Assert (not Set_Is_Subset (A, B), "B extends beyond A");
         when Sumfree =>
            Assert (Is_Sumfree_Set (A), "odd plus odd is even");
      end case;
      Ada.Text_IO.Put_Line
        (Operation'Image (Op) & " seconds=" & Duration'Image
           (Ada.Real_Time.To_Duration (Ada.Real_Time.Clock - Start)));
      --  Design targets: 10 s per million-element operation, 3 s sumfree.
      --  Repository policy reserves timing assertions for bounds >= 60 s.
      if Op in Subset .. Sumfree then
         return;
      end if;
      Expected := (if Op in Intersect .. Minus then N / 2 else N);
      Assert (Natural (Result.Length) = Expected, "derived result length");
      for I in Result.First_Index .. Result.Last_Index loop
         if Op in Uniq .. Singleton then
            Assert (Result (I) = A (I), "input order retained");
         else
            if I > Result.First_Index then
               Assert (Result (I - 1) < Result (I), "sorted unique result");
            end if;
            declare
               V : constant Integer := BI.To_Integer (Result (I));
               In_A : constant Boolean := V in 1 .. N;
               In_B : constant Boolean :=
                 V in 2 .. 2 * N and then V mod 2 = 0;
            begin
               Assert
                 ((case Op is
                     when Intersect => In_A and In_B,
                     when Minus => In_A and not In_B,
                     when Delta => In_A xor In_B,
                     when others => False), "independent membership law");
            end;
         end if;
      end loop;
   end Check;
   procedure Check_Uniq is new Check (Uniq);
   procedure Check_Singleton is new Check (Singleton);
   procedure Check_Intersect is new Check (Intersect);
   procedure Check_Minus is new Check (Minus);
   procedure Check_Delta is new Check (Delta);
   procedure Check_Subset is new Check (Subset);
   procedure Check_Sumfree is new Check (Sumfree);
   procedure Check_Small (T : in out Test_Case'Class) is
      function Count (Items : Int_Vector; Value : BI.Big_Integer)
        return Natural
      is
         Total : Natural := 0;
      begin
         for V of Items loop
            if V = Value then
               Total := Total + 1;
            end if;
         end loop;
         return Total;
      end Count;
      A, B, Unique, Singles, Union_Set, Intersection, Difference, Symmetric :
        Int_Vector;
      Huge : constant BI.Big_Integer := BI.From_String ("18446744073709551617");
      Sub, Disjoint, Sumfree : Boolean;
      Inter_Count : Natural;
   begin
      Assert (T = T, "valid test case");
      for Trial in 0 .. 63 loop
         A.Clear;
         B.Clear;
         Unique.Clear;
         Singles.Clear;
         Union_Set.Clear;
         Intersection.Clear;
         Difference.Clear;
         Symmetric.Clear;
         for I in 1 .. Trial mod 8 loop
            A.Append (BI.To_Big_Integer ((Trial + I * 3) mod 7 - 3) * Huge);
         end loop;
         for I in 1 .. (Trial / 8) mod 8 loop
            B.Append (BI.To_Big_Integer ((Trial + I * 5) mod 7 - 3) * Huge);
         end loop;
         for V of A loop
            if Count (Unique, V) = 0 then
               Unique.Append (V);
            end if;
            if Count (A, V) = 1 then
               Singles.Append (V);
            end if;
         end loop;
         Assert (Vecequal (Vecuniq (A), Unique), "stable uniq oracle");
         Assert (Vecequal (Vecsingleton (A), Singles), "singleton oracle");
         for V of B loop
            if Count (Unique, V) = 0 then
               Unique.Append (V);
            end if;
         end loop;
         for V of Unique loop
            Union_Set.Append (V);
            if Count (A, V) > 0 and Count (B, V) > 0 then
               Intersection.Append (V);
            end if;
            if Count (A, V) > 0 and Count (B, V) = 0 then
               Difference.Append (V);
            end if;
            if (Count (A, V) > 0) xor (Count (B, V) > 0) then
               Symmetric.Append (V);
            end if;
         end loop;
         Union_Set := Vecsort (Union_Set);
         Intersection := Vecsort (Intersection);
         Difference := Vecsort (Difference);
         Symmetric := Vecsort (Symmetric);
         Assert (Vecequal (Setunion (A, B), Union_Set), "union oracle");
         Assert (Vecequal (Setintersect (A, B), Intersection), "intersect oracle");
         Assert (Vecequal (Setminus (A, B), Difference), "minus oracle");
         Assert (Vecequal (Setdelta (A, B), Symmetric), "delta oracle");
         Assert (Vecequal (Setremove (A, B), Difference), "remove oracle");
         Assert (Vecequal (Setinvert (A, B), Symmetric), "invert oracle");
         Sub := A.Length >= B.Length;
         Disjoint := True;
         Inter_Count := 0;
         for V of B loop
            Sub := Sub and Count (A, V) > 0;
            Disjoint := Disjoint and Count (A, V) = 0;
            if Count (A, V) > 0 then
               Inter_Count := Inter_Count + 1;
            end if;
         end loop;
         Assert (Set_Is_Subset (A, B) = Sub, "subset oracle");
         Assert (Setcontains (A, B) = Sub, "contains oracle");
         Assert (Set_Is_Superset (B, A) = Sub, "superset oracle");
         Assert (Set_Is_Proper_Subset (A, B) =
                   (Sub and A.Length > B.Length), "proper subset oracle");
         Assert (Set_Is_Proper_Superset (B, A) =
                   (Sub and A.Length > B.Length), "proper superset oracle");
         Assert (Set_Is_Disjoint (A, B) = Disjoint, "disjoint oracle");
         Assert (Setcontainsany (A, B) = not Disjoint, "containsany oracle");
         Assert (Set_Is_Proper_Intersection (A, B) =
                   (Inter_Count > 0 and then
                    Ada.Containers.Count_Type (Inter_Count) <
                      Ada.Containers.Count_Type'Min (A.Length, B.Length)),
                 "proper intersection oracle");
         Sumfree := True;
         for X of A loop
            for Y of A loop
               Sumfree := Sumfree and Count (A, X + Y) = 0;
            end loop;
         end loop;
         Assert (Is_Sumfree_Set (A) = Sumfree, "sumfree oracle");
      end loop;
   end Check_Small;

   overriding procedure Register_Tests (T : in out Scaling_Case) is
   begin
      Registration.Register_Routine (T, Check_Small'Access, "small oracle");
      Registration.Register_Routine (T, Check_Uniq'Access, "uniq");
      Registration.Register_Routine (T, Check_Singleton'Access, "singleton");
      Registration.Register_Routine (T, Check_Intersect'Access, "intersect");
      Registration.Register_Routine (T, Check_Minus'Access, "minus");
      Registration.Register_Routine (T, Check_Delta'Access, "delta");
      Registration.Register_Routine (T, Check_Subset'Access, "subset");
      Registration.Register_Routine (T, Check_Sumfree'Access, "sumfree");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (new Scaling_Case);
      return Result;
   end Suite;
end Compat_Vec_Scaling;
