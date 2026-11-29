with Ada.Assertions;
with Test_Timing;
with Ada.Text_IO;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Arith;
with Math_Prime_Util.Arith.Totients;
with Math_Prime_Util.Combinat;

package body Compat_Arith is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Arith;
   use type U64;
   use type I128;
   use type AUnit.Message_String;

   type Arith_Case is new Test_Case with null record;
   type Arith_Case_Access is access all Arith_Case;
   overriding function Name (T : Arith_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Arith_Case);

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));

   --  The fixture arguments of one row, space-joined, for messages.
   function Args_Image (C : Case_Record) return String is
      Result : Unbounded_String;
   begin
      for I in 1 .. Natural (C.Args.Length) loop
         if I > 1 then
            Append (Result, " ");
         end if;
         Append (Result, C.Args.Element (I));
      end loop;
      return To_String (Result);
   end Args_Image;

   --  Large rows (moebius.c mertens and the inverse_sigma0.c signature
   --  paths) print their measured time. The design budget is a few
   --  seconds per call; the assertion is a limit on the processor time
   --  of the test process (AGENTS.md test practice 8).
   procedure Report_Time (Label : String; Watch : Test_Timing.Stopwatch) is
      Processor : constant Duration := Test_Timing.Processor_Seconds (Watch);
   begin
      Ada.Text_IO.Put_Line
        ("timing compat_arith " & Label & " seconds=" &
         Ada.Strings.Fixed.Trim
           (Duration'Image (Test_Timing.Wall_Seconds (Watch)),
            Ada.Strings.Both)
         & " processor seconds="
         & Ada.Strings.Fixed.Trim
             (Duration'Image (Processor), Ada.Strings.Both));
      Assert (Processor < Test_Timing.Limit_Seconds,
              "time budget " & Label & Duration'Image (Processor));
   end Report_Time;

   procedure Replay_Inverse (Func : String) is
      Rows : constant Case_Vectors.Vector :=
        For_Function (Load ("arith"), Func);
   begin
      Assert (not Rows.Is_Empty, "missing " & Func);
      for C of Rows loop
         declare
            K, Low, High : U64 := 0;
            Actual : Unbounded_String;
            Started : Test_Timing.Stopwatch;
         begin
            Assert (Parse_U64 (To_String (C.Args (1)), K), "parse k");
            if Natural (C.Args.Length) = 2 then
               Assert
                 (Parse_U64 (To_String (C.Args (2)), High), "parse high");
            else
               Assert
                 (Parse_U64 (To_String (C.Args (2)), Low), "parse low");
               Assert
                 (Parse_U64 (To_String (C.Args (3)), High), "parse high");
            end if;
            Started := Test_Timing.Start_Watch;
            if Func = "inverse_sigma0_count" then
               Actual := To_Unbounded_String
                 (Image
                    ((if Natural (C.Args.Length) = 2 then
                        Inverse_Sigma0_Count (K, High)
                      else
                        Inverse_Sigma0_Count (K, Low, High))));
            else
               declare
                  Values : constant U64_Vectors.Vector :=
                    (if Natural (C.Args.Length) = 2 then
                       Inverse_Sigma0 (K, High)
                     else
                       Inverse_Sigma0 (K, Low, High));
               begin
                  if Values.Is_Empty then
                     Actual := To_Unbounded_String ("undef");
                  else
                     for I in Values.First_Index .. Values.Last_Index loop
                        if I > Values.First_Index then
                           Append (Actual, " ");
                        end if;
                        Append (Actual, Image (Values.Element (I)));
                     end loop;
                  end if;
               end;
            end if;
            if High >= 100_000_000 then
               Report_Time (Func & " " & Args_Image (C), Started);
            end if;
            Assert
              (Actual = C.Result, Func & " line" & C.Line_Number'Image);
         end;
      end loop;
   end Replay_Inverse;

   procedure Test_List (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named arithmetic test case");
      Replay_Inverse ("inverse_sigma0");
   end Test_List;

   procedure Test_Count (T : in out Test_Case'Class) is
   begin
      Assert (T.Name /= null, "named arithmetic test case");
      Replay_Inverse ("inverse_sigma0_count");
   end Test_Count;

   function Image (N : I128) return String is
     (Ada.Strings.Fixed.Trim (I128'Image (N), Ada.Strings.Both));

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("arith"), Func);
      A, B, Value : I128;
      Actual : Unbounded_String;
      R : Optional_U64;
      Range_Count : Natural := 0;
      Started : Test_Timing.Stopwatch;
      Timed : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, Func & " has fixtures");
      for C of Cases loop
         Actual := Null_Unbounded_String;
         Timed := False;
         begin
            A := I128'Value (To_String (C.Args (1)));
            B := (if Natural (C.Args.Length) = 2 then
                    I128'Value (To_String (C.Args (2))) else A);
            if Natural (C.Args.Length) = 2
              and then (Func = "euler_phi" or else Func = "moebius")
            then
               Range_Count := Range_Count + 1;
            end if;
            if Func = "jordan_totient" then
               R := Jordan_Totient (U64 (A), U64 (B));
               Actual := To_Unbounded_String
                 ((if R.Defined then Image (I128 (R.Value)) else "undef"));
            elsif Func = "mertens" then
               if A < 0 or else B < 0 then
                  raise Constraint_Error;
               end if;
               Started := Test_Timing.Start_Watch;
               Value := (if Natural (C.Args.Length) = 2 then
                           Mertens (U64 (A), U64 (B)) else Mertens (U64 (A)));
               Timed := B >= 1_000_000_000;
               Actual := To_Unbounded_String (Image (Value));
            elsif B < A then
               Actual := To_Unbounded_String ("undef");
            elsif Natural (C.Args.Length) = 2 and then A >= 0
              and then (Func = "euler_phi" or else Func = "moebius")
            then
               declare
                  Phi : U64_Vectors.Vector;
                  Mu : Sign_Vectors.Vector;
               begin
                  if Func = "euler_phi" then
                     Phi := Euler_Phi_Range (U64 (A), U64 (B));
                  else
                     Mu := Moebius_Range (U64 (A), U64 (B));
                  end if;
                  for I in 0 .. Natural (B - A) loop
                     Value :=
                       (if Func = "euler_phi" then I128 (Phi.Element (I))
                        else I128 (Mu.Element (I)));
                     Append (Actual, (if Actual = "" then "" else " ")
                             & Image (Value));
                  end loop;
               end;
            else
               --  Signed_Range_Compatibility: negative-bound fixture rows
               --  retain scalar replay because the range APIs take U64.
               for N in A .. B loop
                  if Func = "euler_phi" then
                     Value := I128 (Euler_Phi (N));
                  elsif Func = "moebius" then
                     Value := I128 (Moebius (N));
                  elsif Func = "liouville" then
                     Value := I128 (Liouville (U64 (N)));
                  else
                     Value := I128 (Exp_Mangoldt (U64 (N)));
                  end if;
                  if Length (Actual) > 0 then
                     Actual := Actual & " ";
                  end if;
                  Actual := Actual & Image (Value);
               end loop;
            end if;
         exception
            when Constraint_Error | Ada.Assertions.Assertion_Error =>
               Actual := To_Unbounded_String ("ERROR");
         end;
         if Timed then
            Report_Time (Func & " " & Args_Image (C), Started);
         end if;
         AUnit.Assertions.Assert
           (Actual = C.Result,
            Func & Positive'Image (C.Line_Number) & ": " &
            To_String (Actual) & " expected " & To_String (C.Result));
      end loop;
      if Func = "euler_phi" or else Func = "moebius" then
         Assert (Range_Count = (if Func = "euler_phi" then 24 else 23),
                 "all two-argument range rows");
         Ada.Text_IO.Put_Line
           ("replay compat_arith " & Func & " replayed=" &
            Ada.Strings.Fixed.Trim (Range_Count'Image, Ada.Strings.Both)
            & " skipped=0");
      end if;
   end Replay;

   procedure Test_Euler_Phi (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("euler_phi");
   end Test_Euler_Phi;

   procedure Test_Jordan_Totient (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("jordan_totient");
   end Test_Jordan_Totient;

   procedure Test_Moebius (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("moebius");
   end Test_Moebius;

   procedure Test_Mertens (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("mertens");
   end Test_Mertens;

   procedure Test_Liouville (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("liouville");
   end Test_Liouville;

   procedure Test_Exp_Mangoldt (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("exp_mangoldt");
   end Test_Exp_Mangoldt;

   procedure Test_Properties (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Sum_Phi : U64;
      Sum_Mu : Integer;
      Running : I128 := 0;
      R : Optional_U64;
   begin
      --  Exhaustive small inputs: sum_{d|n} phi(d)=n and
      --  sum_{d|n} mu(d)=[n=1]; M(n)-M(n-1)=mu(n).
      for N in U64 range 1 .. 200 loop
         Sum_Phi := 0;
         Sum_Mu := 0;
         for D in U64 range 1 .. N loop
            if N mod D = 0 then
               Sum_Phi := Sum_Phi + Euler_Phi (I128 (D));
               Sum_Mu := Sum_Mu + Moebius (I128 (D));
            end if;
         end loop;
         AUnit.Assertions.Assert (Sum_Phi = N, "phi divisor identity");
         AUnit.Assertions.Assert
           (Sum_Mu = (if N = 1 then 1 else 0), "mu divisor identity");
         Running := Running + I128 (Moebius (I128 (N)));
         AUnit.Assertions.Assert (Mertens (N) = Running, "Mertens prefix");
         R := Jordan_Totient (1, N);
         AUnit.Assertions.Assert
           (R.Defined and then R.Value = Euler_Phi (I128 (N)), "J1=phi");
      end loop;
      R := Jordan_Totient (64, 2);
      AUnit.Assertions.Assert
        (R.Defined and then R.Value = U64'Last, "J64(2) native boundary");
      AUnit.Assertions.Assert
        (not Jordan_Totient (65, 2).Defined, "Jordan overflow");
      AUnit.Assertions.Assert
        (not Jordan_Totient (64, 4).Defined, "Jordan repeated overflow");
      AUnit.Assertions.Assert (Mertens (0) = 0, "empty prefix");
      AUnit.Assertions.Assert (Mertens (10, 5) = 0, "empty range");
      AUnit.Assertions.Assert (Liouville (0) = -1, "liouville zero");
      AUnit.Assertions.Assert (Moebius (0) = 0, "mu zero");
      AUnit.Assertions.Assert (Exp_Mangoldt (0) = 1, "Mangoldt zero");
   end Test_Properties;

   procedure Fixtures (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector := Load ("arith");
      Count : Natural := 0;
      N, K, Expected : U64;
      Actual : Optional_U64;
   begin
      Assert (T.Name /= null, "named arithmetic test case");
      for C of Cases loop
         declare
            Func : constant String := To_String (C.Func);
            Context : constant String := Func & " row" &
              Positive'Image (C.Line_Number);
         begin
            if Func = "divisor_sum" or else Func = "aliquot_sum"
              or else Func = "abundance" or else Func = "sopf"
              or else Func = "sopfr"
            then
               Count := Count + 1;
               Assert (Parse_U64 (To_String (C.Args (1)), N), Context);
               Assert (not C.Error, Context & " unexpected error row");
               if Func = "abundance" then
                  --  Named skip: arith.tsv:8419, XS signed wrap at a prime
                  --  above 2**63 (upstream-findings.md finding 2).
                  if C.Line_Number = 8419 then
                     Assert
                       (Abundance (N) = 1 - I128 (N), Context & " corrected");
                  else
                     Assert
                       (Abundance (N) = I128'Value (To_String (C.Result)),
                        Context);
                  end if;
               else
                  if Func = "divisor_sum" then
                     K := 1;
                     if Natural (C.Args.Length) = 2 then
                        Assert
                          (Parse_U64 (To_String (C.Args (2)), K), Context);
                     end if;
                     Actual := Divisor_Sum (N, K);
                  elsif Func = "aliquot_sum" then
                     Actual := Aliquot_Sum (N);
                  elsif Func = "sopf" then
                     Actual := (True, Sopf (N));
                  else
                     Actual := (True, Sopfr (N));
                  end if;
                  Assert (Actual.Defined /= C.Undef, Context & " defined");
                  if Actual.Defined then
                     Assert
                       (Parse_U64 (To_String (C.Result), Expected), Context);
                     Assert (Actual.Value = Expected, Context);
                  end if;
               end if;
            end if;
         end;
      end loop;
      Assert (Count = 4126, "all five fixture functions must run");
   end Fixtures;

   procedure Boundaries (T : in out Test_Case'Class) is
      Inputs : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1, U64'Last];
      A, D : Optional_U64;
   begin
      Assert (T.Name /= null, "named arithmetic test case");
      for N of Inputs loop
         A := Aliquot_Sum (N);
         D := Divisor_Sum (N);
         Assert (Sopf (N) <= Sopfr (N) and then Sopfr (N) <= N,
                 "prime sums at" & U64'Image (N));
         if A.Defined then
            Assert (Abundance (N) = I128 (A.Value) - I128 (N),
                    "abundance identity");
            if D.Defined and then N > 0 then
               Assert (D.Value - N = A.Value, "aliquot identity");
            end if;
         end if;
         Assert (Divisor_Sum (N, 0).Defined, "divisor count fits");
      end loop;
      Assert (Divisor_Sum (0, U64'Last).Value = 0, "sigma zero");
      Assert (Divisor_Sum (1, U64'Last).Value = 1, "sigma one");
      Assert (Divisor_Sum (2, 63).Value = 2 ** 63 + 1, "power fits");
      Assert (not Divisor_Sum (2, 64).Defined, "power overflow");
      Assert (not Divisor_Sum (2, U64'Last).Defined, "huge exponent");
      Assert (Divisor_Sum (2 ** 63).Defined,
              "prime power sigma fits");
      Assert (Divisor_Sum (2 ** 63).Value = U64'Last, "sigma at limit");
      Assert (Aliquot_Sum (U64'Last).Value = 12_975_236_915_480_337_153,
              "aliquot fits although sigma overflows");
      Assert (Abundance (18_446_744_073_709_551_557) =
                -18_446_744_073_709_551_556, "signed wide boundary");
      Assert (not Aliquot_Sum (18_446_744_073_709_551_600).Defined,
              "aliquot overflow");
   end Boundaries;

   procedure Properties (T : in out Test_Case'Class) is
      Seed : U64 := 16#D1_7150#;
      N, Sum, Count, Square_Sum : U64;
   begin
      Assert (T.Name /= null, "named arithmetic test case");
      for Trial in 1 .. 150 loop
         Seed := Seed * 6_364_136_223_846_793_005 + 1;
         N := Seed mod 2_000 + 1;
         Sum := 0;
         Count := 0;
         Square_Sum := 0;
         for D in 1 .. N loop
            if N mod D = 0 then
               Sum := Sum + D;
               Count := Count + 1;
               Square_Sum := Square_Sum + D * D;
            end if;
         end loop;
         Assert
           (Divisor_Sum (N).Value = Sum
            and then Divisor_Sum (N, 0).Value = Count
            and then Divisor_Sum (N, 2).Value = Square_Sum
            and then Aliquot_Sum (N).Value = Sum - N
            and then Abundance (N) = I128 (Sum) - 2 * I128 (N),
            "divisor laws seed=16#D1_7150# trial" & Integer'Image (Trial));
      end loop;
   end Properties;

   procedure Leftovers (T : in out Test_Case'Class) is
      use Math_Prime_Util.Arith.Totients;
      Cases : constant Case_Vectors.Vector := Load ("arith");
      Total, Replayed, Skipped : Natural := 0;
      Inverse_Rows, Tau_Rows, Class_Rows : Natural := 0;
      Tau_Wide, Class_Wider, Class_Signed : Natural := 0;
      N, Expected : U64;
      Signed_N, Tau_Expected : I128;
   begin
      Assert (T.Name /= null, "named arithmetic leftovers");
      for C of Cases loop
         declare
            Func : constant String := To_String (C.Func);
            Context : constant String := "arith.tsv line" &
              C.Line_Number'Image & " " & Func;
         begin
            if Func = "inverse_totient_count"
              or else Func = "ramanujan_tau_bigint"
              or else Func = "hclassno"
            then
               Total := Total + 1;
               Assert (not C.Error and then not C.Undef, Context);
               if Func = "inverse_totient_count" then
                  Assert (Parse_U64 (To_String (C.Args (1)), N), Context);
                  Assert (Parse_U64 (To_String (C.Result), Expected), Context);
                  Assert (Inverse_Totient_Count (N) = Expected, Context);
                  Inverse_Rows := Inverse_Rows + 1;
               elsif Func = "ramanujan_tau_bigint" then
                  Signed_N := I128'Value (To_String (C.Args (1)));
                  Tau_Expected := I128'Value (To_String (C.Result));
                  --  Tau_Above_U64: arith.tsv bigint-result class. The
                  --  native tau API returns only signed 64-bit results.
                  if Tau_Expected < -I128 (U64'Last)
                    or else Tau_Expected > I128 (U64'Last)
                  then
                     Tau_Wide := Tau_Wide + 1;
                     Skipped := Skipped + 1;
                  else
                     declare
                        R : constant Optional_I128 :=
                          Ramanujan_Tau (Signed_N);
                     begin
                        Assert (R.Defined and then R.Value = Tau_Expected,
                                Context);
                     end;
                     Tau_Rows := Tau_Rows + 1;
                  end if;
               else
                  Signed_N := I128'Value (To_String (C.Args (1)));
                  if Signed_N <= 0 then
                     --  Hclassno_Signed: arith.tsv:13723-13724 needs
                     --  signed/zero semantics owned by the wider task.
                     Class_Signed := Class_Signed + 1;
                     Skipped := Skipped + 1;
                  elsif Signed_N > 10 then
                     --  Hclassno_Wider: arith.tsv positive N > 10 is
                     --  owned by NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED.
                     Class_Wider := Class_Wider + 1;
                     Skipped := Skipped + 1;
                  else
                     Assert (Parse_U64 (To_String (C.Result), Expected),
                             Context);
                     declare
                        R : constant Optional_U64 :=
                          Math_Prime_Util.Combinat.Hclassno (U64 (Signed_N));
                     begin
                        Assert (R.Defined and then R.Value = Expected,
                                Context);
                     end;
                     Class_Rows := Class_Rows + 1;
                  end if;
               end if;
            end if;
         end;
      end loop;
      Replayed := Inverse_Rows + Tau_Rows + Class_Rows;
      Assert (Inverse_Rows = 113 and then Tau_Rows = 66
              and then Class_Rows = 10, "arithmetic replay classes");
      Assert (Tau_Wide = 4 and then Class_Wider = 62
              and then Class_Signed = 2, "arithmetic named skip classes");
      Assert (Total = 257 and then Replayed + Skipped = Total,
              "arithmetic leftover inventory");
      Ada.Text_IO.Put_Line
        ("replay compat_arith replayed=" & Image (U64 (Replayed)) &
         " skipped=" & Image (U64 (Skipped)));
   end Leftovers;

   overriding function Name (T : Arith_Case) return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Arith");
   end Name;

   --  Generic_Divisor_Sum with F (D) = D**K equals Divisor_Sum (N, K).
   procedure Check_Generic_Divisor_Sum (T : in out Test_Case'Class) is
      K : U64 := 0;
      function Power (D : U64) return U64 is
         R : U64 := 1;
      begin
         for I in 1 .. K loop
            R := R * D;
         end loop;
         return R;
      end Power;
      function Generic_Sum is new Generic_Divisor_Sum (Power);
      G, W : Optional_U64;
   begin
      Assert (T.Name /= null, "named test case");
      for Exponent in 0 .. 3 loop
         K := U64 (Exponent);
         for N in 0 .. 10_000 loop
            G := Generic_Sum (U64 (N));
            W := Divisor_Sum (U64 (N), K);
            Assert (G.Defined = W.Defined
                    and then (not G.Defined or else G.Value = W.Value),
                    "generic divisor sum" & N'Image & " k" & K'Image);
         end loop;
      end loop;
   end Check_Generic_Divisor_Sum;

   overriding procedure Register_Tests (T : in out Arith_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (T, Check_Generic_Divisor_Sum'Access, "generic divisor_sum");
      Register_Routine (T, Test_Euler_Phi'Access, "euler_phi");
      Register_Routine (T, Test_Jordan_Totient'Access, "jordan_totient");
      Register_Routine (T, Test_Moebius'Access, "moebius");
      Register_Routine (T, Test_Mertens'Access, "mertens");
      Register_Routine (T, Test_Liouville'Access, "liouville");
      Register_Routine (T, Test_Exp_Mangoldt'Access, "exp_mangoldt");
      Register_Routine
        (T, Test_Properties'Access, "arithmetic identities and boundaries");
      Register_Routine (T, Test_List'Access, "inverse_sigma0");
      Register_Routine
        (T, Test_Count'Access, "inverse_sigma0_count");
      Register_Routine (T, Leftovers'Access, "leftover inventory");
      Register_Routine (T, Fixtures'Access, "arith fixtures");
      Register_Routine (T, Boundaries'Access, "arith boundaries");
      Register_Routine (T, Properties'Access, "arith seeded properties");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Arith_Case_Access'(new Arith_Case));
      return Result;
   end Suite;
end Compat_Arith;
