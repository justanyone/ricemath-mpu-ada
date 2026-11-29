with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Sequences;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Sequences is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Sq renames Math_Prime_Util.Big.Sequences;
   --  Data rows of bigint_sequences.tsv, all replayed, none skipped, so no
   --  row needs a skip comment: 8 consecutive_integer_lcm, 10 fibonacci,
   --  7 floor_sum, 10 frobenius_number, 10 lucas_number, 49 each of lucasu,
   --  lucasuv, lucasv and powersum, 8 pn_primorial, 8 primorial and 6 each
   --  of vecprefixsum, vecprod and vecsum.
   Expected_Rows : constant := 275;
   type Group is record
      Name : Unbounded_String;
      Count : Natural;
   end record;
   type Group_Array is array (Positive range <>) of Group;
   Groups : constant Group_Array :=
     [(To_Unbounded_String ("consecutive_integer_lcm"), 8),
      (To_Unbounded_String ("fibonacci"), 10),
      (To_Unbounded_String ("floor_sum"), 7),
      (To_Unbounded_String ("frobenius_number"), 10),
      (To_Unbounded_String ("lucas_number"), 10),
      (To_Unbounded_String ("lucasu"), 49),
      (To_Unbounded_String ("lucasuv"), 49),
      (To_Unbounded_String ("lucasv"), 49),
      (To_Unbounded_String ("pn_primorial"), 8),
      (To_Unbounded_String ("powersum"), 49),
      (To_Unbounded_String ("primorial"), 8),
      (To_Unbounded_String ("vecprefixsum"), 6),
      (To_Unbounded_String ("vecprod"), 6),
      (To_Unbounded_String ("vecsum"), 6)];
   type Sequences_Case is new Test_Case with null record;
   overriding function Name (T : Sequences_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Sequences_Case);
   --  The arguments of a row as a vector of unbounded integers.
   function Big_Args (C : Fixture_Support.Case_Record) return Int_Vector is
      Result : Int_Vector;
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         Result.Append (Big_Arg (C, I));
      end loop;
      return Result;
   end Big_Args;
   --  Words of an integer vector, or undef for the empty vector (MPU undef).
   function Words_Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in V.First_Index .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, " ");
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end Words_Image;
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   --  Compute one fixture row; contract errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
   begin
      if F = "fibonacci" then
         return Image (Sq.Fibonacci (Big_Arg (C, 1)));
      elsif F = "lucas_number" then
         return Image (Sq.Lucas_Number (Big_Arg (C, 1)));
      elsif F = "lucasu" then
         return Image (Sq.Lucasu (Big_Arg (C, 1), Big_Arg (C, 2),
                                  Big_Arg (C, 3)));
      elsif F = "lucasv" then
         return Image (Sq.Lucasv (Big_Arg (C, 1), Big_Arg (C, 2),
                                  Big_Arg (C, 3)));
      elsif F = "lucasuv" then
         declare
            R : constant Sq.Uv_Pair :=
              Sq.Lucasuv (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3));
         begin
            return Image (R.U) & " " & Image (R.V);
         end;
      elsif F = "primorial" then
         return Image (Sq.Primorial (Big_Arg (C, 1)));
      elsif F = "pn_primorial" then
         return Image (Sq.Pn_Primorial (Big_Arg (C, 1)));
      elsif F = "consecutive_integer_lcm" then
         return Image (Sq.Consecutive_Integer_Lcm (Big_Arg (C, 1)));
      elsif F = "powersum" then
         return Image (Sq.Powersum (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "floor_sum" then
         return Image (Sq.Floor_Sum (Big_Arg (C, 1), Big_Arg (C, 2),
                                     Big_Arg (C, 3), Big_Arg (C, 4)));
      elsif F = "frobenius_number" then
         return Optional_Image (Sq.Frobenius_Number (Big_Args (C)));
      elsif F = "vecsum" then
         return Image (Math_Prime_Util.Vec.Vecsum (Big_Args (C)));
      elsif F = "vecprod" then
         return Image (Math_Prime_Util.Vec.Vecprod (Big_Args (C)));
      elsif F = "vecprefixsum" then
         return Words_Image (Math_Prime_Util.Vec.Vecprefixsum (Big_Args (C)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Number of rows of one function in the fixture.
   function Rows_Of (Rows : Fixture_Support.Case_Vectors.Vector; Func : String)
      return Natural
   is
      Count : Natural := 0;
   begin
      for I in Rows.First_Index .. Rows.Last_Index loop
         if To_String (Rows.Element (I).Func) = Func then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Rows_Of;
   --  No fixture row is skipped: every one of the 275 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_sequences");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named sequences replay");
      for I in Rows.First_Index .. Rows.Last_Index loop
         Check_Row ("bigint_sequences.tsv", Rows.Element (I),
                    Compute (Rows.Element (I)));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_sequences.tsv are selected");
      for G of Groups loop
         Assert (Rows_Of (Rows, To_String (G.Name)) = G.Count,
                 "row count of " & To_String (G.Name));
      end loop;
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_sequences", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  True when the call raises the Pre contract error.
   function Violates (Text : String; Kind : Character) return Boolean is
      One : constant BI.Big_Integer := Value (Text);
   begin
      case Kind is
         when 'f' => return Sq.Fibonacci (One) < 0;
         when 'u' => return Sq.Lucasu (3, 2, One) < 0;
         when 'p' => return Sq.Primorial (One) < 0;
         when others => return Sq.Powersum (5, One) < 0;
      end case;
   exception
      when Ada.Assertions.Assertion_Error =>
         return True;
   end Violates;
   --  Direct sums against the closed forms, and the contracts.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      Sum : BI.Big_Integer;
   begin
      Assert (T.Name /= null, "named sequences edges");
      --  powersum and floor_sum against the defining sums.
      for N in 0 .. 12 loop
         for K in 0 .. 7 loop
            Sum := 0;
            for I in 1 .. N loop
               Sum := Sum + BI.To_Big_Integer (I) ** K;
            end loop;
            Assert (Sq.Powersum (BI.To_Big_Integer (N),
                                 BI.To_Big_Integer (K)) = Sum,
                    "powersum equals the direct sum");
         end loop;
      end loop;
      for N in 0 .. 9 loop
         for M in 1 .. 6 loop
            for A in 0 .. 8 loop
               for B in 0 .. 8 loop
                  Sum := 0;
                  for I in 0 .. N - 1 loop
                     Sum := Sum + BI.To_Big_Integer ((A * I + B) / M);
                  end loop;
                  Assert (Sq.Floor_Sum (BI.To_Big_Integer (N),
                                        BI.To_Big_Integer (M),
                                        BI.To_Big_Integer (A),
                                        BI.To_Big_Integer (B)) = Sum,
                          "floor_sum equals the direct sum");
               end loop;
            end loop;
         end loop;
      end loop;
      --  Lucas laws: U (K + 1) - Q * U (K - 1) = V (K), V (K) of 1, -1.
      for K in 1 .. 40 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
         begin
            Assert (Sq.Lucasu (3, 2, Kb + 1) - 2 * Sq.Lucasu (3, 2, Kb - 1)
                      = Sq.Lucasv (3, 2, Kb), "U and V of 3, 2");
            Assert (Sq.Lucas_Number (Kb)
                      = Sq.Fibonacci (Kb - 1) + Sq.Fibonacci (Kb + 1),
                    "lucas number from the Fibonacci numbers");
         end;
      end loop;
      Assert (Sq.Lucasu (1, 0, V ("340282366920938463463374607431768211456"))
                = 1, "bounded sequence at an index above 128 bits");
      Assert (Sq.Lucasv (1, 1, V ("1000000000000000000000")) =
                Sq.Lucasv (1, 1, V ("1000000000000000000000") mod 6),
              "period six of P = 1, Q = 1");
      --  Primorials and the lcm.
      Assert (Sq.Primorial (V ("30")) = V ("6469693230"), "primorial of 30");
      Assert (Sq.Pn_Primorial (V ("10")) = V ("6469693230"),
              "the first ten primes");
      Assert (Sq.Consecutive_Integer_Lcm (V ("16")) = V ("720720"),
              "lcm of 1 .. 16");
      --  Frobenius numbers.
      declare
         One : Int_Vector;
         Two : Int_Vector;
      begin
         One.Append (1);
         Assert (Sq.Frobenius_Number (One).Value = -1, "element one");
         Two.Append (3);
         Two.Append (5);
         Assert (Sq.Frobenius_Number (Two).Value = 7, "3 and 5");
         Two.Append (0);
         Assert (not Sq.Frobenius_Valid (Two), "zero is not valid");
      end;
      --  Contracts: negative or too large indices.
      Assert (Violates ("-1", 'f'), "negative fibonacci index");
      Assert (Violates ("65537", 'f'), "fibonacci index above the bound");
      Assert (Violates ("65537", 'u'), "lucas index above the bound");
      Assert (Violates ("65537", 'p'), "primorial above the bound");
      Assert (Violates ("257", 'w'), "power above the bound");
   end Edges;
   overriding function Name (T : Sequences_Case) return AUnit.Message_String
   is (AUnit.Format ("Big sequences"));
   overriding procedure Register_Tests (T : in out Sequences_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Sequences_Case));
      return Result;
   end Suite;
end Compat_Big_Sequences;
