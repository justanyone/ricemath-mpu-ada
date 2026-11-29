with Ada.Assertions;
with Ada.Calendar;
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
   --  The bound only guards against a hang and is no performance claim;
   --  the measured time is printed on every run.
   Time_Limit : constant := 60.0;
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
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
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
      Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_iter.tsv are selected");
      Assert (Almost = 15 and then Divisors = 8 and then Factored = 5
              and then Semi = 5 and then Squarefree = 5
              and then Squarefreeint = 5, "rows per iterator");
      Assert (Seconds < Time_Limit, "the replay stays under one minute");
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
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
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
      Seconds := Ada.Calendar."-" (Ada.Calendar.Clock, Start);
      Ada.Text_IO.Put_Line
        ("timing edges seconds=" & Duration'Image (Seconds));
      Assert (Seconds < Time_Limit, "the edges stay under one minute");
   end Edges;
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
      return Result;
   end Suite;
end Compat_Big_Iter;
