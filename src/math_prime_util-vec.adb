with Ada.Containers;

package body Math_Prime_Util.Vec with SPARK_Mode => Off is
   use type Int_Vector;

   function Less (L, R : BI.Big_Integer) return Boolean is (L < R);
   package Sorting is new Int_Vectors.Generic_Sorting (Less);

   function To_BI (N : Integer) return BI.Big_Integer
     renames BI.To_Big_Integer;

   --  One flag for each element of a sorted unique copy (Vecuniq).
   package Flag_Vectors is new Ada.Containers.Vectors
     (Index_Type => Positive, Element_Type => Boolean);

   --  The first index I of the ascending Sorted with Sorted (I) >= Value,
   --  or Sorted.Last_Index + 1 when there is none. Binary search, as the
   --  sorted-set lookups of xs_set.c; log2 (length) comparisons.
   function Lower_Bound (Sorted : Int_Vector; Value : BI.Big_Integer)
     return Positive;

   function Lower_Bound (Sorted : Int_Vector; Value : BI.Big_Integer)
     return Positive
   is
      Lo : Positive := Sorted.First_Index;
      Hi : Positive := Sorted.Last_Index + 1;
      Mid : Positive;
   begin
      while Lo < Hi loop
         Mid := Lo + (Hi - Lo) / 2;
         if Sorted (Mid) < Value then
            Lo := Mid + 1;
         else
            Hi := Mid;
         end if;
      end loop;
      return Lo;
   end Lower_Bound;

   --  True when Value is an element of the ascending Sorted.
   function Sorted_Contains (Sorted : Int_Vector; Value : BI.Big_Integer)
     return Boolean;

   function Sorted_Contains (Sorted : Int_Vector; Value : BI.Big_Integer)
     return Boolean
   is
      I : constant Positive := Lower_Bound (Sorted, Value);
   begin
      return I <= Sorted.Last_Index and then Sorted (I) = Value;
   end Sorted_Contains;

   procedure Reverse_Items (Items : in out Int_Vector);

   procedure Reverse_Items (Items : in out Int_Vector) is
      Lo : Positive := Items.First_Index;
      Hi : Integer := Integer (Items.Last_Index);
      Tmp : BI.Big_Integer;
   begin
      while Integer (Lo) < Hi loop
         Tmp := Items (Lo);
         Items (Lo) := Items (Positive (Hi));
         Items (Positive (Hi)) := Tmp;
         Lo := Lo + 1;
         Hi := Hi - 1;
      end loop;
   end Reverse_Items;

   function Take
     (Items : String_Vectors.Vector; Index : BI.Big_Integer)
      return Extract_Element;

   function Take
     (Items : String_Vectors.Vector; Index : BI.Big_Integer)
      return Extract_Element
   is
      use Ada.Strings.Unbounded;
      Length : constant BI.Big_Integer :=
        To_BI (Natural (Items.Length));
      Pos : BI.Big_Integer := Index;
   begin
      if Pos < 0 then
         Pos := Length + Pos;
      end if;
      if Pos < 0 or else Pos >= Length then
         return (Missing => True, Text => Null_Unbounded_String);
      end if;
      return (Missing => False,
              Text => Items (Positive (BI.To_Integer (Pos) + 1)));
   end Take;

   --  Element copies avoid GNAT 16 reference-finalizer links between
   --  generic instances and libraries built with different profiles.
   function Vecany (Items : Int_Vector) return Boolean is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Predicate (Items.Element (I)) then
            return True;
         end if;
      end loop;
      return False;
   end Vecany;

   function Vecall (Items : Int_Vector) return Boolean is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if not Predicate (Items.Element (I)) then
            return False;
         end if;
      end loop;
      return True;
   end Vecall;

   function Vecnone (Items : Int_Vector) return Boolean is
      function Any_Match is new Vecany (Predicate);
   begin
      return not Any_Match (Items);
   end Vecnone;

   function Vecnotall (Items : Int_Vector) return Boolean is
      function All_Match is new Vecall (Predicate);
   begin
      return not All_Match (Items);
   end Vecnotall;

   procedure Vecfirst
     (Items : Int_Vector; Value : out BI.Big_Integer; Found : out Boolean)
   is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Predicate (Items.Element (I)) then
            Value := Items.Element (I);
            Found := True;
            return;
         end if;
      end loop;
      Value := To_BI (0);
      Found := False;
   end Vecfirst;

   function Vecfirstidx (Items : Int_Vector) return Integer is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Predicate (Items.Element (I)) then
            return I - Items.First_Index;
         end if;
      end loop;
      return -1;
   end Vecfirstidx;

   function Vecsum (Items : Int_Vector) return BI.Big_Integer is
      Total : BI.Big_Integer := To_BI (0);
   begin
      for V of Items loop
         Total := Total + V;
      end loop;
      return Total;
   end Vecsum;

   function Vecprod (Items : Int_Vector) return BI.Big_Integer is
      Total : BI.Big_Integer := To_BI (1);
   begin
      for V of Items loop
         Total := Total * V;
      end loop;
      return Total;
   end Vecprod;

   function Vecmin (Items : Int_Vector) return BI.Big_Integer is
      Best : BI.Big_Integer;
   begin
      if Items.Is_Empty then
         raise Constraint_Error with "vecmin of empty list";
      end if;
      Best := Items.First_Element;
      for V of Items loop
         if V < Best then
            Best := V;
         end if;
      end loop;
      return Best;
   end Vecmin;

   function Vecmax (Items : Int_Vector) return BI.Big_Integer is
      Best : BI.Big_Integer;
   begin
      if Items.Is_Empty then
         raise Constraint_Error with "vecmax of empty list";
      end if;
      Best := Items.First_Element;
      for V of Items loop
         if V >= Best then
            Best := V;
         end if;
      end loop;
      return Best;
   end Vecmax;

   function Vecprefixsum (Items : Int_Vector) return Int_Vector is
      Running : BI.Big_Integer := To_BI (0);
      Result : Int_Vector;
   begin
      for V of Items loop
         Running := Running + V;
         Result.Append (Running);
      end loop;
      return Result;
   end Vecprefixsum;

   --  The sorted unique copy holds each value once; its flag marks the
   --  first occurrence, so the result keeps input order in n log n.
   function Vecuniq (Items : Int_Vector) return Int_Vector is
      Distinct : constant Int_Vector := Toset (Items);
      Seen : Flag_Vectors.Vector :=
        Flag_Vectors.To_Vector (False, Distinct.Length);
      Result : Int_Vector;
      K : Positive;
   begin
      for V of Items loop
         K := Lower_Bound (Distinct, V);
         if not Seen.Element (K) then
            Seen.Replace_Element (K, True);
            Result.Append (V);
         end if;
      end loop;
      return Result;
   end Vecuniq;

   --  In the sorted copy the equal values are adjacent: a value occurs
   --  once when its first position is not followed by the same value.
   function Vecsingleton (Items : Int_Vector) return Int_Vector is
      Sorted : constant Int_Vector := Vecsort (Items);
      Result : Int_Vector;
      K : Positive;
   begin
      for V of Items loop
         K := Lower_Bound (Sorted, V);
         if K = Sorted.Last_Index or else Sorted (K + 1) /= V then
            Result.Append (V);
         end if;
      end loop;
      return Result;
   end Vecsingleton;

   function Vecfreq (Items : Int_Vector) return Int_Vector is
      Copy : constant Int_Vector := Vecsort (Items);
      Result : Int_Vector;
      I : Integer := Copy.First_Index;
      Value : BI.Big_Integer;
      Count : Natural;
   begin
      while I <= Integer (Copy.Last_Index) loop
         Value := Copy (Positive (I));
         Count := 0;
         while I <= Integer (Copy.Last_Index)
           and then Copy (Positive (I)) = Value
         loop
            Count := Count + 1;
            I := I + 1;
         end loop;
         Result.Append (Value);
         Result.Append (To_BI (Count));
      end loop;
      return Result;
   end Vecfreq;

   function Vecsort (Items : Int_Vector) return Int_Vector is
      Copy : Int_Vector := Items;
   begin
      Sorting.Sort (Copy);
      return Copy;
   end Vecsort;

   function Vecrsort (Items : Int_Vector) return Int_Vector is
      Copy : Int_Vector := Items;
   begin
      Sorting.Sort (Copy);
      Reverse_Items (Copy);
      return Copy;
   end Vecrsort;

   procedure Vecsorti (Items : in out Int_Vector) is
   begin
      Sorting.Sort (Items);
   end Vecsorti;

   procedure Vecrsorti (Items : in out Int_Vector) is
   begin
      Sorting.Sort (Items);
      Reverse_Items (Items);
   end Vecrsorti;

   function Vecmex (Items : Int_Vector) return BI.Big_Integer is
      N : constant Integer := Integer (Items.Length);
      Seen : array (0 .. N) of Boolean := [others => False];
   begin
      for V of Items loop
         if V < 0 then
            raise Constraint_Error with "vecmex negative";
         end if;
         if V < To_BI (N) then
            Seen (BI.To_Integer (V)) := True;
         end if;
      end loop;
      for I in 0 .. N - 1 loop
         if not Seen (I) then
            return To_BI (I);
         end if;
      end loop;
      return To_BI (N);
   end Vecmex;

   function Vecpmex (Items : Int_Vector) return BI.Big_Integer is
      N : constant Integer := Integer (Items.Length);
      Seen : array (1 .. N) of Boolean := [others => False];
   begin
      for V of Items loop
         if V <= 0 then
            raise Constraint_Error with "vecpmex non-positive";
         end if;
         if V <= To_BI (N) then
            Seen (BI.To_Integer (V)) := True;
         end if;
      end loop;
      for I in 1 .. N loop
         if not Seen (I) then
            return To_BI (I);
         end if;
      end loop;
      return To_BI (N + 1);
   end Vecpmex;

   function Toset (Items : Int_Vector) return Int_Vector is
      Copy : Int_Vector := Items;
      Result : Int_Vector;
   begin
      Sorting.Sort (Copy);
      for V of Copy loop
         if Result.Is_Empty or else Result.Last_Element /= V then
            Result.Append (V);
         end if;
      end loop;
      return Result;
   end Toset;

   function Is_Sidon_Set (Items : Int_Vector) return Boolean is
      S : constant Int_Vector := Toset (Items);
      Sums : Int_Vector;
   begin
      for V of S loop
         if V < 0 then
            return False;
         end if;
      end loop;
      for I in S.First_Index .. S.Last_Index loop
         for J in I .. S.Last_Index loop
            Sums.Append (S (I) + S (J));
         end loop;
      end loop;
      Sorting.Sort (Sums);
      if Sums.Length < 2 then
         return True;
      end if;
      for I in Sums.First_Index + 1 .. Sums.Last_Index loop
         if Sums (I) = Sums (I - 1) then
            return False;
         end if;
      end loop;
      return True;
   end Is_Sidon_Set;

   --  S is sorted: the member test is a binary search, and for each I the
   --  sums grow with J, so the inner loop ends at the first sum above the
   --  largest element.
   function Is_Sumfree_Set (Items : Int_Vector) return Boolean is
      S : constant Int_Vector := Toset (Items);
      Sum : BI.Big_Integer;
   begin
      for I in S.First_Index .. S.Last_Index loop
         for J in I .. S.Last_Index loop
            Sum := S (I) + S (J);
            exit when Sum > S (S.Last_Index);
            if Sorted_Contains (S, Sum) then
               return False;
            end if;
         end loop;
      end loop;
      return True;
   end Is_Sumfree_Set;

   function Sumset (Left, Right : Int_Vector) return Int_Vector is
      Acc : Int_Vector;
   begin
      if Left.Is_Empty or else Right.Is_Empty then
         return Acc;
      end if;
      for X of Left loop
         for Y of Right loop
            Acc.Append (X + Y);
         end loop;
      end loop;
      return Toset (Acc);
   end Sumset;

   function Sumset (Items : Int_Vector) return Int_Vector is
     (Sumset (Items, Items));

   function Vecequal (Left, Right : Int_Vector) return Boolean is
   begin
      if Left.Length /= Right.Length then
         return False;
      end if;
      for I in Left.First_Index .. Left.Last_Index loop
         if Left (I) /= Right (I) then
            return False;
         end if;
      end loop;
      return True;
   end Vecequal;

   function Vecextract
     (Items : String_Vectors.Vector; Mask : BI.Big_Integer)
      return Extract_Vectors.Vector
   is
      Rest : BI.Big_Integer := Mask;
      Two : constant BI.Big_Integer := To_BI (2);
      I : BI.Big_Integer := To_BI (0);
      Result : Extract_Vectors.Vector;
   begin
      if Mask < 0 then
         raise Constraint_Error with "vecextract negative mask";
      end if;
      while Rest > 0 loop
         if Rest mod Two = 1 then
            Result.Append (Take (Items, I));
         end if;
         Rest := Rest / Two;
         I := I + 1;
      end loop;
      return Result;
   end Vecextract;

   function Vecextract
     (Items : String_Vectors.Vector; Indexes : Int_Vector)
      return Extract_Vectors.Vector
   is
      Result : Extract_Vectors.Vector;
   begin
      for Index of Indexes loop
         Result.Append (Take (Items, Index));
      end loop;
      return Result;
   end Vecextract;

   function Setunion (Left, Right : Int_Vector) return Int_Vector is
      Both : Int_Vector := Left;
   begin
      for V of Right loop
         Both.Append (V);
      end loop;
      return Toset (Both);
   end Setunion;

   --  One linear merge of two sorted unique sets, as xs_set.c xs_set_op:
   --  Common keeps the shared values, Left_Only the values only in A and
   --  Right_Only the values only in B. The result is sorted unique.
   function Merge_Sets
     (A, B : Int_Vector; Common, Left_Only, Right_Only : Boolean)
      return Int_Vector;

   function Merge_Sets
     (A, B : Int_Vector; Common, Left_Only, Right_Only : Boolean)
      return Int_Vector
   is
      I : Positive := A.First_Index;
      J : Positive := B.First_Index;
      Result : Int_Vector;
   begin
      while I <= A.Last_Index and then J <= B.Last_Index loop
         if A (I) < B (J) then
            if Left_Only then
               Result.Append (A (I));
            end if;
            I := I + 1;
         elsif B (J) < A (I) then
            if Right_Only then
               Result.Append (B (J));
            end if;
            J := J + 1;
         else
            if Common then
               Result.Append (A (I));
            end if;
            I := I + 1;
            J := J + 1;
         end if;
      end loop;
      if Left_Only then
         for K in I .. A.Last_Index loop
            Result.Append (A (K));
         end loop;
      end if;
      if Right_Only then
         for K in J .. B.Last_Index loop
            Result.Append (B (K));
         end loop;
      end if;
      return Result;
   end Merge_Sets;

   function Setintersect (Left, Right : Int_Vector) return Int_Vector is
     (Merge_Sets (Toset (Left), Toset (Right),
                  Common => True, Left_Only => False, Right_Only => False));

   function Setminus (Left, Right : Int_Vector) return Int_Vector is
     (Merge_Sets (Toset (Left), Toset (Right),
                  Common => False, Left_Only => True, Right_Only => False));

   function Setdelta (Left, Right : Int_Vector) return Int_Vector is
     (Merge_Sets (Toset (Left), Toset (Right),
                  Common => False, Left_Only => True, Right_Only => True));

   function Setinsert (Set, Values : Int_Vector) return Int_Vector is
     (Setunion (Set, Values));

   function Setremove (Set, Values : Int_Vector) return Int_Vector is
     (Setminus (Set, Values));

   function Setinvert (Set, Values : Int_Vector) return Int_Vector is
     (Setdelta (Set, Values));

   procedure Setinsert
     (Set : in out Int_Vector; Values : Int_Vector; Inserted : out Natural)
   is
      Old : constant Natural := Natural (Toset (Set).Length);
   begin
      Set := Setunion (Set, Values);
      Inserted := Natural (Set.Length) - Old;
   end Setinsert;
   procedure Setremove
     (Set : in out Int_Vector; Values : Int_Vector; Removed : out Natural)
   is
      Old : constant Natural := Natural (Toset (Set).Length);
   begin
      Set := Setminus (Set, Values);
      Removed := Old - Natural (Set.Length);
   end Setremove;
   procedure Setinvert
     (Set : in out Int_Vector; Values : Int_Vector; Change : out Integer)
   is
      Old : constant Integer := Integer (Toset (Set).Length);
   begin
      Set := Setdelta (Set, Values);
      Change := Integer (Set.Length) - Old;
   end Setinvert;
   function Setbinop_Big
     (Left : Int_Vector; Right : access constant Int_Vector := null)
      return Int_Vector
   is
      A : constant Int_Vector := Toset (Left);
      B : constant Int_Vector :=
        (if Right = null then A else Toset (Right.all));
      Acc : Int_Vector;
   begin
      for I in A.First_Index .. A.Last_Index loop
         for J in B.First_Index .. B.Last_Index loop
            Acc.Append (Block (A.Element (I), B.Element (J)));
         end loop;
      end loop;
      return Toset (Acc);
   end Setbinop_Big;
   function Set_Is_Disjoint (Left, Right : Int_Vector) return Boolean is
      Known : constant Int_Vector := Toset (Right);
   begin
      for V of Left loop
         if Sorted_Contains (Known, V) then
            return False;
         end if;
      end loop;
      return True;
   end Set_Is_Disjoint;

   function Set_Is_Equal (Left, Right : Int_Vector) return Boolean is
     (Left.Length = Right.Length and then Toset (Left) = Toset (Right));

   function Set_Is_Subset (Left, Right : Int_Vector) return Boolean is
   begin
      if Right.Is_Empty then
         return True;
      end if;
      if Left.Length < Right.Length then
         return False;
      end if;
      declare
         Known : constant Int_Vector := Toset (Left);
      begin
         for V of Right loop
            if not Sorted_Contains (Known, V) then
               return False;
            end if;
         end loop;
      end;
      return True;
   end Set_Is_Subset;

   function Set_Is_Proper_Subset (Left, Right : Int_Vector) return Boolean is
     (Left.Length > Right.Length and then Set_Is_Subset (Left, Right));

   function Set_Is_Superset (Left, Right : Int_Vector) return Boolean is
     (Set_Is_Subset (Left => Right, Right => Left));

   function Set_Is_Proper_Superset (Left, Right : Int_Vector)
     return Boolean is
     (Set_Is_Proper_Subset (Left => Right, Right => Left));

   function Set_Is_Proper_Intersection (Left, Right : Int_Vector)
     return Boolean
   is
      Known : constant Int_Vector := Toset (Left);
      Inter : Natural := 0;
      Smaller : constant Ada.Containers.Count_Type :=
        Ada.Containers.Count_Type'Min (Left.Length, Right.Length);
   begin
      for V of Right loop
         if Sorted_Contains (Known, V) then
            Inter := Inter + 1;
         end if;
      end loop;
      return Inter > 0
        and then Ada.Containers.Count_Type (Inter) < Smaller;
   end Set_Is_Proper_Intersection;

   function Setcontains (Set, Values : Int_Vector) return Boolean is
     (Set_Is_Subset (Set, Values));

   function Setcontainsany (Set, Values : Int_Vector) return Boolean is
      Known : constant Int_Vector := Toset (Set);
   begin
      for V of Values loop
         if Sorted_Contains (Known, V) then
            return True;
         end if;
      end loop;
      return False;
   end Setcontainsany;
end Math_Prime_Util.Vec;
