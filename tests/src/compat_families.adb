with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Containers;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Families;
with Math_Prime_Util.Goldbach;
with Math_Prime_Util.Int;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

package body Compat_Families is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use type U64;
   use type Int.I128;
   use Math_Prime_Util.Families;
   use Math_Prime_Util.Goldbach;
   use type Ada.Containers.Count_Type;
   use type Math_Prime_Util.Primality.Prime_Result;
   type Families_Case is new Test_Case with null record;
   type Families_Case_Access is access all Families_Case;
   overriding function Name (T : Families_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Families_Case);
   overriding function Name (T : Families_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Families");
   end Name;

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (N), Ada.Strings.Both));
   function Image (N : Int.Optional_U64) return String is
     (if N.Defined then Image (N.Value) else "undef");

   procedure Replay (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("families"), Func);
      N : U64;
      Signed_N, B : Int.I128;
      K : U64;
      Got : Unbounded_String;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         Signed_N := Int.I128'Value (To_String (C.Args (1)));
         N := U64 (abs Signed_N);
         Got := Null_Unbounded_String;
         if Func = "next_chen_prime" then
            Got := To_Unbounded_String (Image (Next_Chen_Prime (N)));
         elsif Func = "is_gaussian_prime" then
            B := Int.I128'Value (To_String (C.Args (2)));
            --  XS.xs encodes this predicate as 2 for a proven prime.
            Got := To_Unbounded_String
              ((if Is_Gaussian_Prime (Signed_N, B) then "2" else "0"));
         elsif Func = "is_sum_of_squares" then
            K := (if Natural (C.Args.Length) = 1 then 2
                  else U64'Value (To_String (C.Args (2))));
            Got := To_Unbounded_String
              ((if Is_Sum_Of_Squares (Signed_N, K) then "1" else "0"));
         elsif Func = "lucky_numbers" or else Func = "ramanujan_primes"
           or else Func = "twin_primes" or else Func = "semi_primes"
         then
            declare
               --  Both native vector instances use Natural indices and U64.
               procedure Append_Value (Value : U64) is
               begin
                  if Length (Got) > 0 then
                     Append (Got, " ");
                  end if;
                  Append (Got, Image (Value));
               end Append_Value;
               High : constant U64 :=
                 (if Natural (C.Args.Length) = 1 then N
                  else U64'Value (To_String (C.Args (2))));
               Low : constant U64 :=
                 (if Natural (C.Args.Length) = 1 then 0 else N);
            begin
               if Func /= "ramanujan_primes" then
                  declare
                     V : constant Lucky_Vectors.Vector :=
                       (if Func = "twin_primes" then Twin_Primes (Low, High)
                        elsif Func = "semi_primes" then Semi_Primes (Low, High)
                        else Lucky_Numbers (Low, High));
                  begin
                     for I in V.First_Index .. V.Last_Index loop
                        Append_Value (V.Element (I));
                     end loop;
                  end;
               else
                  declare
                     V : constant Sieve.Prime_Vectors.Vector :=
                       Ramanujan_Primes (Low, High);
                  begin
                     for I in V.First_Index .. V.Last_Index loop
                        Append_Value (V.Element (I));
                     end loop;
                  end;
               end if;
               if Length (Got) = 0 then
                  Got := To_Unbounded_String ("undef");
               end if;
            end;
         elsif Func = "twin_prime_count" then
            Got := To_Unbounded_String
              (Image ((if Natural (C.Args.Length) = 1 then Twin_Prime_Count (N)
                       else Twin_Prime_Count
                         (N, U64'Value (To_String (C.Args (2)))))));
         elsif Func = "semiprime_count" then
            Got := To_Unbounded_String
              (Image ((if Natural (C.Args.Length) = 1 then Semiprime_Count (N)
                       else Semiprime_Count
                         (N, U64'Value (To_String (C.Args (2)))))));
         elsif Func = "twin_prime_count_approx" then
            Got := To_Unbounded_String (Image (Twin_Prime_Count_Approx (N)));
         elsif Func = "semiprime_count_approx" then
            Got := To_Unbounded_String (Image (Semiprime_Count_Approx (N)));
         elsif Func = "nth_twin_prime" then
            Got := To_Unbounded_String (Image (Nth_Twin_Prime (N)));
         elsif Func = "nth_twin_prime_approx" then
            Got := To_Unbounded_String (Image (Nth_Twin_Prime_Approx (N)));
         elsif Func = "nth_semiprime" then
            Got := To_Unbounded_String (Image (Nth_Semiprime (N)));
         elsif Func = "nth_semiprime_approx" then
            Got := To_Unbounded_String (Image (Nth_Semiprime_Approx (N)));
         elsif Func = "is_ramanujan_prime" then
            Got := To_Unbounded_String
              ((if Is_Ramanujan_Prime (N) then "1" else "0"));
         --  ramanujan_primes (families.tsv line 1242) and
         --  ramanujan_prime_count (lines 2661 and 2662) replay the XS
         --  values, which PP gets wrong for the bounds 2 and 3
         --  (docs/upstream-findings.md finding 4).
         elsif Func = "ramanujan_prime_count" then
            Got := To_Unbounded_String
              (Image ((if Natural (C.Args.Length) = 1 then
                          Ramanujan_Prime_Count (N)
                       else Ramanujan_Prime_Count
                         (N, U64'Value (To_String (C.Args (2)))))));
         elsif Func = "ramanujan_prime_count_lower" then
            Got := To_Unbounded_String
              (Image (Ramanujan_Prime_Count_Lower (N)));
         elsif Func = "ramanujan_prime_count_upper" then
            Got := To_Unbounded_String
              (Image (Ramanujan_Prime_Count_Upper (N)));
         elsif Func = "ramanujan_prime_count_approx" then
            Got := To_Unbounded_String
              (Image (Ramanujan_Prime_Count_Approx (N)));
         elsif Func = "nth_ramanujan_prime" then
            Got := To_Unbounded_String (Image (Nth_Ramanujan_Prime (N)));
         elsif Func = "nth_ramanujan_prime_lower" then
            Got := To_Unbounded_String (Image (Nth_Ramanujan_Prime_Lower (N)));
         elsif Func = "nth_ramanujan_prime_upper" then
            Got := To_Unbounded_String (Image (Nth_Ramanujan_Prime_Upper (N)));
         elsif Func = "nth_ramanujan_prime_approx" then
            Got := To_Unbounded_String
              (Image (Nth_Ramanujan_Prime_Approx (N)));
         elsif Func = "is_lucky" then
            Got := To_Unbounded_String ((if Is_Lucky (N) then "1" else "0"));
         elsif Func = "lucky_count" then
            Got := To_Unbounded_String
              (Image ((if Natural (C.Args.Length) = 1 then Lucky_Count (N)
                       else Lucky_Count
                         (N, U64'Value (To_String (C.Args (2)))))));
         elsif Func = "lucky_count_approx" then
            Got := To_Unbounded_String (Image (Lucky_Count_Approx (N)));
         elsif Func = "lucky_count_lower" then
            Got := To_Unbounded_String (Image (Lucky_Count_Lower (N)));
         elsif Func = "lucky_count_upper" then
            Got := To_Unbounded_String (Image (Lucky_Count_Upper (N)));
         elsif Func = "nth_lucky" then
            Got := To_Unbounded_String (Image (Nth_Lucky (N)));
         elsif Func = "nth_lucky_approx" then
            Got := To_Unbounded_String (Image (Nth_Lucky_Approx (N)));
         elsif Func = "nth_lucky_lower" then
            Got := To_Unbounded_String (Image (Nth_Lucky_Lower (N)));
         elsif Func = "nth_lucky_upper" then
            Got := To_Unbounded_String (Image (Nth_Lucky_Upper (N)));
         end if;
         if N = U64'Last and then
           (Func = "ramanujan_prime_count_lower" or else
            Func = "ramanujan_prime_count_upper")
         then
            --  Native_Max_Li_Precision: Count's extended-precision Li
            --  differs from MPU's series at this endpoint. Skip exact
            --  equality for families.tsv 2624/2641; retain a 16-unit check.
            --  See docs/upstream-findings.md, Ada native Li precision.
            declare
               Actual : constant U64 := U64'Value (To_String (Got));
               Expected : constant U64 := U64'Value (To_String (C.Result));
            begin
               AUnit.Assertions.Assert
                 (U64'Max (Actual, Expected) - U64'Min (Actual, Expected)
                    <= 16, "Native_Max_Li_Precision " & Func);
            end;
         else
            AUnit.Assertions.Assert
              (Got = C.Result, Func & " line" & C.Line_Number'Image &
               " expected " & To_String (C.Result) &
               " got " & To_String (Got));
         end if;
      end loop;
   end Replay;

   procedure Test_Next_Chen_Prime (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("next_chen_prime");
      AUnit.Assertions.Assert
        (not Next_Chen_Prime (18_446_744_073_709_551_437).Defined,
         "last Chen prime");
      AUnit.Assertions.Assert
        (not Next_Chen_Prime (U64'Last).Defined, "Chen native limit");
   end Test_Next_Chen_Prime;

   procedure Test_Is_Gaussian_Prime (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_gaussian_prime");
   end Test_Is_Gaussian_Prime;

   procedure Test_Is_Sum_Of_Squares (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_sum_of_squares");
   end Test_Is_Sum_Of_Squares;

   function Wide_Image (N : U128) return String is
     (Ada.Strings.Fixed.Trim (U128'Image (N), Ada.Strings.Both));

   --  Native_Input_Only: skip named bigint inputs in is_powerful,
   --  powerful_count and powerfree_part; replayed by compat_big_native_wide_2.
   --  Native_Result_Only: nth_powerful(11938036,3) exceeds U64; assert
   --  undefined below instead of comparing MPU's bigint fallback.
   procedure Replay_Powers (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("families"), Func);
      N, K, High, Expected : U64;
      Got : Unbounded_String;
      Negative, Native, Skip : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         declare
            Arg : constant String := To_String (C.Args (1));
         begin
            Negative := Arg (Arg'First) = '-';
            Native := Parse_U64
              ((if Negative then Arg (Arg'First + 1 .. Arg'Last) else Arg), N);
         end;
         K := 2;
         Skip := not Native;
         if not Native then
            AUnit.Assertions.Assert
              (Func = "is_powerful" or else Func = "powerful_count"
               or else Func = "powerfree_part", "unexpected bigint input");
         end if;
         if Native then
            if Natural (C.Args.Length) >= 2 then
               if not Parse_U64 (To_String (C.Args (2)), K) then
                  --  Negative_Exponent: unsigned Ada types reject -1 before
                  --  entry. The fixture's ERROR is the equivalent boundary.
                  AUnit.Assertions.Assert (C.Error, "negative exponent");
                  Skip := True;
               end if;
            end if;
            if K > Powerfree_Exponent'Last and then
              (Func = "is_powerfree" or else Func = "powerfree_count"
               or else Func = "powerfree_sum" or else Func = "powerfree_part"
               or else Func = "powerfree_part_sum" or else
               Func = "nth_powerfree")
            then
               --  Exponent_Constraint: the subtype enforces UINT32_MAX.
               begin
                  Got := To_Unbounded_String (Image (Powerfree_Count (N, K)));
                  AUnit.Assertions.Assert (False, "exponent accepted");
               exception
                  when Constraint_Error =>
                     AUnit.Assertions.Assert (C.Error, "exponent error row");
               end;
               Skip := True;
            end if;
            if Negative and then Func = "nth_powerfree" then
               --  Negative_Index: a U64 index cannot represent this input.
               AUnit.Assertions.Assert (C.Error, "negative index");
               Skip := True;
            end if;
         end if;
         if not Skip then
            if Func = "powerful_numbers" then
               High := (if Natural (C.Args.Length) = 1 then N else K);
               K := 2;
               if Natural (C.Args.Length) >= 3 then
                  if not Parse_U64 (To_String (C.Args (3)), K) then
                     --  Negative_List_Exponent: Ada rejects this at the
                     --  unsigned argument boundary, like the XS wrapper.
                     AUnit.Assertions.Assert
                       (C.Error, "negative list exponent");
                     Skip := True;
                  end if;
               end if;
               Got := Null_Unbounded_String;
               declare
                  Values : constant Family_Vectors.Vector :=
                    (if Skip then Family_Vectors.Empty_Vector else
                       Powerful_Numbers
                         ((if Natural (C.Args.Length) = 1 then 1 else N),
                          High, K));
               begin
                  for I in Values.First_Index .. Values.Last_Index loop
                     if Length (Got) > 0 then
                        Append (Got, " ");
                     end if;
                     Append (Got, Image (Values.Element (I)));
                  end loop;
               end;
               if Length (Got) = 0 then
                  Got := To_Unbounded_String ("undef");
               end if;
            elsif Negative and then
              (Func = "is_powerful" or else Func = "powerful_count"
               or else Func = "sumpowerful" or else Func = "powerfree_count"
               or else Func = "powerfree_sum" or else
               Func = "powerfree_part_sum")
            then
               --  Negative_Range: XS returns zero for a negative bound.
               --  Our unsigned API represents that empty prefix by zero.
               N := 0;
               Got := To_Unbounded_String
                 ((if Func = "is_powerful" then
                     (if Is_Powerful (N, K) then "1" else "0")
                   elsif Func = "powerful_count" then
                     Image (Powerful_Count (N, K))
                   elsif Func = "sumpowerful" then
                     Wide_Image (Sumpowerful (N, K))
                   elsif Func = "powerfree_count" then
                     Image (Powerfree_Count (N, K))
                   elsif Func = "powerfree_sum" then
                     Wide_Image (Powerfree_Sum (N, K))
                   else Wide_Image (Powerfree_Part_Sum (N, K))));
            elsif Func = "is_powerful" then
               Got := To_Unbounded_String
                 ((if Is_Powerful (N, K) then "1" else "0"));
            elsif Func = "powerful_count" then
               Got := To_Unbounded_String (Image (Powerful_Count (N, K)));
            elsif Func = "nth_powerful" then
               Got := To_Unbounded_String (Image (Nth_Powerful (N, K)));
               if To_String (C.Result) /= "undef" and then
                 not Parse_U64 (To_String (C.Result), Expected)
               then
                  AUnit.Assertions.Assert
                    (Got = "undef", "native nth overflow");
                  Skip := True;
               end if;
            elsif Func = "sumpowerful" then
               Got := To_Unbounded_String (Wide_Image (Sumpowerful (N, K)));
            elsif Func = "is_powerfree" then
               Got := To_Unbounded_String
                 ((if Is_Powerfree (N, K) then "1" else "0"));
            elsif Func = "powerfree_count" then
               Got := To_Unbounded_String (Image (Powerfree_Count (N, K)));
            elsif Func = "powerfree_sum" then
               Got := To_Unbounded_String (Wide_Image (Powerfree_Sum (N, K)));
            elsif Func = "powerfree_part" then
               Got := To_Unbounded_String
                 ((if Negative then "-" else "") &
                  Image (Powerfree_Part (N, K)));
            elsif Func = "powerfree_part_sum" then
               Got := To_Unbounded_String
                 (Wide_Image (Powerfree_Part_Sum (N, K)));
            elsif Func = "nth_powerfree" then
               Got := To_Unbounded_String (Image (Nth_Powerfree (N, K)));
            else
               Got := To_Unbounded_String
                 ((if Negative then "-" else "") &
                  Image (Squarefree_Kernel (N)));
            end if;
            if not Skip then
               AUnit.Assertions.Assert
                 (Got = C.Result, Func & " line" & C.Line_Number'Image &
                  " expected " & To_String (C.Result) &
                  " got " & To_String (Got));
            end if;
         end if;
      end loop;
   end Replay_Powers;

   procedure Test_Is_Powerful (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("is_powerful");
   end Test_Is_Powerful;

   procedure Test_Powerful_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerful_count");
   end Test_Powerful_Count;

   procedure Test_Nth_Powerful (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("nth_powerful");
   end Test_Nth_Powerful;

   procedure Test_Sumpowerful (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("sumpowerful");
   end Test_Sumpowerful;

   procedure Test_Powerful_Numbers (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerful_numbers");
   end Test_Powerful_Numbers;

   procedure Test_Is_Powerfree (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("is_powerfree");
   end Test_Is_Powerfree;

   procedure Test_Powerfree_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerfree_count");
   end Test_Powerfree_Count;

   procedure Test_Powerfree_Sum (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerfree_sum");
   end Test_Powerfree_Sum;

   procedure Test_Powerfree_Part (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerfree_part");
   end Test_Powerfree_Part;

   procedure Test_Powerfree_Part_Sum (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("powerfree_part_sum");
   end Test_Powerfree_Part_Sum;

   procedure Test_Nth_Powerfree (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("nth_powerfree");
   end Test_Nth_Powerfree;

   procedure Test_Squarefree_Kernel (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Powers ("squarefree_kernel");
   end Test_Squarefree_Kernel;

   procedure Test_Lucky_Numbers (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucky_numbers");
   end Test_Lucky_Numbers;

   procedure Test_Is_Lucky (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_lucky");
   end Test_Is_Lucky;

   procedure Test_Lucky_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucky_count");
   end Test_Lucky_Count;

   procedure Test_Lucky_Count_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucky_count_approx");
   end Test_Lucky_Count_Approx;

   procedure Test_Lucky_Count_Lower (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucky_count_lower");
   end Test_Lucky_Count_Lower;

   procedure Test_Lucky_Count_Upper (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("lucky_count_upper");
   end Test_Lucky_Count_Upper;

   procedure Test_Nth_Lucky (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_lucky");
   end Test_Nth_Lucky;

   procedure Test_Nth_Lucky_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_lucky_approx");
   end Test_Nth_Lucky_Approx;

   procedure Test_Nth_Lucky_Lower (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_lucky_lower");
   end Test_Nth_Lucky_Lower;

   procedure Test_Nth_Lucky_Upper (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_lucky_upper");
   end Test_Nth_Lucky_Upper;

   --  Given the committed MPU family rows, when each native list, count,
   --  or nth API runs, then its serialized result equals the fixture.
   procedure Test_Factor_Families (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      K : Natural;
      Low, High : U64;
      Actual : Unbounded_String;
      V : Family_Vectors.Vector;
      R : Int.Optional_U64;
      N : U64;
   begin
      for C of Load ("families") loop
         declare
            F : constant String := To_String (C.Func);
         begin
            if F in "almost_primes" | "omega_primes" |
              "almost_prime_count" | "omega_prime_count" |
              "nth_almost_prime" | "nth_omega_prime" |
              "almost_prime_count_lower" | "almost_prime_count_upper" |
              "almost_prime_count_approx" | "nth_almost_prime_lower" |
              "nth_almost_prime_upper" | "nth_almost_prime_approx"
            then
               if C.Error then
                  --  Negative factor counts are rejected by Ada's Natural
                  --  parameter subtype before entering the public function.
                  declare
                     Rejected : Boolean := False;
                  begin
                     begin
                        N := Almost_Prime_Count
                          (Natural'Value (To_String (C.Args (1))), 100);
                     exception
                        when Constraint_Error => Rejected := True;
                     end;
                     AUnit.Assertions.Assert (Rejected, "negative K");
                  end;
               elsif not C.Undef and then
                 (To_String (C.Result)'Length > 20 or else
                  (To_String (C.Result)'Length = 20 and then
                   To_String (C.Result) > "18446744073709551615"))
                 and then F /= "almost_primes" and then F /= "omega_primes"
               then
                  --  Native_Result_Overflow: bigint nth rows cannot be
                  --  represented by Optional_U64; test undefined below.
                  K := Natural'Value (To_String (C.Args (1)));
                  High := U64'Value (To_String (C.Args (2)));
                  R := (if F = "nth_almost_prime" then
                          Nth_Almost_Prime (K, High)
                        elsif F = "nth_almost_prime_lower" then
                          Nth_Almost_Prime_Lower (K, High)
                        elsif F = "nth_almost_prime_upper" then
                          Nth_Almost_Prime_Upper (K, High)
                        else Nth_Almost_Prime_Approx (K, High));
                  AUnit.Assertions.Assert
                    (not R.Defined, "native nth overflow");
               else
                  K := Natural'Value (To_String (C.Args (1)));
                  if not Parse_U64 (To_String (C.Args (2)), High) then
                     --  Bigint nth fixtures belong to the later bigint tier.
                     --  Their exact output exceeds the native U64 result.
                     High := 0;
                  end if;
                  Actual := Null_Unbounded_String;
                  if F in "almost_primes" | "omega_primes" then
                     Low := 1;
                     if Natural (C.Args.Length) = 3 then
                        Low := High;
                        High := U64'Value (To_String (C.Args (3)));
                     end if;
                     V := (if F = "almost_primes" then
                             Almost_Primes (K, Low, High)
                           else Omega_Primes (K, Low, High));
                     for J in V.First_Index .. V.Last_Index loop
                        if Length (Actual) > 0 then
                           Append (Actual, " ");
                        end if;
                        Append (Actual, Image (V.Element (J)));
                     end loop;
                     if V.Is_Empty then
                        Actual := To_Unbounded_String ("undef");
                     end if;
                  elsif F = "almost_prime_count_lower" then
                     Actual := To_Unbounded_String
                       (Image (Almost_Prime_Count_Lower (K, High)));
                  elsif F = "almost_prime_count_upper" then
                     Actual := To_Unbounded_String
                       (Image (Almost_Prime_Count_Upper (K, High)));
                  elsif F = "almost_prime_count_approx" then
                     Actual := To_Unbounded_String
                       (Image (Almost_Prime_Count_Approx (K, High)));
                  elsif F = "nth_almost_prime_lower" then
                     Actual := To_Unbounded_String
                       (Image (Nth_Almost_Prime_Lower (K, High)));
                  elsif F = "nth_almost_prime_upper" then
                     Actual := To_Unbounded_String
                       (Image (Nth_Almost_Prime_Upper (K, High)));
                  elsif F = "nth_almost_prime_approx" then
                     Actual := To_Unbounded_String
                       (Image (Nth_Almost_Prime_Approx (K, High)));
                  elsif F in "almost_prime_count" | "omega_prime_count" then
                     N := (if F = "almost_prime_count" then
                             Almost_Prime_Count (K, High)
                           else Omega_Prime_Count (K, High));
                     Actual := To_Unbounded_String (Image (N));
                  else
                     R := (if F = "nth_almost_prime" then
                             Nth_Almost_Prime (K, High)
                           else Nth_Omega_Prime (K, High));
                     Actual := To_Unbounded_String (Image (R));
                  end if;
                  if K = 1 and then High = U64'Last and then
                    F in "almost_prime_count_lower" |
                         "almost_prime_count_upper"
                  then
                     --  Delegated_Prime_Bounds_Rounding: Count uses the
                     --  host extended precision; MPU's fixture rounds the
                     --  floating input differently. These two bounds differ
                     --  by 23, below one binary64 unit at this magnitude.
                     --  Skip exact spelling, still check against the oracle.
                     declare
                        Expected : constant U64 :=
                          U64'Value (To_String (C.Result));
                        Got : constant U64 := U64'Value (To_String (Actual));
                     begin
                        AUnit.Assertions.Assert
                          (U64'Max (Expected, Got) -
                           U64'Min (Expected, Got) <= 32,
                           "delegated prime bound rounding");
                     end;
                  else
                     AUnit.Assertions.Assert
                       (Actual = C.Result, F & " line" & C.Line_Number'Image &
                        " expected " & To_String (C.Result) & " got " &
                        To_String (Actual));
                  end if;
               end if;
            end if;
         end;
      end loop;
   end Test_Factor_Families;
   procedure Test_Twin_Primes (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("twin_primes");
   end Test_Twin_Primes;

   procedure Test_Twin_Prime_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("twin_prime_count");
   end Test_Twin_Prime_Count;

   procedure Test_Twin_Prime_Count_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("twin_prime_count_approx");
   end Test_Twin_Prime_Count_Approx;

   procedure Test_Nth_Twin_Prime (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_twin_prime");
   end Test_Nth_Twin_Prime;

   procedure Test_Nth_Twin_Prime_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_twin_prime_approx");
   end Test_Nth_Twin_Prime_Approx;

   procedure Test_Semi_Primes (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("semi_primes");
   end Test_Semi_Primes;

   procedure Test_Semiprime_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("semiprime_count");
   end Test_Semiprime_Count;

   procedure Test_Semiprime_Count_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("semiprime_count_approx");
   end Test_Semiprime_Count_Approx;

   procedure Test_Nth_Semiprime (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_semiprime");
   end Test_Nth_Semiprime;

   procedure Test_Nth_Semiprime_Approx (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("nth_semiprime_approx");
   end Test_Nth_Semiprime_Approx;

   --  Skipped: minimal_goldbach_pair argument
   --  83778272185315920949659591651127238812 is outside U64.
   procedure Replay_Goldbach (Func : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("families"), Func);
      N : U64;
      Got : Unbounded_String;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & Func);
      for C of Cases loop
         if not Parse_U64 (To_String (C.Args (1)), N) then
            AUnit.Assertions.Assert
              (To_String (C.Args (1)) =
                 "83778272185315920949659591651127238812",
               Func & " unexpected non-native row" &
               C.Line_Number'Image);
         elsif Func = "minimal_goldbach_pair" then
            Got := To_Unbounded_String (Image (Minimal_Goldbach_Pair (N)));
            AUnit.Assertions.Assert
              (Got = C.Result, Func & " line" & C.Line_Number'Image &
               " expected " & To_String (C.Result) &
               " got " & To_String (Got));
         elsif Func = "goldbach_pair_count" then
            Got := To_Unbounded_String (Image (Goldbach_Pair_Count (N)));
            AUnit.Assertions.Assert
              (Got = C.Result, Func & " line" & C.Line_Number'Image &
               " expected " & To_String (C.Result) &
               " got " & To_String (Got));
         else
            declare
               Pairs : constant Pair_Vectors.Vector := Goldbach_Pairs (N);
            begin
               Got := Null_Unbounded_String;
               for I in Pairs.First_Index .. Pairs.Last_Index loop
                  if Length (Got) > 0 then
                     Append (Got, " ");
                  end if;
                  Append (Got, Image (Pairs.Element (I)));
               end loop;
               if Pairs.Is_Empty then
                  Got := To_Unbounded_String ("undef");
               end if;
            end;
            AUnit.Assertions.Assert
              (Got = C.Result, Func & " line" & C.Line_Number'Image &
               " expected " & To_String (C.Result) &
               " got " & To_String (Got));
         end if;
      end loop;
   end Replay_Goldbach;

   procedure Test_Minimal_Goldbach_Pair (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Goldbach ("minimal_goldbach_pair");
   end Test_Minimal_Goldbach_Pair;

   procedure Test_Goldbach_Pair_Count (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Goldbach ("goldbach_pair_count");
   end Test_Goldbach_Pair_Count;

   procedure Test_Goldbach_Pairs (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay_Goldbach ("goldbach_pairs");
   end Test_Goldbach_Pairs;

   --  Odd edges follow goldbach.c (only the pair with 2). Even edges check
   --  that the least returned prime really splits N into two primes.
   procedure Goldbach_Laws (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Odds : constant array (Positive range 1 .. 5) of U64 :=
        [2 ** 32 - 1, 2 ** 32 + 1, 2 ** 63 - 1, 2 ** 63 + 1, U64'Last];
      Evens : constant array (Positive range 1 .. 3) of U64 :=
        [2 ** 32, 2 ** 63, U64'Last - 1];
      P : Int.Optional_U64;
   begin
      for N in U64 range 0 .. 3 loop
         AUnit.Assertions.Assert
           (not Minimal_Goldbach_Pair (N).Defined and then
            Goldbach_Pair_Count (N) = 0 and then
            Goldbach_Pairs (N).Is_Empty,
            "goldbach below 4");
      end loop;
      for N of Odds loop
         P := Minimal_Goldbach_Pair (N);
         if Math_Prime_Util.Primality.Is_Prime (N - 2) = 2 then
            AUnit.Assertions.Assert
              (P.Defined and then P.Value = 2 and then
               Goldbach_Pair_Count (N) = 1 and then
               Goldbach_Pairs (N).Length = 1,
               "odd goldbach edge");
         else
            AUnit.Assertions.Assert
              (not P.Defined and then Goldbach_Pair_Count (N) = 0 and then
               Goldbach_Pairs (N).Is_Empty,
               "odd goldbach composite edge");
         end if;
      end loop;
      for N of Evens loop
         P := Minimal_Goldbach_Pair (N);
         AUnit.Assertions.Assert
           (P.Defined and then P.Value <= N / 2 and then
            Math_Prime_Util.Primality.Is_Prime (P.Value) = 2 and then
            Math_Prime_Util.Primality.Is_Prime (N - P.Value) = 2,
            "even goldbach minimal edge");
      end loop;
   end Goldbach_Laws;

   procedure Test_Ramanujan (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("ramanujan_primes");
      Replay ("is_ramanujan_prime");
      Replay ("ramanujan_prime_count");
      Replay ("ramanujan_prime_count_lower");
      Replay ("ramanujan_prime_count_upper");
      Replay ("ramanujan_prime_count_approx");
      Replay ("nth_ramanujan_prime");
      Replay ("nth_ramanujan_prime_lower");
      Replay ("nth_ramanujan_prime_upper");
      Replay ("nth_ramanujan_prime_approx");
   end Test_Ramanujan;

   --  Noe's window must preserve membership, index, and interval identities.
   procedure Ramanujan_Laws (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
         use type Math_Prime_Util.Sieve.Prime_Vectors.Vector;
      Seed : U64 := 20_261_123;
      N, P : U64;
      Edges : constant array (Positive range 1 .. 7) of U64 :=
        [2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1, U64'Last];
   begin
      for I in 1 .. 40 loop
         Seed := Seed * 6_364_136_223_846_793_005 + 1;
         N := 1 + Seed mod 500;
         P := Nth_Ramanujan_Prime (N).Value;
         AUnit.Assertions.Assert
           (Is_Ramanujan_Prime (P) and then
            Ramanujan_Prime_Count (P) = N and then
            Ramanujan_Prime_Count (P - 1) = N - 1 and then
            Nth_Ramanujan_Prime_Lower (N).Value <= P and then
            P <= Nth_Ramanujan_Prime_Upper (N).Value,
            "Ramanujan inverse/bounds seed 20261123 index" & N'Image);
      end loop;
      AUnit.Assertions.Assert
        (Ramanujan_Primes (100, 2).Is_Empty and then
         Ramanujan_Prime_Count (100, 2) = 0 and then
         Ramanujan_Prime_Count (0, 1) = 0 and then
         Ramanujan_Prime_Count (2, 2) = 1 and then
         Ramanujan_Primes (100, 100) = Ramanujan_Primes (1),
         "Ramanujan empty/reversed/singleton intervals");
      for Edge of Edges loop
         AUnit.Assertions.Assert
           (Ramanujan_Prime_Count_Lower (Edge) <=
              Ramanujan_Prime_Count_Approx (Edge) and then
            Ramanujan_Prime_Count_Approx (Edge) <=
              Ramanujan_Prime_Count_Upper (Edge),
            "Ramanujan native count bounds" & Edge'Image);
      end loop;
   end Ramanujan_Laws;

   overriding procedure Register_Tests (T : in out Families_Case) is
   begin
      Registration.Register_Routine
        (T, Test_Next_Chen_Prime'Access, "next_chen_prime");
      Registration.Register_Routine
        (T, Test_Is_Gaussian_Prime'Access, "is_gaussian_prime");
      Registration.Register_Routine
        (T, Test_Is_Sum_Of_Squares'Access, "is_sum_of_squares");

      Registration.Register_Routine
        (T, Test_Is_Powerful'Access, "is_powerful");
      Registration.Register_Routine
        (T, Test_Powerful_Count'Access, "powerful_count");
      Registration.Register_Routine
        (T, Test_Nth_Powerful'Access, "nth_powerful");
      Registration.Register_Routine
        (T, Test_Sumpowerful'Access, "sumpowerful");
      Registration.Register_Routine
        (T, Test_Powerful_Numbers'Access, "powerful_numbers");
      Registration.Register_Routine
        (T, Test_Is_Powerfree'Access, "is_powerfree");
      Registration.Register_Routine
        (T, Test_Powerfree_Count'Access, "powerfree_count");
      Registration.Register_Routine
        (T, Test_Powerfree_Sum'Access, "powerfree_sum");
      Registration.Register_Routine
        (T, Test_Powerfree_Part'Access, "powerfree_part");
      Registration.Register_Routine
        (T, Test_Powerfree_Part_Sum'Access, "powerfree_part_sum");
      Registration.Register_Routine
        (T, Test_Nth_Powerfree'Access, "nth_powerfree");
      Registration.Register_Routine
        (T, Test_Squarefree_Kernel'Access, "squarefree_kernel");
      Registration.Register_Routine
        (T, Test_Factor_Families'Access, "factor families");
      Registration.Register_Routine
        (T, Test_Lucky_Numbers'Access, "lucky_numbers");
      Registration.Register_Routine
        (T, Test_Is_Lucky'Access, "is_lucky");
      Registration.Register_Routine
        (T, Test_Lucky_Count'Access, "lucky_count");
      Registration.Register_Routine
        (T, Test_Lucky_Count_Approx'Access, "lucky_count_approx");
      Registration.Register_Routine
        (T, Test_Lucky_Count_Lower'Access, "lucky_count_lower");
      Registration.Register_Routine
        (T, Test_Lucky_Count_Upper'Access, "lucky_count_upper");
      Registration.Register_Routine
        (T, Test_Nth_Lucky'Access, "nth_lucky");
      Registration.Register_Routine
        (T, Test_Nth_Lucky_Approx'Access, "nth_lucky_approx");
      Registration.Register_Routine
        (T, Test_Nth_Lucky_Lower'Access, "nth_lucky_lower");
      Registration.Register_Routine
        (T, Test_Nth_Lucky_Upper'Access, "nth_lucky_upper");
      Registration.Register_Routine
        (T, Test_Twin_Primes'Access, "twin_primes");
      Registration.Register_Routine
        (T, Test_Twin_Prime_Count'Access, "twin_prime_count");
      Registration.Register_Routine
        (T, Test_Twin_Prime_Count_Approx'Access, "twin_prime_count_approx");
      Registration.Register_Routine
        (T, Test_Nth_Twin_Prime'Access, "nth_twin_prime");
      Registration.Register_Routine
        (T, Test_Nth_Twin_Prime_Approx'Access, "nth_twin_prime_approx");
      Registration.Register_Routine
        (T, Test_Semi_Primes'Access, "semi_primes");
      Registration.Register_Routine
        (T, Test_Semiprime_Count'Access, "semiprime_count");
      Registration.Register_Routine
        (T, Test_Semiprime_Count_Approx'Access, "semiprime_count_approx");
      Registration.Register_Routine
        (T, Test_Nth_Semiprime'Access, "nth_semiprime");
      Registration.Register_Routine
        (T, Test_Nth_Semiprime_Approx'Access, "nth_semiprime_approx");
      Registration.Register_Routine
        (T, Test_Minimal_Goldbach_Pair'Access, "minimal_goldbach_pair");
      Registration.Register_Routine
        (T, Test_Goldbach_Pair_Count'Access, "goldbach_pair_count");
      Registration.Register_Routine
        (T, Test_Goldbach_Pairs'Access, "goldbach_pairs");
      Registration.Register_Routine
        (T, Goldbach_Laws'Access, "goldbach edges 0 1 and powers of two");
      Registration.Register_Routine
        (T, Test_Ramanujan'Access, "Ramanujan fixture family");
      Registration.Register_Routine
        (T, Ramanujan_Laws'Access, "Ramanujan laws seed 20261123");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Families_Case_Access'(new Families_Case));
      return Result;
   end Suite;
end Compat_Families;
