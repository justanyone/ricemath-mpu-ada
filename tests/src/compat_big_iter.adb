with Ada.Assertions;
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
with Math_Prime_Util.Int;
with Math_Prime_Util.Iter;
with Math_Prime_Util.Iter.Ranges;
with Test_Timing;
package body Compat_Big_Iter is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package It renames Math_Prime_Util.Big.Iter;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   --  Data rows of bigint_iter.tsv, all replayed, none skipped. A skip would
   --  be reported by fixture, line and reason; no row needs one.
   Expected_Rows : constant := 43;
   type Iter_Case is new Test_Case with null record;
   overriding function Name (T : Iter_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Iter_Case);
   function Factors_Image (F : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in F.First_Index .. F.Last_Index loop
         if I > F.First_Index then
            Append (Text, ',');
         end if;
         Append (Text, Image (F.Element (I)));
      end loop;
      return To_String (Text);
   end Factors_Image;
   --  Run one iterator and spell its callbacks as the fixtures do: values
   --  separated by one blank, "n:p1,p2" for forfactored, and "undef" when
   --  no callback happens. Limit above zero calls Lastfor at that many
   --  callbacks. High_Only selects the overload without a lower bound.
   function Run
     (Func : String; K, Low, High : BI.Big_Integer;
      Limit : Natural := 0; High_Only : Boolean := False) return String
   is
      Text : Unbounded_String;
      Seen : Natural := 0;
      procedure Add (Piece : String; Context : in out It.Loop_Context) is
      begin
         if Seen > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Piece);
         Seen := Seen + 1;
         if Limit /= 0 and then Seen = Limit then
            It.Lastfor (Context);
         end if;
      end Add;
      procedure Plain (V : BI.Big_Integer; Context : in out It.Loop_Context)
      is
      begin
         Add (Image (V), Context);
      end Plain;
      --  The factor list must multiply back to the value.
      procedure Factored
        (V : BI.Big_Integer; F : Int_Vector;
         Context : in out It.Loop_Context) is
      begin
         Ada.Assertions.Assert (Fa.Product (F) = V, "factors multiply back");
         Add (Image (V) & ":" & Factors_Image (F), Context);
      end Factored;
      procedure Squarefree
        (V : BI.Big_Integer; F : Int_Vector;
         Context : in out It.Loop_Context) is
      begin
         Ada.Assertions.Assert
           (Fa.Product (F) = V and then
            (for all I in F.First_Index .. F.Last_Index =>
               (I = F.First_Index or else F.Element (I) > F.Element (I - 1))),
            "square-free factors multiply back and are distinct");
         Add (Image (V), Context);
      end Squarefree;
   begin
      if Func = "forsemiprimes" then
         if High_Only then
            It.Forsemiprimes (High, Plain'Access);
         else
            It.Forsemiprimes (Low, High, Plain'Access);
         end if;
      elsif Func = "foralmostprimes" then
         if High_Only then
            It.Foralmostprimes (K, High, Plain'Access);
         else
            It.Foralmostprimes (K, Low, High, Plain'Access);
         end if;
      elsif Func = "forfactored" then
         if High_Only then
            It.Forfactored (High, Factored'Access);
         else
            It.Forfactored (Low, High, Factored'Access);
         end if;
      elsif Func = "forsquarefree" then
         if High_Only then
            It.Forsquarefree (High, Squarefree'Access);
         else
            It.Forsquarefree (Low, High, Squarefree'Access);
         end if;
      elsif Func = "forsquarefreeint" then
         if High_Only then
            It.Forsquarefreeint (High, Plain'Access);
         else
            It.Forsquarefreeint (Low, High, Plain'Access);
         end if;
      elsif Func = "fordivisors" then
         It.Fordivisors (High, Plain'Access);
      else
         raise Program_Error with "unreplayed function " & Func;
      end if;
      return (if Seen = 0 then "undef" else To_String (Text));
   end Run;
   function V (Text : String) return BI.Big_Integer renames Value;
   --  Bounds for the common case of the range loops.
   function Span
     (Func, Low, High : String; K : String := "0"; Limit : Natural := 0)
      return String is (Run (Func, V (K), V (Low), V (High), Limit));
   function Span_High
     (Func, High : String; K : String := "0") return String is
     (Run (Func, V (K), V ("0"), V (High), High_Only => True));
   --  Compute one fixture row; contract and parse errors map to ERROR.
   --  foralmostprimes passes K first, fordivisors takes a single number.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
   begin
      if F = "fordivisors" then
         return Run (F, V ("0"), V ("0"), Big_Arg (C, 1));
      elsif F = "foralmostprimes" then
         return Run (F, Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3));
      end if;
      return Run (F, V ("0"), Big_Arg (C, 1), Big_Arg (C, 2));
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 43 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_iter");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Almost, Divisors, Factored, Semi, Squarefree, Squarefreeint : Natural
        := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named iterator replay");
      for C of Rows loop
         Check_Row ("bigint_iter.tsv", C, Compute (C));
         Replayed := Replayed + 1;
         declare
            F : constant String := To_String (C.Func);
         begin
            if F = "foralmostprimes" then
               Almost := Almost + 1;
            elsif F = "fordivisors" then
               Divisors := Divisors + 1;
            elsif F = "forfactored" then
               Factored := Factored + 1;
            elsif F = "forsemiprimes" then
               Semi := Semi + 1;
            elsif F = "forsquarefree" then
               Squarefree := Squarefree + 1;
            elsif F = "forsquarefreeint" then
               Squarefreeint := Squarefreeint + 1;
            end if;
         end;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_iter.tsv are selected");
      Assert (Almost = 15 and then Divisors = 8 and then Factored = 5
              and then Semi = 5 and then Squarefree = 5
              and then Squarefreeint = 5, "rows per iterator");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_iter", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  True when the call fails as a contract or parse error.
   function Fails (Func, K, Low, High : String) return Boolean is
   begin
      return Run (Func, V (K), V (Low), V (High)) = "never";
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return True;
   end Fails;
   function Div (N : String) return String is
     (Run ("fordivisors", V ("0"), V ("0"), V (N)));
   function Divs_Limit (N : String; Limit : Natural) return String is
     (Run ("fordivisors", V ("0"), V ("0"), V (N), Limit));
   function Count_Words (Text : String) return Natural is
      Count : Natural := 1;
   begin
      for Ch of Text loop
         if Ch = ' ' then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Count_Words;
   use type Pr.Prime_Result;
   --  Independent oracle: scan the span and keep each N that Keep accepts.
   function Scan
     (Low, High : BI.Big_Integer;
      Keep : not null access function (N : BI.Big_Integer) return Boolean)
      return String
   is
      Text : Unbounded_String;
      N : BI.Big_Integer := Low;
   begin
      while N <= High loop
         if Keep (N) then
            if Length (Text) > 0 then
               Append (Text, ' ');
            end if;
            Append (Text, Image (N));
         end if;
         N := N + 1;
      end loop;
      return (if Length (Text) = 0 then "undef" else To_String (Text));
   end Scan;
   function Has_Two (N : BI.Big_Integer) return Boolean is
     (Natural (Fa.Factor (N).Length) = 2);
   function Has_Three (N : BI.Big_Integer) return Boolean is
     (Natural (Fa.Factor (N).Length) = 3);
   function Is_Prime_Number (N : BI.Big_Integer) return Boolean is
     (Pr.Is_Prime (N) /= 0);
   function Moebius_Nonzero (N : BI.Big_Integer) return Boolean is
     (Fa.Moebius (N) /= 0);
   --  Boundaries, Lastfor, nesting, contract errors, and big spans.
   procedure Edges (T : in out Test_Case'Class) is
      Base : constant BI.Big_Integer := 2 ** 64;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
      Outer : Natural := 0;
      Inner : Natural := 0;
      Ctx : It.Loop_Context;
      Rejected : Boolean := False;
      Prime_Factors : Natural := 0;
      procedure Nest_Inner (X : BI.Big_Integer; C : in out It.Loop_Context) is
      begin
         Assert (X > 0, "inner value");
         Inner := Inner + 1;
         It.Lastfor (C);
      end Nest_Inner;
      --  An inner Lastfor must stop the inner loop only.
      procedure Nest_Outer (X : BI.Big_Integer; C : in out It.Loop_Context) is
      begin
         Assert (X > 0, "outer value");
         Outer := Outer + 1;
         It.Forsemiprimes (V ("1"), V ("30"), Nest_Inner'Access);
         if Outer = 4 then
            It.Lastfor (C);
         end if;
      end Nest_Outer;
      --  Every listed factor of a number above 2**64 is a prime; stop after
      --  four numbers to exercise Lastfor with factor lists.
      Visited : Natural := 0;
      procedure Check_Primes
        (X : BI.Big_Integer; F : Int_Vector;
         C : in out It.Loop_Context) is
      begin
         Assert (Fa.Product (F) = X, "factors multiply back");
         for I in F.First_Index .. F.Last_Index loop
            Assert (Pr.Is_Prime (F.Element (I)) /= 0, "each factor is prime");
            Prime_Factors := Prime_Factors + 1;
         end loop;
         Visited := Visited + 1;
         if Visited = 4 then
            It.Lastfor (C);
         end if;
      end Check_Primes;
   begin
      Assert (T.Name /= null, "named iterator edges");
      --  Semiprimes: both overloads, empty and reversed ranges.
      Assert (Span ("forsemiprimes", "1", "30")
              = "4 6 9 10 14 15 21 22 25 26", "semiprimes to 30");
      Assert (Span_High ("forsemiprimes", "30")
              = "4 6 9 10 14 15 21 22 25 26", "default lower bound");
      Assert (Span ("forsemiprimes", "0", "3") = "undef", "none below 4");
      Assert (Span ("forsemiprimes", "10", "5") = "undef", "reversed");
      Assert (Span ("forsemiprimes", "4", "4") = "4", "single point");
      Assert (Span ("forsemiprimes", "0", "0") = "undef", "zero");
      --  Almost primes: K of zero, one, a bit length edge, both overloads.
      Assert (Span ("foralmostprimes", "1", "30", "0") = "undef", "K = 0");
      Assert (Span ("foralmostprimes", "1", "20", "1")
              = "2 3 5 7 11 13 17 19", "primes");
      Assert (Span ("foralmostprimes", "0", "1", "1") = "undef", "no primes");
      Assert (Span ("foralmostprimes", "1", "60", "3")
              = "8 12 18 20 27 28 30 42 44 45 50 52", "3-almost primes");
      Assert (Span ("foralmostprimes", "1", "40", "4") = "16 24 36 40",
              "4-almost primes");
      Assert (Span ("foralmostprimes", "1", "100", "10") = "undef",
              "K above the bit length");
      Assert (Span ("foralmostprimes", "1", "64", "6") = "64", "2**6");
      Assert (Span ("foralmostprimes", "1", "64", "7") = "undef", "2**7");
      Assert (Span_High ("foralmostprimes", "30", "2")
              = "4 6 9 10 14 15 21 22 25 26", "default bound, K = 2");
      Assert (Span ("foralmostprimes", "1", "0", "2") = "undef", "high zero");
      --  Factored, square-free and square-free integer loops.
      Assert (Span ("forfactored", "0", "6") = "1: 2:2 3:3 4:2,2 5:5 6:2,3",
              "factored from zero");
      Assert (Span_High ("forfactored", "6") = "1: 2:2 3:3 4:2,2 5:5 6:2,3",
              "factored default bound");
      Assert (Span ("forfactored", "9", "3") = "undef", "reversed factored");
      Assert (Span ("forsquarefree", "0", "12") = "1 2 3 5 6 7 10 11",
              "square-free to 12");
      Assert (Span_High ("forsquarefree", "12") = "1 2 3 5 6 7 10 11",
              "square-free default bound");
      Assert (Span ("forsquarefreeint", "0", "12") = "1 2 3 5 6 7 10 11",
              "square-free integers to 12");
      Assert (Span_High ("forsquarefreeint", "12") = "1 2 3 5 6 7 10 11",
              "square-free integers default bound");
      Assert (Span ("forsquarefree", "8", "9") = "undef", "none square-free");
      Assert (Span ("forsquarefreeint", "8", "9") = "undef", "none, int");
      --  Divisors, ascending; zero has none.
      Assert (Div ("0") = "undef", "no divisors of zero");
      Assert (Div ("1") = "1", "divisors of one");
      Assert (Div ("12") = "1 2 3 4 6 12", "divisors of 12");
      --  Lastfor stops after the callback that asked.
      Assert (Span ("forsemiprimes", "1", "100", Limit => 3) = "4 6 9",
              "stop semiprimes");
      Assert (Span ("foralmostprimes", "1", "100", "1", 2) = "2 3",
              "stop primes");
      Assert (Span ("foralmostprimes", "1", "100", "3", 2) = "8 12",
              "stop 3-almost primes");
      Assert (Span ("forfactored", "1", "10", Limit => 1) = "1:",
              "stop factored");
      Assert (Span ("forsquarefree", "1", "10", Limit => 2) = "1 2",
              "stop square-free");
      Assert (Span ("forsquarefreeint", "1", "10", Limit => 2) = "1 2",
              "stop square-free integers");
      Assert (Divs_Limit ("12", 2) = "1 2", "stop divisors");
      begin
         It.Lastfor (Ctx);
      exception
         when Constraint_Error =>
            Rejected := True;
      end;
      Assert (Rejected, "an inactive context is rejected");
      --  Nested loops keep separate contexts.
      Rejected := False;
      It.Fordivisors (V ("12"), Nest_Outer'Access);
      Assert (Outer = 4 and then Inner = 4, "nested Lastfor is separate");
      --  Contract failures and malformed text become errors.
      Assert (Fails ("forsemiprimes", "0", "-1", "10"), "negative low");
      Assert (Fails ("forsquarefree", "0", "1", "-5"), "negative high");
      Assert (Fails ("foralmostprimes", "-1", "1", "10"), "negative K");
      Assert (Fails ("fordivisors", "0", "0", "-12"), "negative divisor arg");
      Assert (Fails ("forfactored", "0", "1", "x"), "malformed text");
      --  Short spans above 2**64, against independent scans.
      Assert (Span ("forsemiprimes", Image (Base), Image (Base + 60))
              = Scan (Base, Base + 60, Has_Two'Access),
              "big semiprimes agree with a factor scan");
      Assert (Span ("foralmostprimes", Image (Base), Image (Base + 200), "1")
              = Scan (Base, Base + 200, Is_Prime_Number'Access),
              "big primes agree with a primality scan");
      Assert (Span ("foralmostprimes", Image (Base), Image (Base + 40), "3")
              = Scan (Base, Base + 40, Has_Three'Access),
              "big 3-almost primes agree with a factor scan");
      Assert (Span ("forsquarefreeint", Image (Base), Image (Base + 40))
              = Scan (Base, Base + 40, Moebius_Nonzero'Access),
              "big square-free integers agree with a Moebius scan");
      Assert (Span ("forsquarefree", Image (Base), Image (Base + 40))
              = Span ("forsquarefreeint", Image (Base), Image (Base + 40)),
              "both square-free loops agree");
      It.Forfactored (Base + 1000, Base + 1010, Check_Primes'Access);
      Assert (Visited = 4 and then Prime_Factors >= 4, "big factored span");
      Assert (Count_Words (Div (Image (Base))) = 65, "divisors of 2**64");
      Assert (Count_Words (Div (Image (Base - 1))) = 128,
              "divisors of 2**64 - 1");
      Assert (Count_Words (Div (Image (2 ** 80))) = 81, "divisors of 2**80");
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing edges seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the edges stay under one minute");
   end Edges;
   --  Prime loops and the prime iterator APIs (MPUADA-BIG-ITER-AND-SETS-2)
   type Prime_Case is new Test_Case with null record;
   overriding function Name (T : Prime_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Prime_Case);
   package Ni renames Math_Prime_Util.Iter;
   package Nr renames Math_Prime_Util.Iter.Ranges;
   function Native_Image (N : Math_Prime_Util.U64) return String is
     (Ada.Strings.Fixed.Trim
        (Math_Prime_Util.U64'Image (N), Ada.Strings.Left));
   --  Which loop Loops runs.
   type Loop_Kind is (Primes, Composites, Odd_Composites);
   --  Run one prime loop over [Low, High]; Limit above zero calls Lastfor
   --  at that many callbacks; High_Only selects the overload without a
   --  lower bound. The result lists the values with one blank between.
   function Loops
     (Kind : Loop_Kind; Low, High : BI.Big_Integer;
      Limit : Natural := 0; High_Only : Boolean := False) return String
   is
      Text : Unbounded_String;
      Seen : Natural := 0;
      procedure Add (X : BI.Big_Integer; Context : in out It.Loop_Context) is
      begin
         if Seen > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (X));
         Seen := Seen + 1;
         if Limit /= 0 and then Seen = Limit then
            It.Lastfor (Context);
         end if;
      end Add;
   begin
      case Kind is
         when Primes =>
            if High_Only then
               It.Forprimes (High, Add'Access);
            else
               It.Forprimes (Low, High, Add'Access);
            end if;
         when Composites =>
            if High_Only then
               It.Forcomposites (High, Add'Access);
            else
               It.Forcomposites (Low, High, Add'Access);
            end if;
         when Odd_Composites =>
            if High_Only then
               It.Foroddcomposites (High, Add'Access);
            else
               It.Foroddcomposites (Low, High, Add'Access);
            end if;
      end case;
      return (if Seen = 0 then "undef" else To_String (Text));
   end Loops;
   function L
     (Kind : Loop_Kind; Low, High : String; Limit : Natural := 0)
      return String is (Loops (Kind, V (Low), V (High), Limit));
   function LH (Kind : Loop_Kind; High : String) return String is
     (Loops (Kind, 0, V (High), High_Only => True));
   --  The native loop over the same small range, as one string.
   function Native_Loop
     (Kind : Loop_Kind; Low, High : Math_Prime_Util.U64) return String
   is
      Text : Unbounded_String;
      Seen : Natural := 0;
      procedure Add
        (X : Math_Prime_Util.U64; Context : in out Ni.Loop_Context)
      is
      begin
         --  A runaway guard; the small native ranges stay far below it.
         if Seen > 100_000 then
            Ni.Lastfor (Context);
         end if;
         if Seen > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Native_Image (X));
         Seen := Seen + 1;
      end Add;
   begin
      case Kind is
         when Primes => Ni.Forprimes (Low, High, Add'Access);
         when Composites => Ni.Forcomposites (Low, High, Add'Access);
         when Odd_Composites => Nr.Foroddcomposites (Low, High, Add'Access);
      end case;
      return (if Seen = 0 then "undef" else To_String (Text));
   end Native_Loop;
   Ten30 : constant BI.Big_Integer := 10 ** 30;
   --  Print the measured time of one test; assert only the loose guard.
   procedure Report (Label : String; Start : Test_Timing.Stopwatch) is
      Seconds : constant Duration :=
        Test_Timing.Wall_Seconds (Start);
   begin
      Ada.Text_IO.Put_Line
        ("timing " & Label & " seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              Label & " stays under one minute");
   end Report;
   --  The 200 primes strictly above 10**30 by repeated Next_Prime.
   function Chain (Count : Positive) return String is
      Text : Unbounded_String;
      P : BI.Big_Integer := Ten30;
   begin
      for I in 1 .. Count loop
         P := Pr.Next_Prime (P);
         if I > 1 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (P));
      end loop;
      return To_String (Text);
   end Chain;
   function Is_Nonprime_Over_One (N : BI.Big_Integer) return Boolean is
     (N > 1 and then Pr.Is_Prime (N) = 0);
   function Is_Odd_Composite (N : BI.Big_Integer) return Boolean is
     (Is_Nonprime_Over_One (N) and then N mod 2 = 1);
   procedure Ignore (X : BI.Big_Integer; C : in out It.Loop_Context) is
   begin
      Assert (X >= 0, "value");
      if X < 0 then
         It.Lastfor (C);
      end if;
   end Ignore;
   --  True when a loop with these bounds fails its precondition.
   function Fails_Loop (Low, High : Integer) return Boolean is
   begin
      It.Forprimes (BI.To_Big_Integer (Low), BI.To_Big_Integer (High),
                    Ignore'Access);
      return False;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return True;
   end Fails_Loop;
   --  Compare a big prime object and a big cursor with the native ones for
   --  small starts, step by step: value, peek, next, prev, rewind, iterate.
   procedure Check_Objects is
      Rejected : Boolean;
      Starts : constant array (1 .. 10) of Natural :=
        [0, 1, 2, 3, 4, 5, 10, 13, 100, 7919];
   begin
      for S in Starts'Range loop
         declare
            Lo : constant Math_Prime_Util.U64 :=
              Math_Prime_Util.U64 (Starts (S));
            Big_Start : constant BI.Big_Integer :=
              BI.To_Big_Integer (Starts (S));
            B : It.Prime_Object := It.Prime_Iterator_Object (Big_Start);
            N : Ni.Prime_Object := Ni.Prime_Iterator_Object (Lo);
            BC : It.Prime_Cursor := It.Prime_Iterator (Big_Start);
            NC : Ni.Prime_Cursor := Ni.Prime_Iterator (Lo);
            NV : Math_Prime_Util.Int.Optional_U64;
            BV : BI.Big_Integer;
            Label : constant String :=
              " at start" & Integer'Image (Starts (S));
         begin
            for Step in 1 .. 14 loop
               Assert (Image (B.Value) = Native_Image (N.Value.Value),
                       "value" & Label);
               Assert (Image (B.Peek) = Native_Image (N.Peek.Value),
                       "peek" & Label);
               Ni.Next (NC, NV);
               It.Next (BC, BV);
               Assert (Image (BV) = Native_Image (NV.Value),
                       "cursor next" & Label);
               if Step mod 4 = 0 then
                  B.Prev;
                  N.Prev;
               else
                  B.Next;
                  N.Next;
               end if;
            end loop;
            B.Rewind (Big_Start);
            N.Rewind (Lo);
            for Step in 1 .. 6 loop
               declare
                  R : BI.Big_Integer;
                  NR : Math_Prime_Util.Int.Optional_U64;
               begin
                  B.Iterate (R);
                  N.Iterate (NR);
                  Assert (Image (R) = Native_Image (NR.Value),
                          "iterate" & Label);
               end;
            end loop;
         end;
      end loop;
      --  Prev stops at two, from two and from three.
      declare
         B : It.Prime_Object := It.Prime_Iterator_Object (2);
      begin
         B.Prev;
         Assert (B.Value = 2, "prev at two stays");
         B.Next;
         Assert (B.Value = 3, "next from two");
         B.Prev;
         Assert (B.Value = 2, "prev from three");
         B.Rewind (3);
         Assert (B.Value = 3, "rewind to a prime");
         B.Rewind (24);
         Assert (B.Value = 29, "rewind to a composite");
         B.Rewind;
         Assert (B.Value = 2, "rewind default");
      end;
      --  Above 2**64 nothing is undefined and nothing narrows.
      declare
         Top : constant BI.Big_Integer := 2 ** 64;
         Below : constant BI.Big_Integer := Pr.Prev_Prime (Top).Value;
         B : It.Prime_Object := It.Prime_Iterator_Object (Top);
         C : It.Prime_Cursor := It.Prime_Iterator (Top);
         V1, V2 : BI.Big_Integer;
      begin
         Assert (B.Value = Pr.Next_Prime (Top - 1), "object at 2**64");
         Assert (B.Value > Top, "value is above 2**64");
         B.Prev;
         Assert (B.Value = Below, "prev goes below 2**64");
         B.Next;
         B.Next;
         Assert (B.Value > Top, "next above 2**64");
         It.Next (C, V1);
         It.Next (C, V2);
         Assert (V1 = Pr.Next_Prime (Top - 1) and then V2 = Pr.Next_Prime (V1),
                 "cursor above 2**64");
      end;
      --  Negative starts violate the precondition.
      Rejected := False;
      declare
         B : It.Prime_Object;
      begin
         B := It.Prime_Iterator_Object (BI.To_Big_Integer (-1));
         Assert (B.Value >= 2, "a negative start is rejected");
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Rejected := True;
      end;
      Assert (Rejected, "negative start");
   end Check_Objects;
   --  Criterion 1: the interfaces, with native comparison on small ranges
   --  and edge cases of the empty and inclusive kinds.
   procedure Interfaces (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Top : constant BI.Big_Integer := 2 ** 64;
   begin
      Assert (T.Name /= null, "named prime loops");
      --  Empty spans must not search for a prime near their lower bound.
      --  This bound deliberately exceeds practical primality searches.
      for Kind in Loop_Kind loop
         Assert (Loops (Kind, 10 ** 1_000, 0) = "undef",
                 "empty enormous range " & Loop_Kind'Image (Kind));
      end loop;
      Assert (L (Primes, "0", "30") = "2 3 5 7 11 13 17 19 23 29",
              "primes to 30");
      Assert (LH (Primes, "30") = "2 3 5 7 11 13 17 19 23 29",
              "primes, default lower bound");
      Assert (L (Primes, "10", "5") = "undef", "reversed primes");
      Assert (L (Primes, "0", "1") = "undef", "no primes to one");
      Assert (L (Primes, "2", "2") = "2", "inclusive two");
      Assert (L (Primes, "13", "13") = "13", "inclusive prime point");
      Assert (L (Primes, "14", "14") = "undef", "composite point");
      Assert (L (Primes, "0", "0") = "undef", "zero");
      Assert (L (Primes, "1", "100", 3) = "2 3 5", "stop primes");
      Assert (L (Composites, "0", "20")
              = "4 6 8 9 10 12 14 15 16 18 20", "composites to 20");
      Assert (LH (Composites, "10") = "4 6 8 9 10", "composites default");
      Assert (L (Composites, "4", "4") = "4", "inclusive four");
      Assert (L (Composites, "0", "3") = "undef", "none below four");
      Assert (L (Composites, "5", "7") = "6", "single gap");
      Assert (L (Composites, "7", "7") = "undef", "prime point");
      Assert (L (Composites, "20", "10") = "undef", "reversed composites");
      Assert (L (Composites, "1", "100", 2) = "4 6", "stop composites");
      Assert (L (Odd_Composites, "0", "40")
              = "9 15 21 25 27 33 35 39", "odd composites to 40");
      Assert (LH (Odd_Composites, "30") = "9 15 21 25 27",
              "odd composites default");
      Assert (L (Odd_Composites, "9", "9") = "9", "inclusive nine");
      Assert (L (Odd_Composites, "0", "8") = "undef", "none below nine");
      Assert (L (Odd_Composites, "10", "14") = "undef", "even start, none");
      Assert (L (Odd_Composites, "10", "15") = "15", "even start");
      Assert (L (Odd_Composites, "16", "16") = "undef", "even point");
      Assert (L (Odd_Composites, "30", "20") = "undef", "reversed odd");
      Assert (L (Odd_Composites, "1", "100", 2) = "9 15", "stop odd");
      --  The same ranges as the native loops, edge starts included.
      for Low in 0 .. 12 loop
         for High in 0 .. 60 loop
            for Kind in Loop_Kind loop
               declare
                  Lo : constant Math_Prime_Util.U64 :=
                    Math_Prime_Util.U64 (Low);
                  Hi : constant Math_Prime_Util.U64 :=
                    Math_Prime_Util.U64 (High);
               begin
                  Assert
                    (Loops (Kind, BI.To_Big_Integer (Low),
                            BI.To_Big_Integer (High))
                     = Native_Loop (Kind, Lo, Hi),
                     "native and big agree for " & Loop_Kind'Image (Kind)
                     & Integer'Image (Low) & Integer'Image (High));
               end;
            end loop;
         end loop;
      end loop;
      Assert (Loops (Composites, 0, 3000) = Native_Loop (Composites, 0, 3000),
              "composites to 3000 as native");
      Assert (Loops (Odd_Composites, 0, 3000)
              = Native_Loop (Odd_Composites, 0, 3000),
              "odd composites to 3000 as native");
      Assert (Loops (Primes, 0, 3000) = Native_Loop (Primes, 0, 3000),
              "primes to 3000 as native");
      --  Values are not narrowed at 2**64: the first primes at and above it
      --  agree with Next_Prime, and a window across it has no gap error.
      declare
         First : constant BI.Big_Integer := Pr.Next_Prime (Top - 1);
         Second : constant BI.Big_Integer := Pr.Next_Prime (First);
      begin
         Assert (First >= Top, "the first prime is not below 2**64");
         Assert (Loops (Primes, Top, Top + 200, 2)
                 = Image (First) & " " & Image (Second), "primes at 2**64");
         Assert (Loops (Primes, Top + 1000, Top, 0) = "undef",
                 "reversed above 2**64");
         Assert (Loops (Composites, Top - 3, Top, 0)
                 = Scan (Top - 3, Top, Is_Nonprime_Over_One'Access),
                 "composites across 2**64 bound");
         Assert (Loops (Odd_Composites, Top - 3, Top + 20, 0)
                 = Scan (Top - 3, Top + 20, Is_Odd_Composite'Access),
                 "odd composites across 2**64");
      end;
      --  A callback may nest loops and each Lastfor stops its own loop.
      declare
         Outer : Natural := 0;
         Inner : Natural := 0;
         procedure Inner_Add
           (X : BI.Big_Integer; C : in out It.Loop_Context) is
         begin
            Assert (X >= 4, "inner composite");
            Inner := Inner + 1;
            It.Lastfor (C);
         end Inner_Add;
         procedure Outer_Add
           (X : BI.Big_Integer; C : in out It.Loop_Context) is
         begin
            Assert (X >= 2, "outer prime");
            Outer := Outer + 1;
            It.Forcomposites (50, Inner_Add'Access);
            if Outer = 5 then
               It.Lastfor (C);
            end if;
         end Outer_Add;
      begin
         It.Forprimes (100, Outer_Add'Access);
         Assert (Outer = 5 and then Inner = 5, "nested Lastfor is separate");
      end;
      --  Negative bounds violate the precondition.
      Assert (Fails_Loop (-1, 10), "negative low");
      Assert (Fails_Loop (1, -10), "negative high");
      Report ("loop interfaces", Start);
   end Interfaces;
   --  Criterion 4: iterator initialization, advancement, and the big
   --  bounds; the fixture replay of the six iterators runs in Big iter.
   procedure Boundaries (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
   begin
      Assert (T.Name /= null, "named prime iterator boundaries");
      Check_Objects;
      Report ("iterator boundaries", Start);
   end Boundaries;
   --  Criterion 2: the first 200 primes above 10**30 from each source.
   procedure First_200 (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Want : constant String := Chain (200);
      Text : Unbounded_String;
      Seen : Natural := 0;
      Object : It.Prime_Object := It.Prime_Iterator_Object (Ten30 + 1);
      Cursor : It.Prime_Cursor := It.Prime_Iterator (Ten30 + 1);
      Got : BI.Big_Integer;
      procedure Join (X : BI.Big_Integer) is
      begin
         if Seen > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (X));
         Seen := Seen + 1;
      end Join;
   begin
      Assert (T.Name /= null, "named first 200 primes");
      Assert (Loops (Primes, Ten30 + 1, Ten30 + 100_000, 200) = Want,
              "Forprimes gives the Next_Prime chain");
      Assert (Count_Words (Want) = 200, "200 primes");
      Assert (Loops (Primes, Ten30, Ten30 + 100_000, 200) = Want,
              "10**30 is not prime, a start at it gives the same chain");
      for I in 1 .. 200 loop
         It.Next (Cursor, Got);
         Join (Got);
      end loop;
      Assert (To_String (Text) = Want, "Prime_Iterator gives the chain");
      Text := Null_Unbounded_String;
      Seen := 0;
      for I in 1 .. 200 loop
         It.Iterate (Object, Got);
         Join (Got);
      end loop;
      Assert (To_String (Text) = Want, "the object gives the chain");
      Text := Null_Unbounded_String;
      Seen := 0;
      Object.Rewind (Ten30 + 1);
      for I in 1 .. 200 loop
         Join (Object.Value);
         Object.Next;
      end loop;
      Assert (To_String (Text) = Want, "Value and Next give the chain");
      Report ("first 200 primes", Start);
   end First_200;
   --  Criterion 3: the composite loops over 10**30 .. 10**30 + 500.
   procedure Window (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Top : constant BI.Big_Integer := Ten30 + 500;
      All_Composites : constant String :=
        Scan (Ten30, Top, Is_Nonprime_Over_One'Access);
      Odd_Only : constant String :=
        Scan (Ten30, Top, Is_Odd_Composite'Access);
   begin
      Assert (T.Name /= null, "named composite window");
      Assert (Loops (Composites, Ten30, Top) = All_Composites,
              "composites of the window");
      Assert (Loops (Odd_Composites, Ten30, Top) = Odd_Only,
              "odd composites of the window");
      Assert (Count_Words (All_Composites) > 400, "most of the window");
      Assert (Count_Words (Odd_Only) > 200, "half of them are odd");
      --  The endpoints are inclusive on both sides.
      Assert (Loops (Composites, Top, Top, 0) = Scan (Top, Top,
                Is_Nonprime_Over_One'Access), "inclusive high end");
      Assert (Loops (Composites, Ten30, Ten30) = Image (Ten30),
              "inclusive low end, 10**30 is composite");
      Assert (Loops (Odd_Composites, Ten30, Ten30) = "undef",
              "10**30 is even");
      Report ("composite window", Start);
   end Window;
   overriding function Name (T : Prime_Case) return AUnit.Message_String
   is (AUnit.Format ("Big prime loops"));
   overriding procedure Register_Tests (T : in out Prime_Case) is
   begin
      Registration.Register_Routine
        (T, Interfaces'Access, "interfaces and edge cases");
      Registration.Register_Routine
        (T, First_200'Access, "first 200 primes above 10**30");
      Registration.Register_Routine
        (T, Window'Access, "composite loops on the big window");
      Registration.Register_Routine
        (T, Boundaries'Access, "prime iterator boundaries");
   end Register_Tests;
   overriding function Name (T : Iter_Case) return AUnit.Message_String
   is (AUnit.Format ("Big iter"));
   overriding procedure Register_Tests (T : in out Iter_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and big spans");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Iter_Case));
      Result.Add_Test (Test_Case_Access'(new Prime_Case));
      return Result;
   end Suite;
end Compat_Big_Iter;
