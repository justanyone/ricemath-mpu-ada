with Ada.Assertions;
with Test_Timing;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Family_Bounds;
with Math_Prime_Util.Families;
with Math_Prime_Util.Int;
with Math_Prime_Util.Powers;
with Math_Prime_Util.Real;
package body Compat_Big_Family_Bounds is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type AUnit.Message_String;
   use type Math_Prime_Util.U64;
   package Fb renames Math_Prime_Util.Big.Family_Bounds;
   package Bc renames Math_Prime_Util.Big.Counts;
   package Nf renames Math_Prime_Util.Families;
   package Np renames Math_Prime_Util.Powers;
   package Nr renames Math_Prime_Util.Real;
   --  Rows of the six almost prime functions in bigint_family_bounds.tsv
   --  (the file holds 718 data rows). Every one of them is replayed and
   --  compared with its oracle; a row that could not be would be skipped
   --  and named.
   Almost_Rows : constant := 387;
   --  Rows of the twelve perfect power and prime power functions.
   Power_Rows : constant := 159;
   --  Rows of the seventeen functions of inverse_li, the lucky numbers,
   --  the Ramanujan primes, the semiprimes and the twin primes.
   Bounds_Rows : constant := 172;
   Expected_Rows : constant := Almost_Rows + Power_Rows + Bounds_Rows;
   Fixture_Path : constant String := "tests/fixtures/bigint_family_bounds.tsv";
   type Bounds_Case is new Test_Case with null record;
   overriding function Name (T : Bounds_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Bounds_Case);
   function Optional_Image (R : Optional_Big) return String is
     (if R.Defined then Image (R.Value) else "undef");
   function Trim (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   function V (Text : String) return BI.Big_Integer renames Value;
   function Selected (F : String) return Boolean is
     (F = "almost_prime_count_approx" or else F = "almost_prime_count_lower"
      or else F = "almost_prime_count_upper"
      or else F = "nth_almost_prime_approx"
      or else F = "nth_almost_prime_lower"
      or else F = "nth_almost_prime_upper");
   function Power_Selected (F : String) return Boolean is
     (F = "perfect_power_count_approx" or else F = "perfect_power_count_lower"
      or else F = "perfect_power_count_upper"
      or else F = "nth_perfect_power_approx"
      or else F = "nth_perfect_power_lower"
      or else F = "nth_perfect_power_upper"
      or else F = "prime_power_count_approx"
      or else F = "prime_power_count_lower"
      or else F = "prime_power_count_upper"
      or else F = "nth_prime_power_approx"
      or else F = "nth_prime_power_lower"
      or else F = "nth_prime_power_upper");
   function Bounds_Selected (F : String) return Boolean is
     (F = "inverse_li" or else F = "lucky_count_approx"
      or else F = "lucky_count_lower" or else F = "lucky_count_upper"
      or else F = "nth_lucky_approx" or else F = "nth_lucky_lower"
      or else F = "nth_lucky_upper"
      or else F = "ramanujan_prime_count_approx"
      or else F = "ramanujan_prime_count_lower"
      or else F = "ramanujan_prime_count_upper"
      or else F = "nth_ramanujan_prime_approx"
      or else F = "nth_ramanujan_prime_lower"
      or else F = "nth_ramanujan_prime_upper"
      or else F = "semiprime_count_approx"
      or else F = "nth_semiprime_approx"
      or else F = "twin_prime_count_approx"
      or else F = "nth_twin_prime_approx");
   --  Compute one row of the seventeen functions (one argument); errors
   --  map to ERROR.
   function Compute_Bounds (C : Fixture_Support.Case_Record) return String;
   function Compute_Bounds (C : Fixture_Support.Case_Record) return String
   is
      F : constant String := To_String (C.Func);
      N : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "inverse_li" then
         return Image (Fb.Inverse_Li (N));
      elsif F = "lucky_count_approx" then
         return Image (Fb.Lucky_Count_Approx (N));
      elsif F = "lucky_count_lower" then
         return Image (Fb.Lucky_Count_Lower (N));
      elsif F = "lucky_count_upper" then
         return Image (Fb.Lucky_Count_Upper (N));
      elsif F = "nth_lucky_approx" then
         return Optional_Image (Fb.Nth_Lucky_Approx (N));
      elsif F = "nth_lucky_lower" then
         return Optional_Image (Fb.Nth_Lucky_Lower (N));
      elsif F = "nth_lucky_upper" then
         return Optional_Image (Fb.Nth_Lucky_Upper (N));
      elsif F = "ramanujan_prime_count_approx" then
         return Image (Fb.Ramanujan_Prime_Count_Approx (N));
      elsif F = "ramanujan_prime_count_lower" then
         return Image (Fb.Ramanujan_Prime_Count_Lower (N));
      elsif F = "ramanujan_prime_count_upper" then
         return Image (Fb.Ramanujan_Prime_Count_Upper (N));
      elsif F = "nth_ramanujan_prime_approx" then
         return Optional_Image (Fb.Nth_Ramanujan_Prime_Approx (N));
      elsif F = "nth_ramanujan_prime_lower" then
         return Optional_Image (Fb.Nth_Ramanujan_Prime_Lower (N));
      elsif F = "nth_ramanujan_prime_upper" then
         return Optional_Image (Fb.Nth_Ramanujan_Prime_Upper (N));
      elsif F = "semiprime_count_approx" then
         return Image (Fb.Semiprime_Count_Approx (N));
      elsif F = "nth_semiprime_approx" then
         return Optional_Image (Fb.Nth_Semiprime_Approx (N));
      elsif F = "twin_prime_count_approx" then
         return Image (Fb.Twin_Prime_Count_Approx (N));
      elsif F = "nth_twin_prime_approx" then
         return Optional_Image (Fb.Nth_Twin_Prime_Approx (N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Bounds;
   --  Compute one power row (one argument); errors map to ERROR and the
   --  NaN of PP.pm (Not_A_Number) to NaN.
   function Compute_Power (C : Fixture_Support.Case_Record) return String;
   function Compute_Power (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      N : constant BI.Big_Integer := Big_Arg (C, 1);
   begin
      if F = "perfect_power_count_approx" then
         return Image (Fb.Perfect_Power_Count_Approx (N));
      elsif F = "perfect_power_count_lower" then
         return Image (Fb.Perfect_Power_Count_Lower (N));
      elsif F = "perfect_power_count_upper" then
         return Image (Fb.Perfect_Power_Count_Upper (N));
      elsif F = "prime_power_count_approx" then
         return Image (Fb.Prime_Power_Count_Approx (N));
      elsif F = "prime_power_count_lower" then
         return Image (Fb.Prime_Power_Count_Lower (N));
      elsif F = "prime_power_count_upper" then
         return Image (Fb.Prime_Power_Count_Upper (N));
      elsif F = "nth_perfect_power_approx" then
         return Optional_Image (Fb.Nth_Perfect_Power_Approx (N));
      elsif F = "nth_perfect_power_lower" then
         return Optional_Image (Fb.Nth_Perfect_Power_Lower (N));
      elsif F = "nth_perfect_power_upper" then
         return Optional_Image (Fb.Nth_Perfect_Power_Upper (N));
      elsif F = "nth_prime_power_approx" then
         return Optional_Image (Fb.Nth_Prime_Power_Approx (N));
      elsif F = "nth_prime_power_lower" then
         return Optional_Image (Fb.Nth_Prime_Power_Lower (N));
      elsif F = "nth_prime_power_upper" then
         return Optional_Image (Fb.Nth_Prime_Power_Upper (N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Fb.Not_A_Number =>
         return "NaN";
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute_Power;
   --  Compute one fixture row; contract and documented errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String;
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      K : constant BI.Big_Integer := Big_Arg (C, 1);
      N : constant BI.Big_Integer := Big_Arg (C, 2);
      function Approx return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Approx (K, N));
      function Lower return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Lower (K, N));
      function Upper return BI.Big_Integer is
        (Fb.Almost_Prime_Count_Upper (K, N));
   begin
      if F = "almost_prime_count_approx" then
         return Error_Or_Image (Approx'Access);
      elsif F = "almost_prime_count_lower" then
         return Error_Or_Image (Lower'Access);
      elsif F = "almost_prime_count_upper" then
         return Error_Or_Image (Upper'Access);
      elsif F = "nth_almost_prime_approx" then
         return Optional_Image (Fb.Nth_Almost_Prime_Approx (K, N));
      elsif F = "nth_almost_prime_lower" then
         return Optional_Image (Fb.Nth_Almost_Prime_Lower (K, N));
      elsif F = "nth_almost_prime_upper" then
         return Optional_Image (Fb.Nth_Almost_Prime_Upper (K, N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  Skipped rows (file tests/fixtures/bigint_family_bounds.tsv, line,
   --  reason). The oracle of this file is pure Perl (MPU_NO_XS), and MPU
   --  with its C code takes another path for these rows; the port follows
   --  MPU with its C code, as the native package and Big.Counts do.
   --  - Lines 397, 409, 421 (nth_perfect_power_approx, _lower, _upper at
   --    2**32+1): XS.xs calls perfect_powers.c up to
   --    MPU_MAX_PERFECT_POW_IDX, whose double formula differs from the
   --    Math::BigFloat value of PP.pm. Checked: the result is the native
   --    package value and differs from the oracle.
   --  - 42 of the 45 prime_power_count_approx, _lower and _upper rows
   --    (lines in Prime_Power_Count_Lines; the _upper rows at 2**80-1,
   --    2**80 and 2**80+1, lines 43, 49 and 55, agree with the oracle and
   --    are replayed): at 2**64-1 XS.xs calls prime_powers.c
   --    (the native package; families.tsv holds that value). Above it
   --    PP.pm sums prime_count_* of the integer roots, which MPU sends to
   --    the C code for a root in U64 (Big.Counts does the same), while the
   --    oracle took the pure Perl prime_count_* of those roots. Checked: the
   --    native value at 2**64-1, else agreement with the oracle to twelve
   --    digits.
   Perfect_Power_Lines : constant array (1 .. 3) of Natural :=
     [397, 409, 421];
   Prime_Power_Count_Lines : constant array (1 .. 42) of Natural :=
     [5, 6, 7, 11, 12, 13, 17, 18, 19, 23, 24, 25, 29, 30, 31, 35, 36, 37,
      41, 42, 47, 48, 53, 54, 59, 60, 61, 65, 66, 67, 71, 72, 73, 77, 78,
      79, 83, 84, 85, 89, 90, 91];
   function Perfect_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (for some I in Perfect_Power_Lines'Range =>
         Perfect_Power_Lines (I) = C.Line_Number);
   function Count_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (for some I in Prime_Power_Count_Lines'Range =>
         Prime_Power_Count_Lines (I) = C.Line_Number);
   function Skip_Row (C : Fixture_Support.Case_Record) return Boolean is
     (Perfect_Skip (C) or else Count_Skip (C));
   function Skip_Reason (C : Fixture_Support.Case_Record) return String is
     (if Perfect_Skip (C)
      then "xs-calls-perfect_powers.c-up-to-the-native-index"
      else "xs-prime_count-of-u64-roots-is-c-not-pure-perl");
   --  The native package value of a skipped row.
   function Native_Image (C : Fixture_Support.Case_Record) return String;
   function Native_Image (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      N : constant Math_Prime_Util.U64 := To_U64 (Big_Arg (C, 1));
   begin
      if F = "prime_power_count_approx" then
         return Image (To_Big (Np.Prime_Power_Count_Approx (N)));
      elsif F = "prime_power_count_lower" then
         return Image (To_Big (Np.Prime_Power_Count_Lower (N)));
      elsif F = "prime_power_count_upper" then
         return Image (To_Big (Np.Prime_Power_Count_Upper (N)));
      elsif F = "nth_perfect_power_approx" then
         return Image (To_Big (Np.Nth_Perfect_Power_Approx (N).Value));
      elsif F = "nth_perfect_power_lower" then
         return Image (To_Big (Np.Nth_Perfect_Power_Lower (N).Value));
      elsif F = "nth_perfect_power_upper" then
         return Image (To_Big (Np.Nth_Perfect_Power_Upper (N).Value));
      end if;
      raise Program_Error with "no native form for " & F;
   end Native_Image;
   --  The check of a skipped row: the native value in the native domain,
   --  else twelve-digit agreement with the oracle.
   function Skip_Checked (C : Fixture_Support.Case_Record) return Boolean;
   function Skip_Checked (C : Fixture_Support.Case_Record) return Boolean is
      Got : constant BI.Big_Integer := Value (Compute_Power (C));
      Want : constant BI.Big_Integer := Value (To_String (C.Result));
      Gap : constant BI.Big_Integer :=
        (if Got > Want then Got - Want else Want - Got);
   begin
      if Fits_U64 (Big_Arg (C, 1)) then
         return Compute_Power (C) = Native_Image (C);
      end if;
      return Gap * BI.To_Big_Integer (10) ** 12 <= Want;
   end Skip_Checked;
   --  Skipped rows of the seventeen functions (file
   --  tests/fixtures/bigint_family_bounds.tsv, line, reason), on the same
   --  grounds: MPU with its C code takes another path than the pure Perl
   --  oracle.
   --  - Lines 93, 101, 109, 117, 125, 133, 157 (twin_prime_count_approx at
   --    2**64, 2**64+1, 2**65, 10**20, 2**70, 10**25, 2**127) and lines
   --    512, 513, 514 (nth_twin_prime_approx at 2**63, 2**64, 2**64+1,
   --    whose search compares these counts with the index): PP.pm calls
   --    Math::Prime::Util::ExponentialIntegral, which MPU sends to Ei of
   --    real.c (Math_Prime_Util.Real), while the oracle took the pure Perl
   --    ExponentialIntegral; the doubles differ in the last bits. The other
   --    two count rows and nine nth rows agree and are replayed. Checked:
   --    agreement with the oracle to twelve digits.
   --  - Lines 94, 95, 102, 103 (lucky_count_approx and _lower at 2**64 and
   --    2**64+1): the search of PP.pm runs through indices up to
   --    MPU_MAX_LUCKY_IDX, where XS.xs answers nth_lucky_approx and
   --    nth_lucky_upper by lucky_numbers.c (Math_Prime_Util.Families),
   --    whose value stays below 2**64; the search crosses N only above the
   --    native index. Checked by the definition of the search with these
   --    native values: the value at the result is below N and the value one
   --    index higher reaches N.
   Twin_Lines : constant array (1 .. 10) of Natural :=
     [93, 101, 109, 117, 125, 133, 157, 512, 513, 514];
   Lucky_Lines : constant array (1 .. 4) of Natural := [94, 95, 102, 103];
   function Twin_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (for some I in Twin_Lines'Range => Twin_Lines (I) = C.Line_Number);
   function Lucky_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (for some I in Lucky_Lines'Range => Lucky_Lines (I) = C.Line_Number);
   function Bounds_Skip (C : Fixture_Support.Case_Record) return Boolean is
     (Twin_Skip (C) or else Lucky_Skip (C));
   function Bounds_Skip_Reason (C : Fixture_Support.Case_Record)
      return String is
     (if Twin_Skip (C) then "xs-ei-of-real.c-not-pure-perl"
      else "xs-nth_lucky-of-lucky_numbers.c-below-2**64");
   function Bounds_Skip_Checked (C : Fixture_Support.Case_Record)
      return Boolean;
   function Bounds_Skip_Checked (C : Fixture_Support.Case_Record)
      return Boolean is
      F : constant String := To_String (C.Func);
      N : constant BI.Big_Integer := Big_Arg (C, 1);
      Got : constant BI.Big_Integer := Value (Compute_Bounds (C));
      Want : constant BI.Big_Integer := Value (To_String (C.Result));
      Gap : constant BI.Big_Integer :=
        (if Got > Want then Got - Want else Want - Got);
   begin
      if Twin_Skip (C) then
         return Gap * BI.To_Big_Integer (10) ** 12 <= Want;
      elsif F = "lucky_count_approx" then
         return Fb.Nth_Lucky_Approx (Got).Value < N
           and then Fb.Nth_Lucky_Approx (Got + 1).Value >= N;
      end if;
      return F = "lucky_count_lower"
        and then Fb.Nth_Lucky_Upper (Got).Value < N
        and then Fb.Nth_Lucky_Upper (Got + 1).Value >= N;
   end Bounds_Skip_Checked;
   --  All 718 rows are considered: the almost prime, power and seventeen
   --  function rows are replayed and compared with the oracle or skipped
   --  by name.
   procedure Replay (T : in out Test_Case'Class);
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_family_bounds");
      Considered : Natural := 0;
      Powers_Considered : Natural := 0;
      Bounds_Considered : Natural := 0;
      Replayed : Natural := 0;
      Skipped : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named family bounds replay");
      for I in 1 .. Natural (Rows.Length) loop
         declare
            C : constant Fixture_Support.Case_Record := Rows.Element (I);
            Row_Start : constant Test_Timing.Stopwatch :=
              Test_Timing.Start_Watch;
         begin
            if Bounds_Selected (To_String (C.Func)) then
               Considered := Considered + 1;
               Bounds_Considered := Bounds_Considered + 1;
               if Bounds_Skip (C) then
                  Assert (Compute_Bounds (C) /= To_String (C.Result),
                          "a skipped row differs from the oracle");
                  Assert (Bounds_Skip_Checked (C),
                          "skipped row checked by definition");
                  Ada.Text_IO.Put_Line
                    ("skip " & Fixture_Path & ":" & Trim (C.Line_Number)
                     & " " & To_String (C.Func) & " "
                     & Bounds_Skip_Reason (C));
                  Skipped := Skipped + 1;
               else
                  Check_Row
                    ("bigint_family_bounds.tsv", C, Compute_Bounds (C));
                  Replayed := Replayed + 1;
               end if;
               if Test_Timing.Wall_Seconds (Row_Start) > 2.0 then
                  Ada.Text_IO.Put_Line
                    ("timing row " & Fixture_Path & ":"
                     & Trim (C.Line_Number) & " seconds="
                     & Duration'Image (Test_Timing.Wall_Seconds (Row_Start)));
               end if;
            elsif Selected (To_String (C.Func))
              or else Power_Selected (To_String (C.Func))
            then
               Considered := Considered + 1;
               if Power_Selected (To_String (C.Func)) then
                  Powers_Considered := Powers_Considered + 1;
               end if;
               if Skip_Row (C) then
                  Assert (Power_Selected (To_String (C.Func))
                          and then Compute_Power (C) /= To_String (C.Result),
                          "a skipped row differs from the oracle");
                  Assert (Skip_Checked (C),
                          "skipped row checked by definition");
                  Ada.Text_IO.Put_Line
                    ("skip " & Fixture_Path & ":" & Trim (C.Line_Number)
                     & " " & To_String (C.Func) & " " & Skip_Reason (C));
                  Skipped := Skipped + 1;
               elsif Power_Selected (To_String (C.Func)) then
                  Check_Row ("bigint_family_bounds.tsv", C, Compute_Power (C));
                  Replayed := Replayed + 1;
               else
                  Check_Row ("bigint_family_bounds.tsv", C, Compute (C));
                  Replayed := Replayed + 1;
               end if;
               if Test_Timing.Wall_Seconds (Row_Start) > 2.0 then
                  Ada.Text_IO.Put_Line
                    ("timing row " & Fixture_Path & ":"
                     & Trim (C.Line_Number) & " seconds="
                     & Duration'Image (Test_Timing.Wall_Seconds (Row_Start)));
               end if;
            end if;
         end;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Duration'Image (Seconds));
      Assert (Considered = Expected_Rows,
              "all almost prime rows of bigint_family_bounds.tsv selected");
      Assert (Powers_Considered = Power_Rows,
              "all power rows of bigint_family_bounds.tsv selected");
      Assert (Bounds_Considered = Bounds_Rows,
              "all rows of the seventeen functions selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_family_bounds", Replayed, Skipped, Expected_Rows);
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
   function Small (N : Natural) return BI.Big_Integer is
     (BI.To_Big_Integer (N));
   --  The seventeen functions: orders of the bounds and estimates, the
   --  native dispatch at the native indices (constants.h), the definitions
   --  of the PP.pm searches and the inverse of li across 10**12.
   procedure Bounds_Cross_Checks;
   procedure Bounds_Cross_Checks is
      Two : constant BI.Big_Integer := Small (2);
      Ns : constant array (1 .. 4) of BI.Big_Integer :=
        [Two ** 64, Two ** 64 + 1, V ("10000000000000000000000000"),
         Two ** 100];
      Max_Lucky : constant BI.Big_Integer := V ("395236168661920929");
      --  MPU_MAX_RMJN_PRIME_IDX, equal to MPU_MAX_TWIN_PRIME_IDX.
      Max_Ramanujan : constant BI.Big_Integer := V ("12975810317986308");
      Max_Semi : constant BI.Big_Integer := V ("1701748900850019777");
      Lo, Ap, Hi, R : BI.Big_Integer;
      Nlo, Nap, Nhi : Optional_Big;
   begin
      for J in Ns'Range loop
         Lo := Fb.Ramanujan_Prime_Count_Lower (Ns (J));
         Ap := Fb.Ramanujan_Prime_Count_Approx (Ns (J));
         Hi := Fb.Ramanujan_Prime_Count_Upper (Ns (J));
         Assert (Lo <= Ap and then Ap <= Hi
                 and then Hi <= Bc.Prime_Count_Upper (Ns (J)) / 2,
                 "ramanujan count lower <= approx <= upper");
         Nlo := Fb.Nth_Ramanujan_Prime_Lower (Ns (J));
         Nap := Fb.Nth_Ramanujan_Prime_Approx (Ns (J));
         Nhi := Fb.Nth_Ramanujan_Prime_Upper (Ns (J));
         Assert (Nlo.Value <= Nap.Value and then Nap.Value <= Nhi.Value,
                 "nth ramanujan lower <= approx <= upper");
         Assert (Nlo.Value = Bc.Nth_Prime_Lower (2 * Ns (J)).Value
                 and then Nhi.Value
                          = 346 * Bc.Nth_Prime_Upper (3 * Ns (J)).Value / 512,
                 "nth ramanujan bounds of PP.pm above the native index");
         Nlo := Fb.Nth_Lucky_Lower (Ns (J));
         Nap := Fb.Nth_Lucky_Approx (Ns (J));
         Nhi := Fb.Nth_Lucky_Upper (Ns (J));
         Assert (Nlo.Value < Nap.Value and then Nap.Value < Nhi.Value,
                 "nth lucky lower < approx < upper");
         --  The twin count at the nth twin estimate is N to 12 digits.
         R := Fb.Twin_Prime_Count_Approx
           (Fb.Nth_Twin_Prime_Approx (Ns (J)).Value) - Ns (J);
         Assert ((if R < 0 then -R else R) * Small (10) ** 12 <= Ns (J),
                 "twin count at the nth twin estimate");
         R := Fb.Semiprime_Count_Approx
           (Fb.Nth_Semiprime_Approx (Ns (J)).Value) - Ns (J);
         Assert ((if R < 0 then -R else R) * 10 <= Ns (J),
                 "semiprime count at the nth semiprime estimate");
      end loop;
      for J in 1 .. 3 loop
         R := (case J is when 1 => Two ** 64, when 2 => Two ** 65,
                         when others => V ("100000000000000000000"));
         Lo := Fb.Lucky_Count_Lower (R);
         Ap := Fb.Lucky_Count_Approx (R);
         Hi := Fb.Lucky_Count_Upper (R);
         Assert (Lo <= Ap and then Ap <= Hi, "lucky count lower <= upper");
      end loop;
      --  The search definition of lucky_count_upper (whose range ends at
      --  the simple upper count bound of PP.pm) and of the ramanujan count
      --  bounds above U64.
      R := Fb.Lucky_Count_Upper (Two ** 65);
      Assert (Fb.Nth_Lucky_Lower (R - 1).Value < Two ** 65,
              "lucky count upper is the search of nth_lucky_lower");
      R := Fb.Ramanujan_Prime_Count_Lower (Two ** 65);
      Assert (Fb.Nth_Ramanujan_Prime_Upper (R).Value < Two ** 65
              and then Fb.Nth_Ramanujan_Prime_Upper (R + 1).Value
                       >= Two ** 65,
              "ramanujan count lower is the search of the nth upper bound");
      --  The native maximum indices take the C code, the next index PP.pm.
      Assert (Fb.Nth_Lucky_Approx (Max_Lucky).Value
              = To_Big (Nf.Nth_Lucky_Approx (To_U64 (Max_Lucky)).Value)
              and then Fb.Nth_Lucky_Upper (Max_Lucky).Value
                       = To_Big (Nf.Nth_Lucky_Upper (To_U64 (Max_Lucky))
                                   .Value),
              "nth lucky up to MPU_MAX_LUCKY_IDX is native");
      Assert (Fb.Nth_Lucky_Approx (Max_Lucky + 1).Value >= Two ** 64,
              "nth lucky above the native index is the PP.pm double");
      Assert (Fb.Nth_Ramanujan_Prime_Lower (Max_Ramanujan).Value
              = To_Big (Nf.Nth_Ramanujan_Prime_Lower
                          (To_U64 (Max_Ramanujan)).Value)
              and then Fb.Nth_Twin_Prime_Approx (Max_Ramanujan).Value
                       = To_Big (Nf.Nth_Twin_Prime_Approx
                                   (To_U64 (Max_Ramanujan)).Value),
              "nth ramanujan and twin up to the native index are native");
      Assert (Fb.Nth_Semiprime_Approx (Max_Semi).Value
              = To_Big (Nf.Nth_Semiprime_Approx (To_U64 (Max_Semi)).Value)
              and then Fb.Semiprime_Count_Approx (Two ** 64 - 1)
                       = To_Big (Nf.Semiprime_Count_Approx
                                   (Math_Prime_Util.U64'Last))
              and then Fb.Twin_Prime_Count_Approx (Two ** 64 - 1)
                       = To_Big (Nf.Twin_Prime_Count_Approx
                                   (Math_Prime_Util.U64'Last))
              and then Fb.Lucky_Count_Lower (Two ** 64 - 1)
                       = To_Big (Nf.Lucky_Count_Lower
                                   (Math_Prime_Util.U64'Last))
              and then Fb.Ramanujan_Prime_Count_Upper (Two ** 64 - 1)
                       = To_Big (Nf.Ramanujan_Prime_Count_Upper
                                   (Math_Prime_Util.U64'Last)),
              "native semiprime, twin, lucky and ramanujan forms in U64");
      --  inverse_li: the C code up to 10**12, the fixed-point search
      --  above, which agrees with it where doubles still hold the value.
      for E in 1 .. 12 loop
         R := Small (10) ** E + 12_345;
         Assert (Fb.Inverse_Li (R)
                 = To_Big (Math_Prime_Util.U64
                             (Nr.Inverse_Li (Long_Float (To_U64 (R))))),
                 "inverse li agrees with the C code");
      end loop;
      Lo := Fb.Inverse_Li (Small (10) ** 12);
      Hi := Fb.Inverse_Li (Small (10) ** 12 + 1);
      --  li (T) grows by one per ln T (about 31.03 here) of T.
      Assert (Hi - Lo >= 31 and then Hi - Lo <= 32,
              "inverse li steps by ln T across 10**12");
      Assert (Fb.Inverse_Li (Two ** 64) < Fb.Inverse_Li (Two ** 64 + 1)
              and then Fb.Inverse_Li (Two ** 64 + 1)
                       - Fb.Inverse_Li (Two ** 64) <= 49,
              "inverse li is increasing with steps of about ln T");
   end Bounds_Cross_Checks;
   --  Edges of the seventeen functions: index zero, small arguments, the
   --  death of the lucky count search and the contracts.
   procedure Bounds_Edges;
   procedure Bounds_Edges is
      Two_70 : constant BI.Big_Integer := V ("1180591620717411303424");
      function Lucky_Above_70 return Boolean is
        (Fb.Lucky_Count_Lower (Two_70) > 0);
      function Negative_Inverse return Boolean is
        (Fb.Inverse_Li (V ("-1")) > 0);
      function Negative_Lucky return Boolean is
        (Fb.Nth_Lucky_Upper (V ("-1")).Defined);
      function Negative_Ramanujan return Boolean is
        (Fb.Ramanujan_Prime_Count_Approx (V ("-3")) > 0);
      function Negative_Twin return Boolean is
        (Fb.Nth_Twin_Prime_Approx (V ("-2")).Defined);
      Small_Li : constant array (0 .. 5) of Natural := [0, 2, 3, 5, 6, 8];
   begin
      Assert (not Fb.Nth_Lucky_Approx (0).Defined
              and then not Fb.Nth_Lucky_Lower (0).Defined
              and then not Fb.Nth_Lucky_Upper (0).Defined
              and then not Fb.Nth_Ramanujan_Prime_Approx (0).Defined
              and then not Fb.Nth_Ramanujan_Prime_Lower (0).Defined
              and then not Fb.Nth_Ramanujan_Prime_Upper (0).Defined
              and then not Fb.Nth_Semiprime_Approx (0).Defined
              and then not Fb.Nth_Twin_Prime_Approx (0).Defined,
              "index 0 of the seventeen functions is undefined");
      for I in Small_Li'Range loop
         Assert (Fb.Inverse_Li (Small (I)) = Small (Small_Li (I)),
                 "inverse li of zero to five");
      end loop;
      Assert (Optional_Image (Fb.Nth_Lucky_Approx (1)) = "1"
              and then Optional_Image (Fb.Nth_Ramanujan_Prime_Upper (1)) = "2"
              and then Optional_Image (Fb.Nth_Ramanujan_Prime_Lower (2))
                       = "11"
              and then Optional_Image (Fb.Nth_Semiprime_Approx (1)) = "4"
              and then Optional_Image (Fb.Nth_Twin_Prime_Approx (1)) = "3",
              "first lucky, ramanujan, semiprime and twin values");
      Assert (Image (Fb.Lucky_Count_Approx (0)) = "0"
              and then Image (Fb.Lucky_Count_Upper (10)) = "4"
              and then Image (Fb.Ramanujan_Prime_Count_Lower (1)) = "0"
              and then Image (Fb.Semiprime_Count_Approx (3)) = "0"
              and then Image (Fb.Twin_Prime_Count_Approx (2)) = "0",
              "counts of small arguments");
      Assert (Raises_Contract (Lucky_Above_70'Access),
              "lucky count search above 2**64 dies as in PP.pm");
      Assert (Raises_Contract (Negative_Inverse'Access),
              "negative inverse li argument");
      Assert (Raises_Contract (Negative_Lucky'Access), "negative lucky index");
      Assert (Raises_Contract (Negative_Ramanujan'Access),
              "negative ramanujan count argument");
      Assert (Raises_Contract (Negative_Twin'Access), "negative twin index");
   end Bounds_Edges;
   --  Orders of the bounds and estimates, the native dispatch and the
   --  reductions by powers of two.
   procedure Cross_Checks (T : in out Test_Case'Class);
   procedure Cross_Checks (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Two : constant BI.Big_Integer := Small (2);
      Ks : constant array (1 .. 7) of Natural := [3, 4, 5, 6, 8, 13, 20];
      Ns : constant array (1 .. 4) of BI.Big_Integer :=
        [Two ** 64, Two ** 64 + 1, V ("10000000000000000000000000"),
         Two ** 100];
      Kn : BI.Big_Integer;
      Lo, Ap, Hi : BI.Big_Integer;
      Nlo, Nap, Nhi : Optional_Big;
   begin
      Assert (T.Name /= null, "named family bounds cross checks");
      --  Count estimates lie between the count bounds.
      for I in Ks'Range loop
         Kn := Small (Ks (I));
         for J in Ns'Range loop
            Lo := Fb.Almost_Prime_Count_Lower (Kn, Ns (J));
            Ap := Fb.Almost_Prime_Count_Approx (Kn, Ns (J));
            Hi := Fb.Almost_Prime_Count_Upper (Kn, Ns (J));
            Assert (Lo > 0 and then Lo <= Ap and then Ap <= Hi,
                    "count lower <= approx <= upper");
            Assert (Fb.Almost_Prime_Count_Lower (Kn, 2 * Ns (J)) >= Lo,
                    "the count lower bound grows with N");
         end loop;
      end loop;
      --  Nth estimates lie between the nth bounds, and bound the counts.
      for I in 6 .. 7 loop
         Kn := Small (Ks (I));
         for J in Ns'Range loop
            Nlo := Fb.Nth_Almost_Prime_Lower (Kn, Ns (J));
            Nap := Fb.Nth_Almost_Prime_Approx (Kn, Ns (J));
            Nhi := Fb.Nth_Almost_Prime_Upper (Kn, Ns (J));
            Assert (Nlo.Defined and then Nap.Defined and then Nhi.Defined,
                    "nth values defined");
            Assert (Nlo.Value <= Nap.Value and then Nap.Value <= Nhi.Value,
                    "nth lower <= approx <= upper");
            Assert (Fb.Almost_Prime_Count_Upper (Kn, Nlo.Value) >= Ns (J)
                    and then Fb.Almost_Prime_Count_Upper (Kn, Nlo.Value - 1)
                             < Ns (J),
                    "nth lower is the least value of the count upper bound");
            Assert (Fb.Almost_Prime_Count_Lower (Kn, Nhi.Value) >= Ns (J),
                    "nth upper reaches the count lower bound");
         end loop;
      end loop;
      --  The native range is the C form of the native package.
      for K in 2 .. 8 loop
         for E in 20 .. 63 loop
            declare
               N : constant Math_Prime_Util.U64 := 2 ** E + 12_345;
               Nb : constant BI.Big_Integer := To_Big (N);
               Kb : constant BI.Big_Integer := Small (K);
               R : constant Math_Prime_Util.Int.Optional_U64 :=
                 Nf.Nth_Almost_Prime_Lower (K, N / 1_000);
            begin
               Assert (Fb.Almost_Prime_Count_Lower (Kb, Nb)
                       = To_Big (Nf.Almost_Prime_Count_Lower (K, N))
                       and then Fb.Almost_Prime_Count_Upper (Kb, Nb)
                                = To_Big (Nf.Almost_Prime_Count_Upper (K, N))
                       and then Fb.Almost_Prime_Count_Approx (Kb, Nb)
                                = To_Big (Nf.Almost_Prime_Count_Approx (K, N)),
                       "native counts below 2**64");
               if R.Defined and then R.Value /= 0 then
                  Assert (Fb.Nth_Almost_Prime_Lower (Kb, Nb / 1_000).Value
                          = To_Big (R.Value), "native nth below the maximum");
               end if;
            end;
         end loop;
      end loop;
      --  The reductions of K and N by powers of two.
      Assert (Fb.Almost_Prime_Count_Lower (Small (45), Two ** 70)
              = Fb.Almost_Prime_Count_Lower (Small (44), Two ** 69),
              "count reduction by a power of two");
      Assert (Fb.Almost_Prime_Count_Upper (Small (45), Two ** 70)
              = Fb.Almost_Prime_Count_Upper (Small (44), Two ** 69),
              "count upper reduction by a power of two");
      Assert (Fb.Nth_Almost_Prime_Upper (Small (70), Small (1000)).Value
              = Fb.Nth_Almost_Prime_Upper (Small (13), Small (1000)).Value
                * Two ** 57, "nth reduction by a power of two");
      Assert (Fb.Nth_Almost_Prime_Approx (Small (70), Small (1000)).Value
              = Fb.Nth_Almost_Prime_Approx (Small (13), Small (1000)).Value
                * Two ** 57, "nth estimate reduction by a power of two");
      --  Powers: the perfect power count is exact, 2**64 is one more
      --  perfect power, and the prime power bounds are ordered.
      Assert (Fb.Perfect_Power_Count_Approx (Two ** 64)
              = To_Big (Np.Perfect_Power_Count (Math_Prime_Util.U64'Last)) + 1,
              "2**64 is the next perfect power");
      for J in Ns'Range loop
         Lo := Fb.Perfect_Power_Count_Lower (Ns (J));
         Assert (Lo = Fb.Perfect_Power_Count_Approx (Ns (J))
                 and then Lo = Fb.Perfect_Power_Count_Upper (Ns (J)),
                 "perfect power counts are the exact count");
         Lo := Fb.Prime_Power_Count_Lower (Ns (J));
         Ap := Fb.Prime_Power_Count_Approx (Ns (J));
         Hi := Fb.Prime_Power_Count_Upper (Ns (J));
         Assert (Lo > Bc.Prime_Count_Lower (Ns (J)) and then Lo <= Ap
                 and then Ap <= Hi,
                 "prime power count lower <= approx <= upper");
         Nlo := Fb.Nth_Perfect_Power_Lower (Ns (J));
         Nap := Fb.Nth_Perfect_Power_Approx (Ns (J));
         Nhi := Fb.Nth_Perfect_Power_Upper (Ns (J));
         --  PP.pm puts the estimate above the upper bound at 2**100.
         Assert (Nlo.Value <= Nap.Value and then Nlo.Value <= Nhi.Value,
                 "nth perfect power lower <= approx and lower <= upper");
         --  The exact count at the estimate is within 10**-6 of N.
         Ap := Fb.Perfect_Power_Count_Approx (Nap.Value) - Ns (J);
         Assert ((if Ap < 0 then -Ap else Ap) * 1_000_000 <= Ns (J),
                 "the count at the nth perfect power estimate is near N");
      end loop;
      --  The native range is the C form of the native package.
      for E in 3 .. 32 loop
         declare
            N : constant Math_Prime_Util.U64 := 2 ** E - 3;
            Nb : constant BI.Big_Integer := To_Big (N);
         begin
            Assert (Fb.Nth_Perfect_Power_Lower (Nb).Value
                    = To_Big (Np.Nth_Perfect_Power_Lower (N).Value)
                    and then Fb.Nth_Perfect_Power_Upper (Nb).Value
                             = To_Big (Np.Nth_Perfect_Power_Upper (N).Value)
                    and then Fb.Nth_Perfect_Power_Approx (Nb).Value
                             = To_Big (Np.Nth_Perfect_Power_Approx (N).Value),
                    "native nth perfect power up to the native index");
            Assert (Fb.Nth_Prime_Power_Lower (Nb).Value
                    = To_Big (Np.Nth_Prime_Power_Lower (N).Value)
                    and then Fb.Nth_Prime_Power_Upper (Nb).Value
                             = To_Big (Np.Nth_Prime_Power_Upper (N).Value)
                    and then Fb.Nth_Prime_Power_Approx (Nb).Value
                             = To_Big (Np.Nth_Prime_Power_Approx (N).Value),
                    "native nth prime power");
         end;
      end loop;
      for E in 20 .. 63 loop
         declare
            N : constant Math_Prime_Util.U64 := 2 ** E + 777;
            Nb : constant BI.Big_Integer := To_Big (N);
         begin
            Assert (Fb.Prime_Power_Count_Lower (Nb)
                    = To_Big (Np.Prime_Power_Count_Lower (N))
                    and then Fb.Perfect_Power_Count_Upper (Nb)
                             = To_Big (Np.Perfect_Power_Count (N)),
                    "native power counts below 2**64");
         end;
      end loop;
      Bounds_Cross_Checks;
      Ada.Text_IO.Put_Line
        ("timing cross checks seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start))
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the cross checks stay under one minute");
   end Cross_Checks;
   --  Edges of the twelve power functions: index zero, the small tables,
   --  the native limits, the NaN of PP.pm and the contracts.
   procedure Power_Edges;
   procedure Power_Edges is
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      Past_Index : constant BI.Big_Integer :=
        To_Big (Np.Max_Prime_Index) + 1;
      Lo, Ap, Hi : Optional_Big;
      function Negative_Count return Boolean is
        (Fb.Prime_Power_Count_Lower (V ("-1")) > 0);
      function Negative_Perfect return Boolean is
        (Fb.Perfect_Power_Count_Upper (V ("-5")) > 0);
      function Negative_Nth return Boolean is
        (Fb.Nth_Perfect_Power_Approx (V ("-1")).Defined);
      function Negative_Nth_Prime return Boolean is
        (Fb.Nth_Prime_Power_Upper (V ("-2")).Defined);
      function Nan_Lower return Boolean is
        (Fb.Nth_Prime_Power_Lower (Two_64).Defined);
      Nan_Raised : Boolean := False;
   begin
      Assert (not Fb.Nth_Perfect_Power_Approx (0).Defined
              and then not Fb.Nth_Perfect_Power_Lower (0).Defined
              and then not Fb.Nth_Perfect_Power_Upper (0).Defined
              and then not Fb.Nth_Prime_Power_Approx (0).Defined
              and then not Fb.Nth_Prime_Power_Lower (0).Defined
              and then not Fb.Nth_Prime_Power_Upper (0).Defined,
              "power index 0 is undefined");
      for I in Math_Prime_Util.U64 range 1 .. 9 loop
         Assert (Fb.Nth_Perfect_Power_Lower (To_Big (I)).Value
                 = To_Big (Np.Nth_Perfect_Power_Lower (I).Value)
                 and then Fb.Nth_Prime_Power_Upper (To_Big (I)).Value
                          = To_Big (Np.Nth_Prime_Power_Upper (I).Value),
                 "small indices take the C code as XS.xs does");
      end loop;
      Assert (Optional_Image (Fb.Nth_Perfect_Power_Upper (1)) = "1"
              and then Optional_Image (Fb.Nth_Prime_Power_Approx (1)) = "2",
              "first perfect power and first prime power");
      Assert (Image (Fb.Perfect_Power_Count_Approx (0)) = "0"
              and then Image (Fb.Perfect_Power_Count_Lower (1)) = "1"
              and then Image (Fb.Prime_Power_Count_Upper (1)) = "0"
              and then Image (Fb.Prime_Power_Count_Approx (5)) = "4",
              "power counts of small arguments");
      --  An index just above 2**32 takes the Math::BigFloat formulas.
      Assert (Fb.Nth_Perfect_Power_Lower (V ("4294967297")).Value
              <= Fb.Nth_Perfect_Power_Upper (V ("4294967297")).Value,
              "perfect power formulas above 2**32");
      --  Past the native index of the prime powers, nth_prime_lower is
      --  still native and the PP.pm search runs.
      Lo := Fb.Nth_Prime_Power_Lower (Past_Index);
      Ap := Fb.Nth_Prime_Power_Approx (Past_Index);
      Hi := Fb.Nth_Prime_Power_Upper (Past_Index);
      Assert (Lo.Value <= Ap.Value and then Ap.Value <= Hi.Value
              and then Lo.Value > To_Big (Math_Prime_Util.U64'Last / 2),
              "prime power search past the native index");
      begin
         Nan_Raised := Nan_Lower;
      exception
         when Fb.Not_A_Number =>
            Nan_Raised := True;
      end;
      Assert (Nan_Raised,
              "PP.pm NaN of nth_prime_power_lower above the native index");
      Assert (Raises_Contract (Negative_Count'Access), "negative power count");
      Assert (Raises_Contract (Negative_Perfect'Access),
              "negative perfect power count");
      Assert (Raises_Contract (Negative_Nth'Access), "negative power index");
      Assert (Raises_Contract (Negative_Nth_Prime'Access),
              "negative prime power index");
   end Power_Edges;
   procedure Edges (T : in out Test_Case'Class);
   procedure Edges (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Two_64 : constant BI.Big_Integer := V ("18446744073709551616");
      Two_70 : constant BI.Big_Integer := V ("1180591620717411303424");
      function Negative_K return Boolean is
        (Fb.Almost_Prime_Count_Lower (V ("-1"), V ("10")) > 0);
      function Negative_N return Boolean is
        (Fb.Almost_Prime_Count_Approx (V ("3"), V ("-10")) > 0);
      function Negative_Index return Boolean is
        (Fb.Nth_Almost_Prime_Upper (V ("3"), V ("-1")).Defined);
      function Huge_K return Boolean is
        (Fb.Nth_Almost_Prime_Lower (V ("100001"), V ("5")).Defined);
      function Step_Above_64 return Boolean is
        (Fb.Nth_Almost_Prime_Upper (V ("3"), Two_70).Defined);
      function Estimate_Above_64 return Boolean is
        (Fb.Nth_Almost_Prime_Approx (V ("8"), Two_64).Defined);
   begin
      Assert (T.Name /= null, "named family bounds edges");
      --  Undefined results and K of zero.
      for K in 0 .. 3 loop
         Assert (not Fb.Nth_Almost_Prime_Approx (Small (K), 0).Defined
                 and then not Fb.Nth_Almost_Prime_Lower (Small (K), 0).Defined
                 and then not Fb.Nth_Almost_Prime_Upper (Small (K), 0)
                                .Defined, "index 0 is undefined");
      end loop;
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (0, 1)) = "1",
              "k=0 index 1");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Upper (0, 2)) = "undef",
              "k=0 index 2 in the native range");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Approx (0, Two_64))
              = "undef", "k=0 estimate above U64");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (0, Two_64)) = "0",
              "k=0 bound above U64 is zero as in PP.pm");
      Assert (Image (Fb.Almost_Prime_Count_Approx (0, Two_64)) = "1",
              "k=0 count");
      Assert (Image (Fb.Almost_Prime_Count_Lower (0, 0)) = "0",
              "k=0 count of zero");
      --  First values and small indices.
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Approx (5, 1)) = "32",
              "index 1 is 2**K");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Lower (2, 7)) = "21",
              "seventh semiprime");
      Assert (Optional_Image (Fb.Nth_Almost_Prime_Upper (70, 3))
              = Image (18 * Small (2) ** 67),
              "small index of K above 63");
      --  Counts below 2**K and K of one and two above U64.
      Assert (Image (Fb.Almost_Prime_Count_Lower (5, 31)) = "0",
              "below 2**K in the native range");
      Assert (Image (Fb.Almost_Prime_Count_Upper (70, Two_70 - 1)) = "0",
              "below 2**K above U64");
      Assert (Fb.Almost_Prime_Count_Approx (1, Two_70)
              = Bc.Prime_Count_Approx (Two_70), "K of one is prime_count");
      Assert (Fb.Almost_Prime_Count_Lower (1, Two_70)
              = Bc.Prime_Count_Lower (Two_70), "K of one lower");
      Assert (Fb.Almost_Prime_Count_Upper (1, Two_70)
              = Bc.Prime_Count_Upper (Two_70), "K of one upper");
      Assert (Fb.Nth_Almost_Prime_Lower (1, Two_70)
              = Bc.Nth_Prime_Lower (Two_70), "K of one nth lower");
      Assert (Fb.Almost_Prime_Count_Approx (2, Two_70) > 0
              and then Fb.Almost_Prime_Count_Approx (2, Two_70)
                       < Fb.Almost_Prime_Count_Approx (2, 2 * Two_70),
              "K of two estimate above U64");
      Assert (Fb.Nth_Almost_Prime_Approx (2, Two_70).Value > Two_70,
              "K of two nth estimate above U64");
      --  Contract failures and the deaths of PP.pm.
      Assert (Raises_Contract (Negative_K'Access), "negative K");
      Assert (Raises_Contract (Negative_N'Access), "negative N");
      Assert (Raises_Contract (Negative_Index'Access), "negative index");
      Assert (Raises_Contract (Huge_K'Access), "K above K_Limit");
      Assert (Raises_Contract (Step_Above_64'Access),
              "search step above 2**64");
      Assert (Raises_Contract (Estimate_Above_64'Access),
              "estimate between bounds that die");
      Power_Edges;
      Bounds_Edges;
      Ada.Text_IO.Put_Line
        ("timing edges seconds="
         & Duration'Image (Test_Timing.Wall_Seconds (Start))
         & " processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the edge checks stay under one minute");
   end Edges;
   overriding function Name (T : Bounds_Case) return AUnit.Message_String
   is (AUnit.Format ("Big family bounds"));
   overriding procedure Register_Tests (T : in out Bounds_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Cross_Checks'Access, "cross checks");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Bounds_Case));
      return Result;
   end Suite;
end Compat_Big_Family_Bounds;
