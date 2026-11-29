with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Rational;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Rational is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   package Ra renames Math_Prime_Util.Big.Rational;
   use type Ra.Fraction;
   --  Data rows of bigint_rational.tsv, all replayed, none skipped.
   Expected_Rows : constant := 44;
   --  Data rows of bigint_oneint.tsv for farey_rank, all replayed.
   Farey_Rows : constant := 72;
   type Rational_Case is new Test_Case with null record;
   overriding function Name (T : Rational_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Rational_Case);

   function Image (F : Ra.Fraction) return String is
     (Image (F.Num) & " " & Image (F.Den));

   function Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in 1 .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, " ");
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end Image;

   --  The words of the first argument group, for the list arguments.
   function Terms (C : Fixture_Support.Case_Record) return Int_Vector is
      Result : Int_Vector;
   begin
      for I in 1 .. Positive (C.Args.Length) loop
         Result.Append (Big_Arg (C, I));
      end loop;
      return Result;
   end Terms;

   --  Compute one fixture row; contract and parse errors map to ERROR.
   --  MPU undef (next_farey at or above one) is spelled undef.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
   begin
      if F = "nth_calkin_wilf" then
         return Image (Ra.Nth_Calkin_Wilf (Big_Arg (C, 1)));
      elsif F = "nth_stern_brocot" then
         return Image (Ra.Nth_Stern_Brocot (Big_Arg (C, 1)));
      elsif F = "nth_stern_diatomic" then
         return Image (Ra.Nth_Stern_Diatomic (Big_Arg (C, 1)));
      elsif F = "calkin_wilf_n" then
         return Image (Ra.Calkin_Wilf_N (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "stern_brocot_n" then
         return Image (Ra.Stern_Brocot_N (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "contfrac" then
         return Image (Ra.Contfrac (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "from_contfrac" then
         return Image (Ra.From_Contfrac (Terms (C)));
      elsif F = "convergents" then
         return Image (Ra.Convergents (Terms (C)));
      elsif F = "next_calkin_wilf" then
         return Image (Ra.Next_Calkin_Wilf (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "next_stern_brocot" then
         return Image (Ra.Next_Stern_Brocot (Big_Arg (C, 1), Big_Arg (C, 2)));
      elsif F = "next_farey" then
         declare
            R : constant Ra.Optional_Fraction :=
              Ra.Next_Farey (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3));
         begin
            return (if R.Defined then Image (R.Value) else "undef");
         end;
      elsif F = "farey_rank" then
         return Image
           (Ra.Farey_Rank (Big_Arg (C, 1), Big_Arg (C, 2), Big_Arg (C, 3)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;

   function Gcd (A, B : Natural) return Natural is
     (if B = 0 then A else Gcd (B, A mod B));

   --  No fixture row is skipped: every one of the 44 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_rational");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named rational replay");
      for C of Rows loop
         Check_Row ("bigint_rational.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay rational seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_rational.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_rational", Replayed, Skipped, Expected_Rows);
   end Replay;

   --  All 72 farey_rank rows of bigint_oneint.tsv, none skipped. The
   --  dependent digits unit replays the whole oneint file; this one proves
   --  the function that this row owns.
   procedure Farey (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.For_Function
          (Fixture_Support.Load ("bigint_oneint"), "farey_rank");
      Matched : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named farey rank replay");
      for C of Rows loop
         Check_Row ("bigint_oneint.tsv", C, Compute (C));
         Matched := Matched + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay farey_rank seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("farey_rank oneint rows=" & Natural'Image (Matched));
      Assert (Matched = Farey_Rows, "all 72 farey_rank rows are replayed");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
   end Farey;

   --  Values outside the fixtures: signs, small cases, errors, and the
   --  non-member successor of next_farey against a brute-force search.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      function Vec (A : Int_Vector) return String renames Image;
      function Make (A : String) return Int_Vector is
         Result : Int_Vector;
         First : Positive := A'First;
      begin
         for I in A'Range loop
            if A (I) = ' ' then
               Result.Append (V (A (First .. I - 1)));
               First := I + 1;
            end if;
         end loop;
         Result.Append (V (A (First .. A'Last)));
         return Result;
      end Make;
      Raised : Boolean;
      Empty : constant Int_Vector :=
        Math_Prime_Util.Vec.Int_Vectors.Empty_Vector;
   begin
      Assert (T.Name /= null, "named rational edges");
      --  Continued fractions, both signs and the integer cases.
      Assert (Vec (Ra.Contfrac (V ("7"), V ("1"))) = "7", "integer");
      Assert (Vec (Ra.Contfrac (V ("0"), V ("5"))) = "0", "zero");
      Assert (Vec (Ra.Contfrac (V ("415"), V ("93"))) = "4 2 6 7", "415/93");
      Assert (Vec (Ra.Contfrac (V ("-415"), V ("93"))) = "-5 1 1 6 7",
              "-415/93, second term not one");
      Assert (Vec (Ra.Contfrac (V ("-7"), V ("1"))) = "-7", "-7");
      Assert (Vec (Ra.Contfrac (V ("-3"), V ("7"))) = "-1 1 1 3",
              "-3/7, second term two");
      Assert (Vec (Ra.Contfrac (V ("-5"), V ("3"))) = "-2 3",
              "-5/3, second term one");
      Assert (Vec (Ra.Contfrac (V ("6"), V ("4"))) = "1 2", "unreduced");
      --  Convergents and the last convergent.
      Assert (Vec (Ra.Convergents (Make ("4 2 6 7"))) =
                "4 1 9 2 58 13 415 93", "convergents of 415/93");
      Assert (Image (Ra.From_Contfrac (Make ("4 2 6 7"))) = "415 93",
              "from_contfrac");
      Assert (Image (Ra.From_Contfrac (Make ("-5 1 1 6 7"))) = "-415 93",
              "negative first term");
      Assert (Image (Ra.From_Contfrac (Empty)) = "0 1", "no terms");
      Assert (Ra.Convergents (Empty).Is_Empty, "no convergents");
      --  Tree indices, both directions, at small values.
      Assert (Image (Ra.Nth_Calkin_Wilf (V ("1"))) = "1 1", "cw 1");
      Assert (Image (Ra.Nth_Calkin_Wilf (V ("2"))) = "1 2", "cw 2");
      Assert (Image (Ra.Nth_Calkin_Wilf (V ("3"))) = "2 1", "cw 3");
      Assert (Image (Ra.Nth_Calkin_Wilf (V ("7"))) = "3 1", "cw 7");
      Assert (Image (Ra.Nth_Stern_Brocot (V ("1"))) = "1 1", "sb 1");
      Assert (Image (Ra.Nth_Stern_Brocot (V ("2"))) = "1 2", "sb 2");
      Assert (Image (Ra.Nth_Stern_Brocot (V ("3"))) = "2 1", "sb 3");
      Assert (Image (Ra.Nth_Stern_Brocot (V ("4"))) = "1 3", "sb 4");
      Assert (Image (Ra.Nth_Stern_Brocot (V ("5"))) = "2 3", "sb 5");
      Assert (Image (Ra.Nth_Stern_Diatomic (V ("0"))) = "0", "diatomic 0");
      Assert (Image (Ra.Nth_Stern_Diatomic (V ("1"))) = "1", "diatomic 1");
      Assert (Image (Ra.Nth_Stern_Diatomic (V ("7"))) = "3", "diatomic 7");
      for K in 1 .. 200 loop
         declare
            N : constant BI.Big_Integer := BI.To_Big_Integer (K);
            CW : constant Ra.Fraction := Ra.Nth_Calkin_Wilf (N);
            SB : constant Ra.Fraction := Ra.Nth_Stern_Brocot (N);
         begin
            Assert (Ra.Calkin_Wilf_N (CW.Num, CW.Den) = N, "cw round trip");
            Assert (Ra.Stern_Brocot_N (SB.Num, SB.Den) = N, "sb round trip");
            Assert (Ra.Nth_Stern_Diatomic (N) = CW.Num, "diatomic is cw");
            Assert (Ra.Next_Calkin_Wilf (CW.Num, CW.Den) =
                      Ra.Nth_Calkin_Wilf (N + 1), "next cw");
            Assert (Ra.Next_Stern_Brocot (SB.Num, SB.Den) =
                      Ra.Nth_Stern_Brocot (N + 1), "next sb");
         end;
      end loop;
      Assert (Ra.Calkin_Wilf_N (V ("1"), V ("1")) = 1, "cw index of one");
      Assert (Ra.Stern_Brocot_N (V ("1"), V ("1")) = 1, "sb index of one");
      --  Contract failures: not reduced, not positive, bad order.
      Raised := False;
      begin
         Assert (Ra.Calkin_Wilf_N (V ("2"), V ("4")) > 0, "unreduced");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "unreduced input is a contract failure");
      Raised := False;
      begin
         Assert (Ra.Contfrac (V ("1"), V ("0")).Is_Empty, "zero den");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "zero denominator is a contract failure");
      Raised := False;
      begin
         Assert (Ra.Farey_Rank (V ("0"), V ("1"), V ("2")) > 0, "zero order");
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised, "order zero is a contract failure");
      Raised := False;
      begin
         Assert (Ra.Calkin_Wilf_N (V ("1"), V ("9223372036854775808"))
                   > 0, "too many bits");
      exception
         when Constraint_Error => Raised := True;
      end;
      Assert (Raised, "an index of 2**63 bits raises Constraint_Error");
      --  Next_Farey: undefined at one, reduction, members and non-members
      --  checked against a search over all fractions of the order.
      Assert (not Ra.Next_Farey (V ("5"), V ("3"), V ("3")).Defined,
              "at one");
      Assert (not Ra.Next_Farey (V ("5"), V ("7"), V ("3")).Defined,
              "above one");
      Assert (Image (Ra.Next_Farey (V ("5"), V ("0"), V ("1")).Value) = "1 5",
              "after zero");
      Assert (Image (Ra.Next_Farey (V ("5"), V ("2"), V ("6")).Value) = "2 5",
              "reduced first");
      for Order in 1 .. 12 loop
         for Q in 1 .. 40 loop
            for P in 0 .. Q - 1 loop
               declare
                  Got : constant Ra.Optional_Fraction :=
                    Ra.Next_Farey (BI.To_Big_Integer (Order),
                                   BI.To_Big_Integer (P),
                                   BI.To_Big_Integer (Q));
                  Best_P : Natural := 1;
                  Best_Q : Natural := 1;
               begin
                  --  The smallest fraction of denominator at most Order
                  --  that is above P / Q.
                  for D in 1 .. Order loop
                     for C in 0 .. D loop
                        if C * Q > P * D
                          and then C * Best_Q < Best_P * D
                        then
                           Best_P := C;
                           Best_Q := D;
                        end if;
                     end loop;
                  end loop;
                  Assert (Got.Defined, "defined below one");
                  Assert (Got.Value.Num * BI.To_Big_Integer (Best_Q) =
                            BI.To_Big_Integer (Best_P) * Got.Value.Den,
                          "next_farey" & Order'Image & P'Image & Q'Image);
               end;
            end loop;
         end loop;
      end loop;
      --  Farey_Rank against a count over all fractions, and the exits.
      for Order in 1 .. 9 loop
         for Q in 1 .. 25 loop
            for P in 0 .. Q + 2 loop
               declare
                  Count : Natural := 0;
                  Got : constant BI.Big_Integer :=
                    Ra.Farey_Rank (BI.To_Big_Integer (Order),
                                   BI.To_Big_Integer (P),
                                   BI.To_Big_Integer (Q));
               begin
                  for D in 1 .. Order loop
                     for C in 0 .. D loop
                        --  Count reduced members C / D strictly below P / Q.
                        if C * Q < P * D and then Gcd (C, D) = 1 then
                           Count := Count + 1;
                        end if;
                     end loop;
                  end loop;
                  Assert (Got = BI.To_Big_Integer (Count),
                          "rank" & Order'Image & P'Image & Q'Image);
               end;
            end loop;
         end loop;
      end loop;
   end Edges;

   overriding function Name (T : Rational_Case) return AUnit.Message_String
   is (AUnit.Format ("Big rational"));
   overriding procedure Register_Tests (T : in out Rational_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Farey'Access, "farey rank fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Rational_Case));
      return Result;
   end Suite;
end Compat_Big_Rational;
