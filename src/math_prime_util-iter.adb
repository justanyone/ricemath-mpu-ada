with Ada.Containers.Generic_Array_Sort;
with Math_Prime_Util.Count;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

package body Math_Prime_Util.Iter is
   use type Primality.Prime_Result;

   procedure Lastfor (Context : in out Loop_Context) is
   begin
      if not Context.Active then
         raise Constraint_Error with "lastfor called outside a loop";
      end if;
      Context.Stop := True;
   end Lastfor;

   function Prime_Iterator (Start : U64 := 2) return Prime_Cursor is
   begin
      if Start <= 2 then
         return (Pending => (Defined => True, Value => 2));
      else
         return (Pending => Sieve.Next_Prime (Start - 1));
      end if;
   end Prime_Iterator;

   procedure Next
     (Cursor : in out Prime_Cursor; Value : out Int.Optional_U64) is
   begin
      Value := Cursor.Pending;
      if Cursor.Pending.Defined then
         Cursor.Pending := Sieve.Next_Prime (Cursor.Pending.Value);
      end if;
   end Next;

   function Prime_Iterator_Object (Start : U64 := 2) return Prime_Object is
     (Current => Prime_Iterator (Start).Pending);

   function Value (Cursor : Prime_Object) return Int.Optional_U64 is
     (Cursor.Current);
   function Peek (Cursor : Prime_Object) return Int.Optional_U64 is
     (if Cursor.Current.Defined then
         Sieve.Next_Prime (Cursor.Current.Value)
      else (Defined => False));

   procedure Next (Cursor : in out Prime_Object) is
   begin
      Cursor.Current := Peek (Cursor);
   end Next;

   procedure Prev (Cursor : in out Prime_Object) is
   begin
      if not Cursor.Current.Defined or else Cursor.Current.Value > 2 then
         Cursor.Current := Sieve.Prev_Prime
           ((if Cursor.Current.Defined then Cursor.Current.Value
             else U64'Last));
      end if;
   end Prev;

   procedure Rewind (Cursor : in out Prime_Object; Start : U64 := 2) is
   begin
      Cursor.Current := Prime_Iterator (Start).Pending;
   end Rewind;

   procedure Iterate
     (Cursor : in out Prime_Object; Result : out Int.Optional_U64) is
   begin
      Result := Cursor.Current;
      Next (Cursor);
   end Iterate;

   function Tell_I (Cursor : Prime_Object) return Int.Optional_U64 is
     (if Cursor.Current.Defined then
         (Defined => True, Value => Count.Prime_Count (Cursor.Current.Value))
      else (Defined => False));

   function Pred (N : U64) return Boolean is
     (Primality.Is_Prime (N) /= 0);

   function Ith (N : U64) return Int.Optional_U64 is
     (Count.Nth_Prime_Checked (N));

   procedure Seek_To_I (Cursor : in out Prime_Object; N : U64) is
      P : constant Int.Optional_U64 := Ith (N);
   begin
      if N = 0 then
         Rewind (Cursor, 2);
      elsif P.Defined then
         Rewind (Cursor, P.Value);
      else
         Cursor.Current := (Defined => False);
      end if;
   end Seek_To_I;

   procedure Seek_To_Value (Cursor : in out Prime_Object; N : U64) is
   begin
      Rewind (Cursor, N);
   end Seek_To_Value;

   function Value_To_I (N : U64) return Int.Optional_U64 is
     (if Pred (N) then
         (Defined => True, Value => Count.Prime_Count (N))
      else (Defined => False));

   function Value_To_I_Ceil (N : U64) return Int.Optional_U64 is
      P : constant Int.Optional_U64 :=
        (if N <= 2 then (Defined => True, Value => 2)
         else Sieve.Next_Prime (N - 1));
   begin
      if P.Defined then
         return (Defined => True, Value => Count.Prime_Count (P.Value));
      else
         return (Defined => False);
      end if;
   end Value_To_I_Ceil;

   function Value_To_I_Floor (N : U64) return U64 is
     (Count.Prime_Count (N));

   function Value_To_I_Estimate (N : U64) return U64 is
     (Count.Prime_Count_Approx (N));

   function I_Start return U64 is (1);
   function Values_Min return U64 is (2);
   function Values_Max return Int.Optional_U64 is (Defined => False);
   function Oeis_Anum return String is ("A000040");

   procedure Print_Primes
     (Low, High : U64;
      File : Ada.Text_IO.File_Type := Ada.Text_IO.Standard_Output)
   is
      pragma SPARK_Mode (Off);
      package Number_IO is new Ada.Text_IO.Modular_IO (U64);
      procedure Write_Prime (Value : U64; Context : in out Loop_Context)
        with Pre => Context.Active;
      procedure Write_Prime (Value : U64; Context : in out Loop_Context) is
      begin
         pragma Assert (Context.Active);
         Number_IO.Put (File, Value, Width => 0);
         Ada.Text_IO.New_Line (File);
      end Write_Prime;
   begin
      Forprimes (Low, High, Write_Prime'Access);
   end Print_Primes;

   procedure Forprimes
     (Low, High : U64;
      Process : not null access procedure
        (Value : U64; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      Cursor : Prime_Cursor;
      Value : Int.Optional_U64;
   begin
      if Low > High or else High < 2 then
         return;
      end if;
      Cursor := Prime_Iterator (Low);
      loop
         --  Do not compute the successor until after the callback.
         Value := Cursor.Pending;
         exit when not Value.Defined or else Value.Value > High;
         Process (Value.Value, Context);
         exit when Context.Stop or else Value.Value = High;
         Next (Cursor, Value);
      end loop;
   end Forprimes;

   procedure Forprimes
     (High : U64;
      Process : not null access procedure
        (Value : U64; Context : in out Loop_Context)) is
   begin
      Forprimes (2, High, Process);
   end Forprimes;

   procedure Forcomposites
     (Low, High : U64;
      Process : not null access procedure
        (Value : U64; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      Value : U64 := U64'Max (4, Low);
   begin
      if Value > High then
         return;
      end if;
      loop
         if Primality.Is_Prime (Value) = 0 then
            Process (Value, Context);
         end if;
         exit when Context.Stop or else Value = High;
         Value := Value + 1;
      end loop;
   end Forcomposites;

   procedure Forcomposites
     (High : U64;
      Process : not null access procedure
        (Value : U64; Context : in out Loop_Context)) is
   begin
      Forcomposites (4, High, Process);
   end Forcomposites;

   --  factor.c: prho_factor. Deterministic rho splitting, used until the
   --  separate Factor package is available. All products use mulmod.
   function Split (N : U64) return U64
     with Pre => N >= 4,
          Post => Split'Result > 1 and then Split'Result < N
            and then N mod Split'Result = 0;

   function Split (N : U64) return U64 is
      X, Y, D : U64;
      C : U64 := 1;
      function Step (V : U64) return U64;

      function Step (V : U64) return U64 is
      begin
         return Int.Addmod (Int.Mulmod (V, V, N).Value, C, N).Value;
      end Step;
   begin
      if N mod 2 = 0 then
         return 2;
      end if;
      loop
         X := 2;
         Y := 2;
         loop
            X := Step (X);
            Y := Step (Step (Y));
            D := Int.Gcd ((if X >= Y then X - Y else Y - X), N);
            exit when D /= 1;
         end loop;
         if D /= N then
            return D;
         end if;
         C := (if C = N - 1 then 1 else C + 1);
      end loop;
   end Split;

   procedure Forfactored
     (Low, High : U64;
      Process : not null access procedure
        (Value : U64; Factors : Value_Array;
         Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      Value : U64 := U64'Max (1, Low);
      Factors : Value_Array (1 .. 64);
      Count : Natural range 0 .. 64 := 0;
      procedure Factor (N : U64);

      procedure Factor (N : U64) is
         D : U64;
      begin
         if N = 1 then
            return;
         elsif Primality.Is_Prime (N) /= 0 then
            Count := Count + 1;
            Factors (Count) := N;
         else
            D := Split (N);
            Factor (D);
            Factor (N / D);
         end if;
      end Factor;
      Temp : U64;
      J : Positive;
   begin
      if Value > High then
         return;
      end if;
      loop
         Count := 0;
         Factor (Value);
         for I in 2 .. Count loop
            Temp := Factors (I);
            J := I;
            while J > 1 and then Factors (J - 1) > Temp loop
               Factors (J) := Factors (J - 1);
               J := J - 1;
            end loop;
            Factors (J) := Temp;
         end loop;
         Process (Value, Factors (1 .. Count), Context);
         exit when Context.Stop or else Value = High;
         Value := Value + 1;
      end loop;
   end Forfactored;

   procedure Forfactored
     (High : U64;
      Process : not null access procedure
        (Value : U64; Factors : Value_Array;
         Context : in out Loop_Context)) is
   begin
      Forfactored (1, High, Process);
   end Forfactored;

   procedure Partitions
     (N : Natural; Ordered : Boolean;
      Process : not null access procedure
        (Parts : Value_Array; Context : in out Loop_Context);
      Options : Partition_Options := (others => <>));

   procedure Partitions
     (N : Natural; Ordered : Boolean;
      Process : not null access procedure
        (Parts : Value_Array; Context : in out Loop_Context);
      Options : Partition_Options := (others => <>))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      Parts : Value_Array (1 .. Natural'Max (2, N));
      K : Natural := 1;
      X, Y, Step : U64;
      Min_Part : constant Natural := Natural'Max (1, Options.Amin);
      Min_Length : constant Natural := Natural'Max (1, Options.Nmin);
      Max_Length : constant Natural := Natural'Min (N, Options.Nmax);
      Max_Part : constant Natural := Natural'Min (N, Options.Amax);
   begin
      if N = 0 and then Options.Nmin <= 1 then
         Process (Parts (1 .. 0), Context);
      end if;
      if Min_Length > Max_Length or else Min_Part > Max_Part then
         return;
      end if;
      --  PP.pm: _forcompositions, iterative lexical composition traversal.
      Parts (1) := U64 (Min_Part - 1);
      Parts (2) := U64 (N - Min_Part + 1);
      while K /= 0 loop
         X := Parts (K) + 1;
         Y := Parts (K + 1) - 1;
         K := K - 1;
         Step := (if Ordered then 1 else X);
         while Y >= Step loop
            Parts (K + 1) := X;
            X := Step;
            Y := Y - Step;
            K := K + 1;
         end loop;
         Parts (K + 1) := X + Y;
         while K >= Max_Length loop
            Parts (K) := Parts (K) + Parts (K + 1);
            K := K - 1;
         end loop;
         exit when Parts (1) > U64 (Max_Part);
         if K + 1 >= Min_Length and then
           (for all I in 1 .. K + 1 =>
              Parts (I) >= U64 (Min_Part) and then
              Parts (I) <= U64 (Max_Part) and then
              (Options.Prime = Any_Part or else
                 ((Primality.Is_Prime (Parts (I)) /= 0) =
                  (Options.Prime = Prime_Part))))
         then
            Process (Parts (1 .. K + 1), Context);
         end if;
         exit when Context.Stop;
      end loop;
   end Partitions;
   procedure Forpart
     (N : Natural;
      Process : not null access procedure
        (Parts : Value_Array; Context : in out Loop_Context);
      Options : Partition_Options := (others => <>)) is
   begin
      Partitions (N, False, Process, Options);
   end Forpart;
   procedure Forcomp
     (N : Natural;
      Process : not null access procedure
        (Parts : Value_Array; Context : in out Loop_Context);
      Options : Partition_Options := (others => <>)) is
   begin
      Partitions (N, True, Process, Options);
   end Forcomp;
   --  XS.xs: forcomb, lexical subset traversal with one shared context.
   procedure Combinations
     (N, K : Natural; Context : in out Loop_Context;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
     with Pre => K <= N;

   procedure Combinations
     (N, K : Natural; Context : in out Loop_Context;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Values : Value_Array (1 .. K);
      procedure Visit (First, Length : Natural);

      procedure Visit (First, Length : Natural) is
      begin
         if Length = K then
            Process (Values, Context);
         elsif K - Length <= N - First then
            for V in First .. N - (K - Length) loop
               Values (Length + 1) := U64 (V);
               Visit (V + 1, Length + 1);
               exit when Context.Stop;
            end loop;
         end if;
      end Visit;
   begin
      Visit (0, 0);
   end Combinations;

   procedure Forcomb
     (N, K : Natural;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
   begin
      if K <= N then
         Combinations (N, K, Context, Process);
      end if;
   end Forcomb;

   procedure Forcomb
     (N : Natural;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
   begin
      for K in 0 .. N loop
         Combinations (N, K, Context, Process);
         exit when Context.Stop;
      end loop;
   end Forcomb;

   type Multiplicities is array (Positive range <>) of Natural;
   procedure Permutations
     (Keys : Value_Array; Counts : in out Multiplicities;
      N : Natural; Derange : Boolean;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context));

   procedure Permutations
     (Keys : Value_Array; Counts : in out Multiplicities;
      N : Natural; Derange : Boolean;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      Values : Value_Array (1 .. N);
      procedure Visit (Length : Natural);
      procedure Visit (Length : Natural) is
      begin
         if Length = N then
            Process (Values, Context);
         else
            for I in Keys'Range loop
               if Counts (I) > 0 and then
                 (not Derange or else Keys (I) /= U64 (Length))
               then
                  Counts (I) := Counts (I) - 1;
                  Values (Length + 1) := Keys (I);
                  Visit (Length + 1);
                  Counts (I) := Counts (I) + 1;
                  exit when Context.Stop;
               end if;
            end loop;
         end if;
      end Visit;
   begin
      Visit (0);
   end Permutations;
   procedure Forperm
     (N : Natural;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Keys : constant Value_Array := [for I in 1 .. N => U64 (I - 1)];
      Counts : Multiplicities (1 .. N) := [others => 1];
   begin
      Permutations (Keys, Counts, N, False, Process);
   end Forperm;

   procedure Forderange
     (N : Natural;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Keys : constant Value_Array := [for I in 1 .. N => U64 (I - 1)];
      Counts : Multiplicities (1 .. N) := [others => 1];
   begin
      Permutations (Keys, Counts, N, True, Process);
   end Forderange;
   procedure Formultiperm
     (Items : Value_Array;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Keys : Value_Array (1 .. Items'Length) := Items;
      Counts : Multiplicities (Keys'Range) := [others => 0];
      Distinct : Natural := 0;
      --  Perl sorts hash keys as strings, including numeric values.
      function Less (Left, Right : U64) return Boolean is
        (U64'Image (Left) < U64'Image (Right));
      procedure Sort is new Ada.Containers.Generic_Array_Sort
        (Positive, U64, Value_Array, Less);
   begin
      Sort (Keys);
      for I in Keys'Range loop
         if Distinct = 0 or else Keys (I) /= Keys (Distinct) then
            Distinct := Distinct + 1;
            Keys (Distinct) := Keys (I);
         end if;
         Counts (Distinct) := Counts (Distinct) + 1;
      end loop;
      Permutations
        (Keys (1 .. Distinct), Counts, Items'Length, False, Process);
   end Formultiperm;

   procedure Forsetproduct
     (Lists : Value_List_Vectors.Vector;
      Process : not null access procedure
        (Values : Value_Array; Context : in out Loop_Context))
   is
      Snapshot : constant Value_List_Vectors.Vector := Lists;
      Context : Loop_Context := (Active => True, Stop => False);
      Values : Value_Array (1 .. Natural (Snapshot.Length));
      Indices : array (Values'Range) of Positive;
      I : Natural;
   begin
      if Snapshot.Is_Empty or else
        (for some List of Snapshot => List'Length = 0)
      then
         return;
      end if;
      Indices := [for J in Values'Range => Snapshot.Element (J)'First];
      loop
         for J in Values'Range loop
            Values (J) := Snapshot.Element (J) (Indices (J));
         end loop;
         Process (Values, Context);
         exit when Context.Stop;
         I := Values'Last;
         while I > 0 loop
            if Indices (I) < Snapshot.Element (I)'Last then
               Indices (I) := Indices (I) + 1;
               exit;
            end if;
            Indices (I) := Snapshot.Element (I)'First;
            I := I - 1;
         end loop;
         exit when I = 0;
      end loop;
   end Forsetproduct;
end Math_Prime_Util.Iter;
