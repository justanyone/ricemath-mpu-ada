with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Int;
with Math_Prime_Util.Iter.Ranges;
with Math_Prime_Util.Iter;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

package body Compat_Iter is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Iter;
   use type U64;

   type Iter_Case is new Test_Case with null record;
   overriding function Name (T : Iter_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Iter_Case);

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("iter"), Func);
      A, B : U64;
      Fits : Boolean;
      Got : Unbounded_String;
      Count : Natural;
      Options : Partition_Options;
      procedure Push (Token : String; Context : in out Loop_Context) is
      begin
         if Count > 0 then
            Append (Got, " ");
         end if;
         Append (Got, Token);
         Count := Count + 1;
         if Count = 2000 then
            Lastfor (Context);
         end if;
      end Push;
      procedure Scalar (Value : U64; Context : in out Loop_Context) is
      begin
         Push (Image (Value), Context);
      end Scalar;
      procedure Tuple
        (Values : Value_Array; Context : in out Loop_Context)
      is
         Token : Unbounded_String;
      begin
         for V of Values loop
            if Length (Token) > 0 then
               Append (Token, (if Func = "forpart" or else Func = "forcomp"
                            then "+" else ","));
            end if;
            Append (Token, Image (V));
         end loop;
         Push ((if Values'Length = 0 then "()" else To_String (Token)),
               Context);
      end Tuple;
      procedure Factored
        (Value : U64; Factors : Value_Array;
         Context : in out Loop_Context)
      is
         Token : Unbounded_String := To_Unbounded_String (Image (Value)
                                                          & ":");
      begin
         for I in Factors'Range loop
            if I > Factors'First then
               Append (Token, "*");
            end if;
            Append (Token, Image (Factors (I)));
         end loop;
         Push (To_String (Token), Context);
      end Factored;
   begin
      Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         Got := Null_Unbounded_String;
         Count := 0;
         A := 2;
         Fits := True;
         if not C.Args.Is_Empty then
            Fits := Parse_U64 (To_String (C.Args (1)), A);
         end if;
         B := A;
         Options := (others => <>);
         if Func = "forpart" or else Func = "forcomp" then
            for I in 2 .. Natural (C.Args.Length) loop
               declare
                  Token : constant String := To_String (C.Args (I));
                  Sep : constant Natural :=
                    Ada.Strings.Fixed.Index (Token, "=");
                  V : U64;
               begin
                  if Sep = 0 or else
                    not Parse_U64 (Token (Sep + 1 .. Token'Last), V)
                    or else V > U64 (Natural'Last)
                  then
                     Fits := False;
                  else
                     declare
                        Key : constant String := Token (1 .. Sep - 1);
                     begin
                        if Key = "n" then
                           Options.Nmin := Natural (V);
                           Options.Nmax := Natural (V);
                        elsif Key = "nmin" then
                           Options.Nmin := Natural (V);
                        elsif Key = "nmax" then
                           Options.Nmax := Natural (V);
                        elsif Key = "amin" then
                           Options.Amin := Natural (V);
                        elsif Key = "amax" then
                           Options.Amax := Natural (V);
                        elsif Key = "prime" then
                           Options.Prime :=
                             (if V = 0 then Nonprime_Part else Prime_Part);
                        else
                           raise Constraint_Error with "unknown option";
                        end if;
                     end;
                  end if;
               end;
            end loop;
         elsif Func /= "formultiperm" and then Func /= "forsetproduct"
           and then Natural (C.Args.Length) > 1
         then
            Fits := Parse_U64 (To_String (C.Args (2)), B) and then Fits;
         end if;
         --  Skip unrepresentable ERROR inputs and streams crossing U64.
         if (Func = "prime_iterator" or else
             Func = "prime_iterator_object_iterate")
           and then not C.Error
         then
            declare
               Tokens : constant String := To_String (C.Result);
               Start : Positive := Tokens'First;
               Dummy : U64;
            begin
               for I in Tokens'Range loop
                  if Tokens (I) = ' ' then
                     Fits := Parse_U64 (Tokens (Start .. I - 1), Dummy)
                       and then Fits;
                     Start := I + 1;
                  end if;
               end loop;
               Fits := Parse_U64 (Tokens (Start .. Tokens'Last), Dummy)
                 and then Fits;
            end;
         end if;
         if Func = "formultiperm" or else Func = "forsetproduct" then
            Fits := (for all Arg of C.Args => Arg = "|" or else
                       Parse_U64 (To_String (Arg), B));
         end if;
         --  iter.tsv 468,471/484,488: text multisets/products are not U64.
         --  475,490: Perl reference errors; 372,374,376,378: invalid options.
         --  537,540,543: beyond U64; 546,549,552: invalid typed object starts.
         if Fits and then not C.Error then
            if Func = "forprimes" then
               if Natural (C.Args.Length) = 1 then
                  Forprimes (A, Scalar'Access);
               else
                  Forprimes (A, B, Scalar'Access);
               end if;
            elsif Func = "forcomposites" then
               if Natural (C.Args.Length) = 1 then
                  Forcomposites (A, Scalar'Access);
               else
                  Forcomposites (A, B, Scalar'Access);
               end if;
            elsif Func = "forfactored" then
               if Natural (C.Args.Length) = 1 then
                  Forfactored (A, Factored'Access);
               else
                  Forfactored (A, B, Factored'Access);
               end if;
            elsif Func = "forpart" then
               Forpart (Natural (A), Tuple'Access, Options);
            elsif Func = "forcomp" then
               Forcomp (Natural (A), Tuple'Access, Options);
            elsif Func = "forderange" then
               Forderange (Natural (A), Tuple'Access);
            elsif Func = "formultiperm" or else Func = "forsetproduct" then
               declare
                  Items : Value_Array (1 .. Natural (C.Args.Length)) :=
                    [others => 0];
                  Length : Natural := 0;
                  Lists : Value_List_Vectors.Vector;
               begin
                  for Arg of C.Args loop
                     if Arg = "|" then
                        Lists.Append (Items (1 .. Length));
                        Length := 0;
                     else
                        Length := Length + 1;
                        Items (Length) := U64'Value (To_String (Arg));
                     end if;
                  end loop;
                  if Func = "formultiperm" then
                     Formultiperm (Items (1 .. Length), Tuple'Access);
                  else
                     if not C.Args.Is_Empty then
                        Lists.Append (Items (1 .. Length));
                     end if;
                     Forsetproduct (Lists, Tuple'Access);
                  end if;
               end;
            elsif Func = "forcomb" then
               if Natural (C.Args.Length) = 1 then
                  Forcomb (Natural (A), Tuple'Access);
               else
                  Forcomb (Natural (A), Natural (B), Tuple'Access);
               end if;
            elsif Func = "forperm" then
               Forperm (Natural (A), Tuple'Access);
            elsif Func = "prime_iterator" or else
              Func = "prime_iterator_object_iterate"
            then
               declare
                  Cursor : Prime_Cursor := Prime_Iterator (A);
                  Object : Prime_Object := Prime_Iterator_Object (A);
                  Value : Int.Optional_U64;
               begin
                  for I in 1 .. 50 loop
                     if Func = "prime_iterator" then
                        Next (Cursor, Value);
                     else
                        Iterate (Object, Value);
                     end if;
                     Assert (Value.Defined, "cursor ended");
                     if I > 1 then
                        Append (Got, " ");
                     end if;
                     Append (Got, Image (Value.Value));
                  end loop;
               end;
            end if;
            Assert (Got = C.Result, Func & Positive'Image (C.Line_Number)
               & " got " & To_String (Got));
         end if;
      end loop;
   end Replay;

   --  Given iterator leftover rows, when callbacks or object methods run,
   --  then their scalar aggregate or method result matches the fixture.
   procedure Check_Leftovers (T : in out Test_Case'Class) is
      use Math_Prime_Util.Iter.Ranges;
      Replayed, Skipped, Total : Natural := 0;
      Sum, A, B : U64;
      Tuple_Limit : Natural;
      Got : Unbounded_String;
      Cursor : Prime_Object := Prime_Iterator_Object;
      P : Int.Optional_U64;
      F : Unbounded_String;
      procedure Add (V : U64; Context : in out Loop_Context) is
      begin
         if Sum > U64'Last - V then
            Lastfor (Context);
            raise Constraint_Error with "aggregate overflow";
         end if;
         Sum := Sum + V;
      end Add;
      procedure Scalar (V : U64; Context : in out Loop_Context) is
      begin
         Add ((if F = "forprimes_sum_12345_div_p" then 12345 / V
               else V), Context);
      end Scalar;
      procedure Factored
        (V : U64; Factors : Value_Array; Context : in out Loop_Context) is
      begin
         if F = "forfactored_sum_vecsum" or else
           F = "forsquarefree_sum_vecsum"
         then
            Add (V, Context);
            for X of Factors loop
               Add (X, Context);
            end loop;
         else
            Add (V, Context);
         end if;
      end Factored;
      procedure Tuple (V : Value_Array; Context : in out Loop_Context) is
      begin
         Assert (V'Length <= Tuple_Limit, "tuple length");
         Add (1, Context);
      end Tuple;
      procedure Divisor (V : U64; Context : in out Loop_Context) is
      begin
         Assert (V > 0, "positive divisor");
         Add ((if F = "fordivisors_sum_d_d2" then V + V * V else 1),
              Context);
      end Divisor;
      procedure Prime (V : U64; Context : in out Loop_Context) is
      begin
         Add (0, Context);
         Fordivisors (6486480 * (V - 1), Divisor'Access);
      end Prime;
      procedure Set_Got (V : Int.Optional_U64) is
      begin
         Got := To_Unbounded_String
           ((if V.Defined then Image (V.Value) else "undef"));
      end Set_Got;
   begin
      Assert (T.Name.all'Length > 0, "named test");
      for C of Load ("iter") loop
         F := C.Func;
         declare
            Func : constant String := To_String (F);
            Is_Object : constant Boolean := Func = "prime_iterator_object";
            Is_Pio : constant Boolean :=
              Ada.Strings.Fixed.Index (Func, "pio_") = 1;
            Is_Aggregate : constant Boolean :=
              (Ada.Strings.Fixed.Index (Func, "_sum") > 0 or else
               Ada.Strings.Fixed.Index (Func, "_count") > 0) and then
              Ada.Strings.Fixed.Index (Func, "lastfor_") /= 1;
            Fits : Boolean := True;
         begin
            if Is_Object or else Is_Pio or else Is_Aggregate then
               Total := Total + 1;
               A := 2;
               if not C.Args.Is_Empty then
                  Fits := Parse_U64 (To_String (C.Args (1)), A);
               end if;
               B := A;
               if Natural (C.Args.Length) > 1 then
                  Fits := Parse_U64 (To_String (C.Args (2)), B) and then Fits;
               end if;
               --  Perl_Object_Addresses: iter.tsv 494,497,500,503,506,509,
               --  512,515,518,521,524,527,530,533,536,539,542 (17 rows).
               --  Typed_Start: iter.tsv 545,548,551 (3 ERROR rows): input
               --  text cannot be represented by the U64 constructor.
               --  Bigint_Successor: iter.tsv 561,562 (2 rows).
               --  NumSeq_Not_Exposed: iter.tsv 563..591 (29 rows): the Ada
               --  Prime_Object exposes value/next/prev/peek/iterate/rewind.
               if not Fits or else Is_Object or else
                 (Is_Pio and then C.Line_Number >= 561)
               then
                  Skipped := Skipped + 1;
               else
                  Sum := 0;
                  Tuple_Limit := (if Func = "formultiperm_count" then
                    Natural (C.Args.Length) else Natural (A));
                  Got := Null_Unbounded_String;
                  if Is_Pio then
                     if Func = "pio_next10_value" then
                        for I in 1 .. 10 loop
                           Next (Cursor);
                        end loop;
                        Set_Got (Value (Cursor));
                     elsif Func = "pio_prev_value" then
                        Prev (Cursor);
                        Set_Got (Value (Cursor));
                     elsif Func = "pio_peek" then
                        Set_Got (Peek (Cursor));
                     elsif Func = "pio_iterate_twice" then
                        Iterate (Cursor, P);
                        Set_Got (P);
                        Iterate (Cursor, P);
                        Append (Got, " " & Image (P.Value));
                     else
                        Rewind (Cursor, (if Func = "pio_rewind1" then 1
                                         elsif Func = "pio_rewind0" then 0
                                         else 2));
                        if Func = "pio_rewind_chain" then
                           for I in 1 .. 3 loop
                              Next (Cursor);
                           end loop;
                        end if;
                        Prev (Cursor);
                        Set_Got (Value (Cursor));
                     end if;
                  else
                     if Func = "forprimes_sum_12345_div_p" then
                        Forprimes (A, Scalar'Access);
                     elsif Func = "forprimes_nested_divisors_count" then
                        Forprimes (A, Prime'Access);
                     elsif Func = "forfactored_sum" or else
                       Func = "forfactored_sum_vecsum"
                     then
                        if Natural (C.Args.Length) = 1 then
                           Forfactored (A, Factored'Access);
                        else
                           Forfactored (A, B, Factored'Access);
                        end if;
                     elsif Func = "forsquarefree_sum_vecsum" then
                        Forsquarefree (A, Factored'Access);
                     elsif Func = "forsquarefree_sum" then
                        Forsquarefree (A, B, Factored'Access);
                     elsif Func = "forsquarefreeint_sum" then
                        Forsquarefreeint (A, B, Scalar'Access);
                     elsif Func = "fordivisors_sum_d_d2" then
                        Fordivisors (A, Divisor'Access);
                     elsif Func = "forpart_count" then
                        Forpart (Natural (A), Tuple'Access);
                     elsif Func = "forcomp_count" then
                        Forcomp (Natural (A), Tuple'Access);
                     elsif Func = "forperm_count" then
                        Forperm (Natural (A), Tuple'Access);
                     elsif Func = "forderange_count" then
                        Forderange (Natural (A), Tuple'Access);
                     else
                        declare
                           Items : Value_Array (1 .. Natural (C.Args.Length));
                        begin
                           for I in Items'Range loop
                              Items (I) := U64'Value (To_String (C.Args (I)));
                           end loop;
                           Formultiperm (Items, Tuple'Access);
                        end;
                     end if;
                     Got := To_Unbounded_String (Image (Sum));
                  end if;
                  Assert (Got = C.Result, Func & " row" &
                          Positive'Image (C.Line_Number) & " got " &
                          To_String (Got));
                  Replayed := Replayed + 1;
               end if;
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("replay compat_iter replayed=" & Image (U64 (Replayed)) &
         " skipped=" & Image (U64 (Skipped)));
      Assert (Replayed + Skipped = Total and then Total = 72,
              "iterator leftover accounting");
   end Check_Leftovers;

   procedure Check_Fixtures (T : in out Test_Case'Class) is
   begin
      --  iter.tsv 494,497,500,503,506,509,512,515,518,521,524,527,530,533,
      --  536,539,542: Perl object addresses; numeric companions run below.
      --  545,548,551: invalid typed starts. Other families are out of scope.
      Replay ("forprimes");
      Replay ("forcomposites");
      Replay ("forfactored");
      Replay ("forpart");
      Replay ("forcomb");
      Replay ("forperm");
      Replay ("prime_iterator");
   end Check_Fixtures;

   generic
      Func : String;
   procedure Check_Family (T : in out Test_Case'Class);
   procedure Check_Family (T : in out Test_Case'Class) is
   begin
      Replay (Func);
   end Check_Family;
   procedure Check_Forcomp is new Check_Family ("forcomp");
   procedure Check_Forderange is new Check_Family ("forderange");
   procedure Check_Formultiperm is new Check_Family ("formultiperm");
   procedure Check_Forsetproduct is new Check_Family ("forsetproduct");
   procedure Check_Object (T : in out Test_Case'Class) is
      Cursor : Prime_Object := Prime_Iterator_Object;
      P : Int.Optional_U64;
      procedure Expect (P : Int.Optional_U64; N : U64 := 0) is
      begin
         Assert ((if N = 0 then not P.Defined else
                    P.Defined and then P.Value = N), "object " & Image (N));
      end Expect;
   begin
      --  iter.tsv 554..560: next, prev, peek, iterate and rewind sequence.
      for I in 1 .. 10 loop
         Next (Cursor);
      end loop;
      Expect (Value (Cursor), 31);
      Prev (Cursor);
      Expect (Value (Cursor), 29);
      Expect (Peek (Cursor), 31);
      Expect (Value (Cursor), 29);
      for N of Value_Array'[29, 31] loop
         Iterate (Cursor, P);
         Expect (P, N);
      end loop;
      Rewind (Cursor);
      for I in 1 .. 3 loop
         Next (Cursor);
      end loop;
      Prev (Cursor);
      Expect (Value (Cursor), 5);
      for N in 0 .. 2 loop
         Rewind (Cursor, U64 (N));
         Prev (Cursor);
         Expect (Value (Cursor), 2);
      end loop;
      --  561,562 require bigint successors: assert native exhaustion.
      --  563..591 cover NumSeq methods beyond the six requested operations.
      Rewind (Cursor, 18446744073709551557);
      Expect (Value (Cursor), 18446744073709551557);
      Next (Cursor);
      Expect (Value (Cursor));
      Next (Cursor);
      Expect (Peek (Cursor));
      Prev (Cursor);
      Expect (Value (Cursor), 18446744073709551557);
      Rewind (Cursor, U64'Last);
      Expect (Value (Cursor));
      Replay ("prime_iterator_object_iterate");
   end Check_Object;
   procedure Check_Print (T : in out Test_Case'Class) is
      File : Ada.Text_IO.File_Type;
      Path : constant String := "obj/iter-primes.txt";
      procedure Check (Low, High : U64) is
         Expected : constant Sieve.Prime_Vectors.Vector :=
           Sieve.Primes (Low, High);
      begin
         Ada.Text_IO.Create (File, Ada.Text_IO.Out_File, Path);
         Print_Primes (Low, High, File);
         Ada.Text_IO.Close (File);
         Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
         for I in Expected.First_Index .. Expected.Last_Index loop
            Assert
              (not Ada.Text_IO.End_Of_File (File), "missing printed prime");
            Assert (Ada.Text_IO.Get_Line (File) = Image (Expected.Element (I)),
               "printed prime");
         end loop;
         Assert (Ada.Text_IO.End_Of_File (File), "extra printed prime");
         Ada.Text_IO.Close (File);
      end Check;
   begin
      Check (0, 30);
      Check (31, 31);
      Check (90, 120);
      Check (20, 10);
      Check (0, 1);
   end Check_Print;
   procedure Check_Control (T : in out Test_Case'Class) is
      Rows : constant Case_Vectors.Vector := Load ("iter");
      Got : Unbounded_String;
      Count : Natural;
      Outer_Value : U64;
      Inactive : Loop_Context;
      Raised : Boolean := False;
      Selected : Boolean;
      Lists : Value_List_Vectors.Vector;
      Callback_Error : exception;
      procedure Push (Value : U64) is
      begin
         if Length (Got) > 0 then
            Append (Got, " ");
         end if;
         Append (Got, Image (Value));
      end Push;
      procedure Inner (Value : U64; Context : in out Loop_Context) is
      begin
         if Value mod Outer_Value = 1 then
            Lastfor (Context);
            Push (Value);
         end if;
      end Inner;
      procedure Outer (Value : U64; Context : in out Loop_Context) is
      begin
         Outer_Value := Value;
         Forprimes (1000, Inner'Access);
      end Outer;
      procedure Outer_Composite
        (Value : U64; Context : in out Loop_Context) is
      begin
         Outer_Value := Value;
         Forcomposites (1000, Inner'Access);
      end Outer_Composite;
      procedure Parts (Values : Value_Array; Context : in out Loop_Context) is
      begin
         if Values'Length < 4 then
            Lastfor (Context);
         else
            Count := Count + 1;
         end if;
      end Parts;
      procedure Combination
        (Values : Value_Array; Context : in out Loop_Context)
      is
         Sum : U64 := 0;
      begin
         for V of Values loop
            Sum := Sum + V;
         end loop;
         if Sum > 11 then
            Lastfor (Context);
         else
            Count := Count + 1;
         end if;
      end Combination;
      procedure Permutation
        (Values : Value_Array; Context : in out Loop_Context) is
      begin
         if Values (4) = 5 then
            Lastfor (Context);
         else
            Count := Count + 1;
         end if;
      end Permutation;
      procedure First (Value : U64; Context : in out Loop_Context) is
      begin
         Push (Value);
         Lastfor (Context);
      end First;
      procedure First_Over_100
        (Value : U64; Context : in out Loop_Context) is
      begin
         if Value > 100 then
            Push (Value);
            Lastfor (Context);
         end if;
      end First_Over_100;
      procedure Composite_Over_2000
        (Value : U64; Context : in out Loop_Context) is
      begin
         Got := To_Unbounded_String (Image (Value));
         if Value > 2000 then
            Lastfor (Context);
         end if;
      end Composite_Over_2000;
      procedure Composite_Value
        (Value : U64; Context : in out Loop_Context) is
      begin
         Push (Value);
      end Composite_Value;
      procedure Stop_Outer
        (Value : U64; Context : in out Loop_Context) is
      begin
         if Value >= 7 then
            Lastfor (Context);
         end if;
         Push (Value);
         Forcomposites (Value, Composite_Value'Access);
      end Stop_Outer;
      procedure First_Tuple
        (Values : Value_Array; Context : in out Loop_Context) is
      begin
         Count := Count + 1;
         Lastfor (Context);
      end First_Tuple;
      procedure Fail
        (Values : Value_Array; Context : in out Loop_Context) is
      begin
         raise Callback_Error;
      end Fail;
      procedure Collect
        (Values : Value_Array; Context : in out Loop_Context) is
      begin
         for V of Values loop
            Append (Got, Image (V) & " ");
         end loop;
      end Collect;
      procedure First_Factored
        (Value : U64; Factors : Value_Array;
         Context : in out Loop_Context) is
      begin
         Count := Count + 1;
         Lastfor (Context);
      end First_Factored;
      procedure Fail (Value : U64; Context : in out Loop_Context) is
      begin
         raise Callback_Error;
      end Fail;
      procedure Catch_Inner
        (Value : U64; Context : in out Loop_Context) is
      begin
         begin
            Forprimes (10, Fail'Access);
         exception
            when Callback_Error => null;
         end;
         Count := Count + 1;
         Lastfor (Context);
      end Catch_Inner;
   begin
      for C of Rows loop
         Selected := True;
         Got := Null_Unbounded_String;
         Count := 0;
         if C.Func = "lastfor_forprimes_forprimes" then
            Forprimes (100, Outer'Access);
         elsif C.Func = "lastfor_forprimes_forcomposites" then
            Forprimes (100, Outer_Composite'Access);
         elsif C.Func = "lastfor_nested_ge7" then
            Forprimes (20, Stop_Outer'Access);
         elsif C.Func = "lastfor_forprimes_first_gt_100" then
            Forprimes (1000, First_Over_100'Access);
         elsif C.Func = "lastfor_forcomposites_gt2000" then
            Forcomposites (20000, Composite_Over_2000'Access);
         elsif C.Func = "lastfor_forpart_len4" then
            Forpart (7, Parts'Access);
         elsif C.Func = "lastfor_forcomp_len4" then
            Forcomp (7, Parts'Access);
         elsif C.Func = "lastfor_forderange_pos3_is5" then
            Forderange (7, Permutation'Access);
         elsif C.Func = "lastfor_forcomp_0" then
            Forcomp (0, First_Tuple'Access);
         elsif C.Func = "lastfor_forderange_0" then
            Forderange (0, First_Tuple'Access);
         elsif C.Func = "lastfor_formultiperm_empty" then
            Formultiperm ([1 .. 0 => 0], First_Tuple'Access);
         elsif C.Func = "lastfor_forcomb_sum11" then
            Forcomb (7, 4, Combination'Access);
         elsif C.Func = "lastfor_forperm_pos3_is5" then
            Forperm (7, Permutation'Access);
         elsif C.Func = "lastfor_forpart_0" then
            Forpart (0, First_Tuple'Access);
         elsif C.Func = "lastfor_forcomb_0" then
            Forcomb (0, First_Tuple'Access);
         elsif C.Func = "lastfor_forcomb_3_0" then
            Forcomb (3, 0, First_Tuple'Access);
         elsif C.Func = "lastfor_forperm_0" then
            Forperm (0, First_Tuple'Access);
         elsif C.Func = "lastfor_forfactored_0_3" then
            Forfactored (0, 3, First_Factored'Access);
         elsif C.Func = "lastfor_inner_die_outer_ok" then
            Forprimes (20, Catch_Inner'Access);
         elsif C.Func = "lastfor_outside_loop" or else
           C.Func = "lastfor_after_callback_die"
         then
            if C.Func = "lastfor_after_callback_die" then
               begin
                  Forprimes (10, Fail'Access);
               exception
                  when Callback_Error => null;
               end;
            end if;
            Raised := False;
            begin
               Lastfor (Inactive);
            exception
               when Constraint_Error => Raised := True;
            end;
            Assert (Raised, "inactive context accepted");
            Got := To_Unbounded_String ("ERROR");
         else
            --  Other lastfor rows exercise families outside this task.
            Selected := False;
         end if;
         if Selected then
            if Length (Got) = 0 then
               Got := To_Unbounded_String (Image (U64 (Count)));
            end if;
            Assert
              (Got = C.Result, To_String (C.Func) & " got " & To_String (Got));
         end if;
      end loop;
      --  Boundary intervals never wrap, even when a callback stops early.
      Got := Null_Unbounded_String;
      Forcomposites (U64'Last, U64'Last, First'Access);
      Assert (Got = Image (U64'Last), "last composite");
      declare
         Cursor : Prime_Cursor := Prime_Iterator (18446744073709551557);
         Value : Int.Optional_U64;
      begin
         Next (Cursor, Value);
         Assert (Value.Defined and then Value.Value = 18446744073709551557,
            "largest prime");
         for I in 1 .. 2 loop
            Next (Cursor, Value);
            Assert (not Value.Defined, "cursor wrapped");
         end loop;
      end;
      Count := 0;
      Got := Null_Unbounded_String;
      Formultiperm ([1, 1, 2, 2], First_Tuple'Access);
      Lists.Append (Value_Array'(3 .. 4 => U64'Last));
      Lists.Append (Value_Array'[0, 1]);
      Forsetproduct (Lists, First_Tuple'Access);
      Assert (Count = 2, "new loop lastfor");
      for Kind in 1 .. 4 loop
         Raised := False;
         begin
            case Kind is
               when 1 => Forcomp (4, Fail'Access);
               when 2 => Forderange (4, Fail'Access);
               when 3 => Formultiperm ([1, 2], Fail'Access);
               when 4 => Forsetproduct (Lists, Fail'Access);
            end case;
         exception
            when Callback_Error => Raised := True;
         end;
         Assert (Raised, "callback exception swallowed");
      end loop;
      Formultiperm ([2, 10], Collect'Access);
      Assert (Got = "10 2 2 10 ", "multiset key order");
      Got := Null_Unbounded_String;
      Formultiperm (Value_Array'(4 .. 5 => U64'Last), Collect'Access);
      Assert (Got = Image (U64'Last) & " " & Image (U64'Last) & " ",
         "nonstandard multiset bounds");
      Print_Primes (1, 0);
   end Check_Control;

   procedure Check_Properties (T : in out Test_Case'Class) is
      use type U128;
      use type Primality.Prime_Result;
      Seed : U64 := 16#4954_4552#;
      Expected_N : U64;
      Expected_Length : Natural;
      Count : Natural;
      procedure Factors_Check
        (Value : U64; Factors : Value_Array;
         Context : in out Loop_Context)
      is
         Product : U128 := 1;
      begin
         for I in Factors'Range loop
            Assert (Primality.Is_Prime (Factors (I)) /= 0,
               "prime factor, seed 0x49544552");
            Product := Product * U128 (Factors (I));
            Assert (I = Factors'First or else Factors (I - 1) <= Factors (I),
               "sorted factors, seed 0x49544552");
         end loop;
         Assert (Product = U128 (Value), "factor product, seed 0x49544552");
         Count := Count + 1;
      end Factors_Check;
      procedure Partition_Check
        (Values : Value_Array; Context : in out Loop_Context)
      is
         Sum : U64 := 0;
      begin
         for I in Values'Range loop
            Sum := Sum + Values (I);
            Assert (Values (I) > 0 and then
               (I = Values'First or else Values (I - 1) <= Values (I)),
               "ordered partition, seed 0x49544552");
         end loop;
         Assert (Sum = Expected_N, "partition sum");
         Count := Count + 1;
      end Partition_Check;
      procedure Combination_Check
        (Values : Value_Array; Context : in out Loop_Context) is
      begin
         Assert (Values'Length = Expected_Length, "combination length");
         for I in Values'Range loop
            Assert (Values (I) < Expected_N and then
               (I = Values'First or else Values (I - 1) < Values (I)),
               "combination order, seed 0x49544552");
         end loop;
         Count := Count + 1;
      end Combination_Check;
      procedure No_Value (Value : U64; Context : in out Loop_Context) is
      begin
         Count := Count + 1;
      end No_Value;
   begin
      for I in 1 .. 32 loop
         Seed := Seed * 6364136223846793005 + 1;
         Expected_N := Seed mod 100000 + 1;
         Count := 0;
         Forfactored (Expected_N, Expected_N, Factors_Check'Access);
         Assert (Count = 1, "single factored value");
      end loop;
      for N in 0 .. 12 loop
         Expected_N := U64 (N);
         Count := 0;
         Forpart (N, Partition_Check'Access);
         Assert (Count > 0, "missing partitions");
         for K in 0 .. N loop
            Expected_Length := K;
            Count := 0;
            Forcomb (N, K, Combination_Check'Access);
            Assert (Count > 0, "missing combinations");
         end loop;
      end loop;
      Count := 0;
      Forprimes (0, No_Value'Access);
      Forprimes (U64'Last, 0, No_Value'Access);
      Forcomposites (3, No_Value'Access);
      Forcomposites (U64'Last, 0, No_Value'Access);
      Forfactored (0, Factors_Check'Access);
      Forfactored (2, 1, Factors_Check'Access);
      Assert (Count = 0, "empty ranges visited");
   end Check_Properties;

   overriding function Name (T : Iter_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_Iter"));

   overriding procedure Register_Tests (T : in out Iter_Case) is
   begin
      Registration.Register_Routine (T, Check_Leftovers'Access, "leftovers");
      Registration.Register_Routine (T, Check_Fixtures'Access, "fixtures");
      Registration.Register_Routine (T, Check_Forcomp'Access, "forcomp");
      Registration.Register_Routine
        (T, Check_Forderange'Access, "forderange");
      Registration.Register_Routine
        (T, Check_Formultiperm'Access, "formultiperm");
      Registration.Register_Routine
        (T, Check_Forsetproduct'Access, "forsetproduct");
      Registration.Register_Routine (T, Check_Object'Access, "object");
      Registration.Register_Routine (T, Check_Print'Access, "print_primes");
      Registration.Register_Routine (T, Check_Control'Access, "control");
      Registration.Register_Routine
        (T, Check_Properties'Access, "properties");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (new Iter_Case);
      return Result;
   end Suite;
end Compat_Iter;
