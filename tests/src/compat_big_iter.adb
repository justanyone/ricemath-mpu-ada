with Ada.Assertions;
with Ada.Calendar;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Iter;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Vec;
package body Compat_Big_Iter is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package It renames Math_Prime_Util.Big.Iter;
   package Pr renames Math_Prime_Util.Big.Primality;
   use type Pr.Prime_Result;
   --  Data rows of bigint_iter.tsv, all replayed, none skipped.
   Expected_Rows : constant := 43;
   --  The bound only guards against a hang and is no performance claim;
   --  the measured time is printed on every run.
   Time_Limit : constant := 60.0;
   type Iter_Case is new Test_Case with null record;
   overriding function Name (T : Iter_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Iter_Case);
   function Img (N : Integer) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function Seconds_Since (Start : Ada.Calendar.Time) return Duration is
     (Ada.Calendar."-" (Ada.Calendar.Clock, Start));
   function Big (N : Integer) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   function Words (Items : Math_Prime_Util.Vec.Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in 1 .. Natural (Items.Length) loop
         if Length (Text) > 0 then
            Append (Text, ',');
         end if;
         Append (Text, Image (Items.Element (I)));
      end loop;
      return To_String (Text);
   end Words;
   --  The visited values of one loop as words, in visit order. A Limit
   --  above zero ends the loop with Lastfor once that many were seen.
   type Collector is record
      Text : Unbounded_String;
      Count : Natural := 0;
      Limit : Natural := 0;
   end record;
   procedure Push
     (C : in out Collector; Word : String; Context : in out It.Loop_Context) is
   begin
      if C.Count > 0 then
         Append (C.Text, ' ');
      end if;
      Append (C.Text, Word);
      C.Count := C.Count + 1;
      if C.Limit > 0 and then C.Count >= C.Limit then
         It.Lastfor (Context);
      end if;
   end Push;
   --  Run the loop of one fixture row; the result is the visited words,
   --  undef when none. Constraint and assertion failures map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      Got : Collector;
      procedure Value
        (V : BI.Big_Integer; Context : in out It.Loop_Context) is
      begin
         Push (Got, Image (V), Context);
      end Value;
      procedure Value_Only
        (V : BI.Big_Integer; Factors : Math_Prime_Util.Vec.Int_Vector;
         Context : in out It.Loop_Context) is
      begin
         --  The oracle callback of forsquarefree records the value only.
         Assert (Math_Prime_Util.Big.Factor.Product (Factors) = V,
                 "the factors multiply back");
         Push (Got, Image (V), Context);
      end Value_Only;
      procedure Factored
        (V : BI.Big_Integer; Factors : Math_Prime_Util.Vec.Int_Vector;
         Context : in out It.Loop_Context) is
      begin
         Push (Got, Image (V) & ":" & Words (Factors), Context);
      end Factored;
   begin
      if F = "forsemiprimes" then
         It.Forsemiprimes (Big_Arg (C, 1), Big_Arg (C, 2), Value'Access);
      elsif F = "forsquarefreeint" then
         It.Forsquarefreeint (Big_Arg (C, 1), Big_Arg (C, 2), Value'Access);
      elsif F = "forsquarefree" then
         It.Forsquarefree
           (Big_Arg (C, 1), Big_Arg (C, 2), Value_Only'Access);
      elsif F = "forfactored" then
         It.Forfactored (Big_Arg (C, 1), Big_Arg (C, 2), Factored'Access);
      elsif F = "foralmostprimes" then
         It.Foralmostprimes
           (Natural (BI.To_Integer (Big_Arg (C, 1))), Big_Arg (C, 2),
            Big_Arg (C, 3), Value'Access);
      elsif F = "fordivisors" then
         It.Fordivisors (Big_Arg (C, 1), Value'Access);
      else
         raise Program_Error with "unreplayed function " & F;
      end if;
      return (if Got.Count = 0 then "undef" else To_String (Got.Text));
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Every one of the 43 rows is replayed and compared with the oracle;
   --  a row that cannot be replayed would be named and counted.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_iter");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named iter replay");
      for C of Rows loop
         Check_Row ("bigint_iter.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Seconds_Since (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_iter.tsv are selected");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
      Report ("compat_big_iter", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  Hand-made tests of the big prime loops: the first 200 primes above
   --  10**30, the composites of a window 500 wide, and the cursor. Each
   --  result is compared with a test of every integer of the range.
   procedure Loops (T : in out Test_Case'Class) is
      Base : constant BI.Big_Integer := 10 ** 30;
      Primes : Collector := (Limit => 200, others => <>);
      Window : Collector;
      Brute_Primes : Unbounded_String;
      Brute_Composites : Unbounded_String;
      Seen_Primes : Natural := 0;
      Last_Prime : BI.Big_Integer := Base;
      Cursor : It.Prime_Cursor := It.Prime_Iterator (Base);
      Cursor_Words : Unbounded_String;
      Item : BI.Big_Integer;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      procedure Prime (V : BI.Big_Integer; Context : in out It.Loop_Context)
      is
      begin
         Push (Primes, Image (V), Context);
      end Prime;
      procedure Composite
        (V : BI.Big_Integer; Context : in out It.Loop_Context) is
      begin
         Push (Window, Image (V), Context);
      end Composite;
      procedure Add (Text : in out Unbounded_String; Word : String) is
      begin
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Word);
      end Add;
   begin
      Assert (T.Name /= null, "named iter loops");
      --  The first 200 primes above 10**30 (the loop stops itself).
      It.Forprimes (Base, Base * 2, Prime'Access);
      Assert (Primes.Count = 200, "the loop stops after 200 primes");
      --  Brute force over every integer up to the 200th prime.
      declare
         N : BI.Big_Integer := Base;
      begin
         while Seen_Primes < 200 loop
            if Pr.Is_Prime (N) /= 0 then
               Add (Brute_Primes, Image (N));
               Seen_Primes := Seen_Primes + 1;
               Last_Prime := N;
            end if;
            N := N + 1;
         end loop;
      end;
      Assert (To_String (Primes.Text) = To_String (Brute_Primes),
              "the first 200 primes above 10**30");
      Ada.Text_IO.Put_Line
        ("loops 200th prime above 10**30 offset=" & Image (Last_Prime - Base));
      --  The prime cursor gives the same primes, one at a time.
      for I in 1 .. 200 loop
         It.Next (Cursor, Item);
         Add (Cursor_Words, Image (Item));
      end loop;
      Assert (To_String (Cursor_Words) = To_String (Brute_Primes),
              "the cursor walks the same primes");
      --  Composites of a window 500 wide: every integer that is not prime.
      It.Forcomposites (Base, Base + 499, Composite'Access);
      for I in 0 .. 499 loop
         if Pr.Is_Prime (Base + Big (I)) = 0 then
            Add (Brute_Composites, Image (Base + Big (I)));
         end if;
      end loop;
      Assert (To_String (Window.Text) = To_String (Brute_Composites),
              "the composites of the 500-wide window");
      Assert (Window.Count < 500 and then Window.Count > 400,
              "the window holds primes and composites");
      Ada.Text_IO.Put_Line
        ("loops window composites=" & Img (Window.Count));
      --  Small ranges, reversed bounds and the default lower bounds.
      declare
         Small : Collector;
         procedure Collect
           (V : BI.Big_Integer; Context : in out It.Loop_Context) is
         begin
            Push (Small, Image (V), Context);
         end Collect;
      begin
         It.Forprimes (Big (30), Collect'Access);
         Assert (To_String (Small.Text) = "2 3 5 7 11 13 17 19 23 29",
                 "primes through 30");
         Small := (others => <>);
         It.Forcomposites (Big (30), Collect'Access);
         Assert (To_String (Small.Text) =
                   "4 6 8 9 10 12 14 15 16 18 20 21 22 24 25 26 27 28 30",
                 "composites through 30");
         Small := (others => <>);
         It.Forprimes (Big (10), Big (3), Collect'Access);
         It.Forcomposites (Big (10), Big (3), Collect'Access);
         Assert (Small.Count = 0, "reversed bounds give no callbacks");
         It.Forprimes (Big (0), Big (1), Collect'Access);
         Assert (Small.Count = 0, "no primes in 0 .. 1");
         It.Forprimes (Big (2), Big (2), Collect'Access);
         Assert (To_String (Small.Text) = "2", "the prime two alone");
         Small := (others => <>);
         It.Forcomposites (Big (0), Big (5), Collect'Access);
         Assert (To_String (Small.Text) = "4", "composites start at four");
         Small := (others => <>);
         It.Foralmostprimes (3, Big (30), Collect'Access);
         Assert (To_String (Small.Text) = "8 12 18 20 27 28 30",
                 "3-almost-primes through 30");
         Small := (others => <>);
         It.Foralmostprimes (0, Big (30), Collect'Access);
         It.Foralmostprimes (6, Big (30), Collect'Access);
         Assert (Small.Count = 0, "k of zero or beyond log2 gives none");
         It.Forsemiprimes (Big (20), Collect'Access);
         Assert (To_String (Small.Text) = "4 6 9 10 14 15", "semiprimes");
         Small := (others => <>);
         It.Forsquarefreeint (Big (12), Collect'Access);
         Assert (To_String (Small.Text) = "1 2 3 5 6 7 10 11",
                 "square-free through 12");
         Small := (others => <>);
         It.Fordivisors (Big (12), Collect'Access);
         Assert (To_String (Small.Text) = "1 2 3 4 6 12", "divisors of 12");
         Small := (others => <>);
         It.Fordivisors (Big (0), Collect'Access);
         Assert (Small.Count = 0, "zero has no divisors");
      end;
      --  Lastfor outside a loop is an error; a loop may be left early.
      declare
         Idle : It.Loop_Context;
         Raised : Boolean := False;
      begin
         begin
            It.Lastfor (Idle);
         exception
            when Constraint_Error =>
               Raised := True;
         end;
         Assert (Raised, "lastfor outside a loop raises");
      end;
      declare
         Early : Collector := (Limit => 3, others => <>);
         procedure Collect
           (V : BI.Big_Integer; Context : in out It.Loop_Context) is
         begin
            Push (Early, Image (V), Context);
         end Collect;
      begin
         It.Fordivisors (Big (720), Collect'Access);
         Assert (To_String (Early.Text) = "1 2 3", "lastfor leaves the loop");
      end;
      Ada.Text_IO.Put_Line
        ("timing loops seconds=" & Duration'Image (Seconds_Since (Start)));
      Assert (Seconds_Since (Start) < Time_Limit,
              "the loops stay under one minute");
   end Loops;
   overriding function Name (T : Iter_Case) return AUnit.Message_String
   is (AUnit.Format ("Big iter"));
   overriding procedure Register_Tests (T : in out Iter_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Loops'Access, "prime loops");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Iter_Case));
      return Result;
   end Suite;
end Compat_Big_Iter;
