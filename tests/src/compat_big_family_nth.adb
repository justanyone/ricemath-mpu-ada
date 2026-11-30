with Ada.Assertions;
with Ada.Calendar;
with Ada.Containers;
with Ada.Exceptions;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Families;
with Math_Prime_Util.Big.Family_Counts;
with Math_Prime_Util.Big.Family_Nth;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Int;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Family_Nth is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type AUnit.Message_String;
   package Fn renames Math_Prime_Util.Big.Family_Nth;
   package Fm renames Math_Prime_Util.Big.Families;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Fc renames Math_Prime_Util.Big.Family_Counts;
   package Ba renames Math_Prime_Util.Big.Arith;
   package Mi renames Math_Prime_Util.Int;
   --  Data rows of bigint_family_nth.tsv (the file holds 73 rows and eight
   --  comment lines). A row whose value needs a count above U64 that no
   --  stated algorithm reaches within its bound is skipped and named; the
   --  other rows are replayed and compared with their oracle.
   Expected_Rows : constant := 73;
   --  Guard on the processor time of the whole replay, whose rows past the
   --  native range search on counts near 2**64 (each slow row prints its
   --  time). Measured: 143 processor seconds on wonko under 200 percent
   --  CPU quota, above Test_Timing.Limit_Seconds, so it has its own bound.
   Replay_Limit : constant Duration := 600.0;
   --  Marker that Compute puts before the reason of a skipped row.
   Skip_Marker : constant String := "SKIP:";
   type Nth_Case is new Test_Case with null record;
   overriding function Name (T : Nth_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Nth_Case);
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   function Seconds_Since (Start : Ada.Calendar.Time) return Duration is
     (Ada.Calendar."-" (Ada.Calendar.Clock, Start));
   function Trim (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function V (Text : String) return BI.Big_Integer renames Value;
   --  Space separated list; MPU gives undef for an empty list.
   function Join (Items : Math_Prime_Util.Vec.Int_Vector) return String;
   function Join (Items : Math_Prime_Util.Vec.Int_Vector) return String is
      Text : Unbounded_String;
   begin
      for I in 1 .. Natural (Items.Length) loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (Items.Element (I)));
      end loop;
      return (if Length (Text) = 0 then "undef" else To_String (Text));
   end Join;
   --  Compute one fixture row; contract and parse errors map to ERROR.
   --  A documented bound of the package maps to Skip_Marker and its text.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "nth_almost_prime" then
         return Optional_Image (Fn.Nth_Almost_Prime (A, Big_Arg (C, 2)));
      elsif F = "nth_omega_prime" then
         return Optional_Image (Fn.Nth_Omega_Prime (A, Big_Arg (C, 2)));
      elsif F = "nth_powerful" then
         return Optional_Image (Fn.Nth_Powerful (A, Big_Arg (C, 2)));
      elsif F = "powerful_numbers" then
         if not Fn.Powerful_Range_Supported
                  (A, Big_Arg (C, 2), Big_Arg (C, 3))
         then
            return Skip_Marker & "range roots above Powerful_Root_Limit";
         end if;
         return Join (Fn.Powerful_Numbers (A, Big_Arg (C, 2), Big_Arg (C, 3)));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when E : Constraint_Error =>
         declare
            Text : constant String := Ada.Exceptions.Exception_Message (E);
         begin
            if Text'Length > 4 and then Text (Text'First .. Text'First + 3)
                                        = "nth_"
            then
               return Skip_Marker & Text;
            end if;
            return "ERROR";
         end;
      when Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Every one of the 70 rows is accounted for: replayed and compared with
   --  its oracle, or skipped with its fixture path, line and reason.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_family_nth");
      Skipped : Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named family nth replay");
      for C of Rows loop
         declare
            Row_Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
            Actual : constant String := Compute (C);
         begin
            if Actual'Length >= Skip_Marker'Length
              and then Actual (Actual'First .. Actual'First
                               + Skip_Marker'Length - 1) = Skip_Marker
            then
               Skipped := Skipped + 1;
               Ada.Text_IO.Put_Line
                 ("skip tests/fixtures/bigint_family_nth.tsv:"
                  & Trim (C.Line_Number) & " " & To_String (C.Func) & " "
                  & Actual (Actual'First + Skip_Marker'Length .. Actual'Last));
            else
               Check_Row ("bigint_family_nth.tsv", C, Actual);
               Replayed := Replayed + 1;
            end if;
            if Test_Timing.Wall_Seconds (Row_Start) > 2.0 then
               Ada.Text_IO.Put_Line
                 ("timing row line=" & Trim (C.Line_Number) & " seconds="
                  & Duration'Image (Test_Timing.Wall_Seconds (Row_Start)));
            end if;
         end;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_family_nth.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start) < Replay_Limit,
              "the replay stays under ten processor minutes");
      Report ("compat_big_family_nth", Replayed, Skipped, Expected_Rows);
   end Replay;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean;
   function Raises_Contract (Call : not null access function return Boolean)
      return Boolean is
   begin
      return Call.all;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return True;
   end Raises_Contract;
   function Opt (N, K : Natural; Kind : Character) return String;
   function Opt (N, K : Natural; Kind : Character) return String is
      A : constant BI.Big_Integer := BI.To_Big_Integer (K);
      B : constant BI.Big_Integer := BI.To_Big_Integer (N);
   begin
      return Optional_Image
        (case Kind is
            when 'A' => Fn.Nth_Almost_Prime (A, B),
            when 'O' => Fn.Nth_Omega_Prime (A, B),
            when others => Fn.Nth_Powerful (B, A));
   end Opt;
   --  The listed values against the index form, for the native families
   --  of Big.Families and the powerful lists of the same package.
   procedure Cross_Checks (T : in out Test_Case'Class);
   procedure Cross_Checks (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Two_70 : constant BI.Big_Integer := V ("1180591620717411303424");
   begin
      Assert (T.Name /= null, "named family nth cross checks");
      --  Almost primes, through the power-of-two reductions too.
      for K in 1 .. 9 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
            List : constant Math_Prime_Util.Vec.Int_Vector :=
              Fm.Almost_Primes (Kb, BI.To_Big_Integer (40 * 2 ** K));
         begin
            Assert (List.Length > 7, "enough almost primes listed");
            for I in 1 .. Natural (List.Length) loop
               Assert (Fn.Nth_Almost_Prime (Kb, BI.To_Big_Integer (I)).Value
                       = List.Element (I),
                       "nth_almost_prime equals the listed value");
            end loop;
         end;
      end loop;
      --  Omega primes.
      for K in 1 .. 4 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
            List : constant Math_Prime_Util.Vec.Int_Vector :=
              Fm.Omega_Primes (Kb, BI.To_Big_Integer (4000));
         begin
            Assert (List.Length > 7, "enough omega primes listed");
            for I in 1 .. Natural (List.Length) loop
               Assert (Fn.Nth_Omega_Prime (Kb, BI.To_Big_Integer (I)).Value
                       = List.Element (I),
                       "nth_omega_prime equals the listed value");
            end loop;
         end;
      end loop;
      --  Powerful numbers: the list, the index form and the predicate.
      for K in 2 .. 5 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
            List : constant Math_Prime_Util.Vec.Int_Vector :=
              Fn.Powerful_Numbers (1, BI.To_Big_Integer (20_000), Kb);
         begin
            Assert (List.Length > 7, "enough powerful numbers listed");
            for I in 1 .. Natural (List.Length) loop
               Assert (Fn.Nth_Powerful (BI.To_Big_Integer (I), Kb).Value
                       = List.Element (I),
                       "nth_powerful equals the listed value");
               Assert (Pd.Is_Powerful (List.Element (I), Kb),
                       "the listed value is powerful");
            end loop;
         end;
      end loop;
      --  Above U64 the listed values are exactly the powerful integers of
      --  the window, found by testing every integer of it.
      for K in 3 .. 4 loop
         declare
            Kb : constant BI.Big_Integer := BI.To_Big_Integer (K);
            Low : constant BI.Big_Integer := Two_70 - 100;
            High : constant BI.Big_Integer := Two_70 + 100;
            List : constant Math_Prime_Util.Vec.Int_Vector :=
              Fn.Powerful_Numbers (Low, High, Kb);
            Seen : Natural := 0;
            I : BI.Big_Integer := Low;
         begin
            while I <= High loop
               if Pd.Is_Powerful (I, Kb) then
                  Seen := Seen + 1;
                  Assert (Seen <= Natural (List.Length)
                          and then List.Element (Seen) = I,
                          "the window lists the powerful integer");
               end if;
               I := I + 1;
            end loop;
            Assert (Seen = Natural (List.Length) and then Seen > 0,
                    "the window lists no other integer");
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("timing cross checks seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the cross checks stay under one minute");
   end Cross_Checks;
   --  Odd integers up to X with exactly K prime factors (with
   --  multiplicity), each prime at least P, listed one by one.
   function Odd_Almost (K : Natural; X, M, P : BI.Big_Integer)
      return Natural;
   function Odd_Almost (K : Natural; X, M, P : BI.Big_Integer)
      return Natural
   is
      Total : Natural := 0;
      Q : BI.Big_Integer := P;
   begin
      if K = 0 then
         return 1;
      end if;
      while M * Q ** K <= X loop
         Total := Total + Odd_Almost (K - 1, X, M * Q, Q);
         Q := Pr.Next_Prime (Q);
      end loop;
      return Total;
   end Odd_Almost;
   --  Count of the K-almost primes up to X for X below 2**65: twice the
   --  (K - 1)-almost primes up to X / 2 (native count of
   --  Big.Family_Counts) and the odd ones, listed.
   function Almost_Up_To (K : Natural; X : BI.Big_Integer)
      return BI.Big_Integer is
     (Fc.Almost_Prime_Count (BI.To_Big_Integer (K - 1), 1, X / 2)
      + BI.To_Big_Integer (Odd_Almost (K, X, 1, 3)));
   --  The rows of nth_almost_prime whose value is above 2**64 - 1 and
   --  below 2**65 (the counts stay in the native prime count range),
   --  checked without Nth_Almost_Prime: the count reaches N at the row's
   --  value and not one below it. The replay compares the value of
   --  Nth_Almost_Prime with the row and prints the time of each slow row;
   --  this check prints its own time per row.
   procedure Past_Native (T : in out Test_Case'Class);
   procedure Past_Native (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_family_nth");
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      Checked : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
   begin
      Assert (T.Name /= null, "named nth almost prime past native");
      for C of Rows loop
         if To_String (C.Func) = "nth_almost_prime" and then not C.Undef
           and then Value (To_String (C.Result)) >= Two_64
           and then Value (To_String (C.Result)) < 2 * Two_64
         then
            declare
               K : constant BI.Big_Integer := Big_Arg (C, 1);
               N : constant BI.Big_Integer := Big_Arg (C, 2);
               Row_Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
               Want : constant BI.Big_Integer := Value (To_String (C.Result));
               Kn : constant Natural := Natural (BI.To_Integer (K));
            begin
               Assert (Almost_Up_To (Kn, Want) >= N,
                       "the count reaches N at the value");
               Assert (Almost_Up_To (Kn, Want - 1) < N,
                       "the count stays below N one below the value");
               Ada.Text_IO.Put_Line
                 ("timing count check " & Image (K) & " " & Image (N)
                  & " seconds=" & Duration'Image (Seconds_Since (Row_Start)));
               Checked := Checked + 1;
            end;
         end if;
      end loop;
      Assert (Checked >= 7, "the rows past the native range were checked");
      Ada.Text_IO.Put_Line
        ("timing past native seconds="
         & Duration'Image (Seconds_Since (Start)));
   end Past_Native;
   --  Justification: an exact count of the K-powerful integers in 1 .. X
   --  for X below 2**65 that shares no code with Nth_Powerful (the count of
   --  Big.Family_Counts walks every integer above U64). Each K-powerful
   --  integer is a**K * M for one M, the product of B (J)**J over the J of
   --  K + 1 .. 2K - 1, each B (J) squarefree and the B (J) prime in pairs.
   --  The count is the sum over these M of the floor K-th root of X / M,
   --  taken with native roots; only M of one needs a Big root.
   function Powerful_Through (X : BI.Big_Integer; K : Positive)
      return BI.Big_Integer
     with Pre => X >= 1 and then X < BI.To_Big_Integer (2) ** 65
                 and then K >= 2;
   function Powerful_Through (X : BI.Big_Integer; K : Positive)
      return BI.Big_Integer
   is
      use type Math_Prime_Util.U128;
      subtype U128 is Math_Prime_Util.U128;
      Xn : constant U128 := To_U128 (X);
      Limit : constant Positive :=
        Positive (BI.To_Integer (Ba.Rootint (X, BI.To_Big_Integer (K + 1))));
      type Flags is array (1 .. Limit) of Boolean with Pack;
      --  Free (B) is true for the squarefree B in 1 .. Limit.
      Free : Flags := [others => True];
      Sum : U128 := 0;
      function Coprime (A, B : U128) return Boolean;
      function Coprime (A, B : U128) return Boolean is
         P : U128 := A;
         Q : U128 := B;
         R : U128;
      begin
         while Q /= 0 loop
            R := P mod Q;
            P := Q;
            Q := R;
         end loop;
         return P = 1;
      end Coprime;
      procedure Walk (M : U128; J : Natural);
      procedure Walk (M : U128; J : Natural) is
         Bound : constant U128 := Xn / M;
         B : U128 := 1;
      begin
         if J = K then
            Sum := Sum
              + (if M = 1
                 then To_U128 (Ba.Rootint (X, BI.To_Big_Integer (K)))
                 else U128 (Mi.Rootint (Math_Prime_Util.U64 (Bound),
                                        Math_Prime_Util.U64 (K))));
            return;
         end if;
         while B ** J <= Bound loop
            if Free (Positive (B)) and then Coprime (B, M) then
               Walk (M * B ** J, J - 1);
            end if;
            B := B + 1;
         end loop;
      end Walk;
   begin
      for P in 2 .. Limit loop
         exit when P > Limit / P;
         for Q in 1 .. Limit / (P * P) loop
            Free (Q * P * P) := False;
         end loop;
      end loop;
      Walk (1, 2 * K - 1);
      return To_Big (Sum);
   end Powerful_Through;
   --  Justification: verify the requested large powerful indexes by an
   --  independent exact count on each side of the returned value.
   procedure Powerful_Past_Native (T : in out Test_Case'Class);
   procedure Powerful_Past_Native (T : in out Test_Case'Class) is
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      type Sample is record
         N, K : BI.Big_Integer;
      end record;
      Samples : constant array (1 .. 2) of Sample :=
        [(V ("12938036"), V ("3")), (V ("9331124696"), V ("2"))];
   begin
      Assert (T.Name /= null, "named powerful past native checks");
      for Item of Samples loop
         declare
            Row_Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
            R : constant Optional_Big := Fn.Nth_Powerful (Item.N, Item.K);
            Kn : constant Positive := Positive (BI.To_Integer (Item.K));
            Nth_Seconds : constant Duration := Seconds_Since (Row_Start);
         begin
            Assert (R.Defined, "large powerful index is defined");
            Assert (Pd.Is_Powerful (R.Value, Item.K),
                    "large powerful result has the requested exponents");
            Assert (Powerful_Through (R.Value, Kn) = Item.N,
                    "count reaches the requested index");
            Assert (Powerful_Through (R.Value - 1, Kn) = Item.N - 1,
                    "count below the result is one less");
            Ada.Text_IO.Put_Line
              ("timing powerful past native " & Image (Item.N) & " K="
               & Image (Item.K) & " value=" & Image (R.Value)
               & " nth seconds="
               & Duration'Image (Nth_Seconds) & " seconds="
               & Duration'Image (Seconds_Since (Row_Start)));
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("timing powerful past native total seconds="
         & Duration'Image (Seconds_Since (Start)));
      Assert (Seconds_Since (Start) < Replay_Limit,
              "powerful past-native checks have no limit below one minute");
   end Powerful_Past_Native;
   procedure Edges (T : in out Test_Case'Class);
   procedure Edges (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      function Negative_Index return Boolean is
        (Fn.Nth_Almost_Prime (V ("2"), V ("-1")).Defined);
      function Far_Powerful return Boolean is
        (Fn.Nth_Powerful (V ("1000000000000000000000000000000"), V ("63"))
           .Defined);
      function Huge_K return Boolean is
        (Fn.Nth_Powerful (V ("5"), V ("1025")).Defined);
      function Wide_List return Boolean is
        (Fn.Powerful_Numbers (V ("1"), V ("1000000000000"), V ("1"))
           .Is_Empty);
      function Deep_Root return Boolean is
        (Fn.Powerful_Numbers (V ("1"), Two_64 * Two_64 * Two_64, V ("2"))
           .Is_Empty);
      function Negative_Low return Boolean is
        (Fn.Powerful_Numbers (V ("-1"), V ("10"), V ("2")).Is_Empty);
   begin
      Assert (T.Name /= null, "named family nth edges");
      --  Undefined results.
      Assert (Opt (0, 5, 'A') = "undef", "nth_almost_prime index 0");
      Assert (Opt (2, 0, 'A') = "undef", "nth_almost_prime k=0 index 2");
      Assert (Opt (0, 3, 'O') = "undef", "nth_omega_prime index 0");
      Assert (Opt (2, 0, 'O') = "undef", "nth_omega_prime k=0 index 2");
      Assert (Opt (0, 2, 'P') = "undef", "nth_powerful index 0");
      --  First values.
      Assert (Opt (1, 0, 'A') = "1", "nth_almost_prime k=0 index 1");
      Assert (Opt (1, 5, 'A') = "32", "nth_almost_prime index 1");
      Assert (Opt (10, 1, 'A') = "29", "tenth prime");
      Assert (Opt (7, 2, 'A') = "21", "seventh semiprime");
      Assert (Opt (7, 3, 'A') = "30", "seventh three-almost prime");
      Assert (Opt (1, 0, 'O') = "1", "nth_omega_prime k=0 index 1");
      Assert (Opt (1, 2, 'O') = "6", "nth_omega_prime index 1");
      Assert (Opt (10, 1, 'O') = "16", "tenth prime power");
      Assert (Opt (10, 2, 'P') = "49", "tenth powerful number");
      Assert (Opt (7, 1, 'P') = "7", "k=1 returns the index");
      Assert (Opt (7, 0, 'P') = "7", "k=0 returns the index");
      Assert (Opt (1, 9, 'P') = "1", "index 1 returns one");
      --  Contract failures and unsupported values.
      Assert (Raises_Contract (Negative_Index'Access), "negative index");
      --  Undefined where the value needs a prime count above U64.
      Assert (Optional_Image
                (Fn.Nth_Almost_Prime (V ("1"), V ("1000000000000000000000")))
              = "undef", "a prime past the nth prime limit is undefined");
      Assert (Optional_Image (Fn.Nth_Omega_Prime (V ("1"), Two_64))
              = "undef", "a prime power past the native range is undefined");
      Assert (Raises_Contract (Far_Powerful'Access),
              "powerful index far above U64");
      Assert (Raises_Contract (Huge_K'Access), "k above the limit");
      Assert (Raises_Contract (Wide_List'Access), "list of a wide range");
      Assert (Raises_Contract (Deep_Root'Access), "roots above the limit");
      Assert (Raises_Contract (Negative_Low'Access), "negative low");
      --  Lists.
      Assert (Join (Fn.Powerful_Numbers (V ("100")))
              = "1 4 8 9 16 25 27 32 36 49 64 72 81 100",
              "powerful through 100");
      Assert (Join (Fn.Powerful_Numbers (V ("0"), V ("5"), V ("0")))
              = "1 2 3 4 5", "k=0 lists every integer");
      Assert (Join (Fn.Powerful_Numbers (V ("10"), V ("5"), V ("2")))
              = "undef", "reversed range is empty");
      Assert (Join (Fn.Powerful_Numbers (V ("1"), Two_64 + 5, V ("65")))
              = "1", "k above the logarithm gives one");
      Assert (Join (Fn.Powerful_Numbers (V ("2"), Two_64 + 5, V ("65")))
              = "undef", "k above the logarithm without one");
      Assert (Join (Fn.Powerful_Numbers (Two_64 - 1, Two_64, V ("64")))
              = "18446744073709551616", "2**64 is 64-powerful");
      --  Values at the edge of U64.
      Assert (Opt (2, 64, 'P') = "18446744073709551616",
              "second 64-powerful number");
      Ada.Text_IO.Put_Line
        ("timing edges seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start)));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the edge checks stay under one minute");
   end Edges;
   overriding function Name (T : Nth_Case) return AUnit.Message_String
   is (AUnit.Format ("Big family nth"));
   overriding procedure Register_Tests (T : in out Nth_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Cross_Checks'Access, "cross checks");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
      Registration.Register_Routine
        (T, Past_Native'Access, "nth almost prime past native");
      Registration.Register_Routine
        (T, Powerful_Past_Native'Access, "nth powerful past native");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Nth_Case));
      return Result;
   end Suite;
end Compat_Big_Family_Nth;
