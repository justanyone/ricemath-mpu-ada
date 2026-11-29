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
   overriding procedure Register_Tests (T : in out Scaling_Case) is
   begin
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
