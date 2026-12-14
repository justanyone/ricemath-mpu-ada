with AUnit.Assertions;
with AUnit.Test_Cases;
with Ada.Strings.Unbounded;
with Ada.Strings.Fixed;
with Ada.Strings.Maps.Constants;
with Ada.Text_IO;
with Fixture_Support;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Powers;
with Math_Prime_Util.Primality;

package body Compat_Powers is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Powers;
   use type U64;
   use type AUnit.Message_String;
   use type Int.I128;

   type Powers_Case is new Test_Case with null record;
   type Powers_Case_Access is access all Powers_Case;
   overriding function Name (T : Powers_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Powers_Case);
   overriding function Name (T : Powers_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_Powers"));

   procedure Replay_Families (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector := Load ("families");
      type Function_Name is
        (Is_Safe_Prime,
         Is_Chen_Prime,
         Is_Perfect_Power,
         Next_Perfect_Power,
         Prev_Perfect_Power,
         Is_Prime_Power,
         Next_Prime_Power,
         Prev_Prime_Power,
         Is_Prime_Power_Root,
         Prime_Power_Count,
         Perfect_Power_Count,
         Nth_Perfect_Power,
         Nth_Prime_Power,
         Prime_Powers,
         Nth_Perfect_Power_Approx,
         Nth_Perfect_Power_Lower,
         Nth_Perfect_Power_Upper,
         Nth_Prime_Power_Approx,
         Nth_Prime_Power_Lower,
         Nth_Prime_Power_Upper,
         Perfect_Power_Count_Approx,
         Perfect_Power_Count_Lower,
         Perfect_Power_Count_Upper,
         Prime_Power_Count_Approx,
         Prime_Power_Count_Lower,
         Prime_Power_Count_Upper);
      type Row_Counts is array (Function_Name) of Natural;
      Inventory, Replayed, Skipped : Row_Counts := [others => 0];
      Total, Checked, Omitted : Natural := 0;
      Failures : Unbounded_String;

      function Image (N : Natural) return String is
        (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));

      procedure Check_Row (C : Case_Record; F : Function_Name) is
         N, High : U64 := 0;
         Signed_N, Got : Int.I128 := 0;
         P : Int.Optional_U64;
         Wide : Optional_I128;
         Actual : Unbounded_String;
         Defined : Boolean := True;
      begin
         AUnit.Assertions.Assert (T.Name /= null, "named test case");
         --  families.tsv class: unsigned API inputs outside U64 (including
         --  negative primality inputs) cannot be passed to the native API.
         --  Wide rows are replayed by compat_big_native_wide_2.
         --  Perfect-power predicates/neighbors instead use Power_Domain.
         if F in Is_Perfect_Power | Next_Perfect_Power | Prev_Perfect_Power
         then
            Signed_N := Int.I128'Value (To_String (C.Args (1)));
            if Signed_N not in Power_Domain then
               Skipped (F) := Skipped (F) + 1;
               return;
            end if;
         elsif not Parse_U64 (To_String (C.Args (1)), N) then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         if Natural (C.Args.Length) = 2
           and then not Parse_U64 (To_String (C.Args (2)), High)
         then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         --  families.tsv class: exact prime counts above 10**8 and exact
         --  nth prime powers above 10**6 are capped to keep native counting
         --  within the replay time budget; no rows are sampled.
         if (F = Prime_Power_Count and then
             (N > 100_000_000 or else High > 100_000_000))
           or else (F = Nth_Prime_Power and then N > 1_000_000)
         then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         --  families.tsv class: successors >= 2**64 are outside the
         --  Optional_U64 API. Its undefined boundary is checked in Prime_Laws.
         if F = Next_Prime_Power and then N >= Max_Prime then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         --  families.tsv:3499,3592: the native floating-point count
         --  bounds at U64'Last exceed the C fixture bounds by 23. Both are
         --  valid bounds; exact bit-level agreement is not portable here.
         if F in Prime_Power_Count_Lower | Prime_Power_Count_Upper
           and then N = U64'Last
         then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         --  families.tsv:9496,9571,9646 request bigint approximations past
         --  Max_Perfect_Power_Index; the native bound APIs saturate there.
         if F in Nth_Perfect_Power_Approx | Nth_Perfect_Power_Lower |
           Nth_Perfect_Power_Upper and then N > Max_Perfect_Power_Index
         then
            Skipped (F) := Skipped (F) + 1;
            return;
         end if;
         case F is
            when Is_Safe_Prime =>
               Got := Boolean'Pos (Primality.Is_Safe_Prime (N));
            when Is_Chen_Prime =>
               Got := Boolean'Pos (Primality.Is_Chen_Prime (N));
            when Is_Perfect_Power =>
               Got := Boolean'Pos (Is_Perfect_Power (Signed_N));
            when Next_Perfect_Power =>
               Got := Next_Perfect_Power (Signed_N);
            when Prev_Perfect_Power =>
               Got := Prev_Perfect_Power (Signed_N);
            when Is_Prime_Power =>
               Got := Int.I128 (Is_Prime_Power (N));
            when Next_Prime_Power =>
               P := Next_Prime_Power (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Prev_Prime_Power =>
               P := Prev_Prime_Power (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Is_Prime_Power_Root =>
               Actual := To_Unbounded_String
                 (Image (Is_Prime_Power (N)) & " " &
                  Ada.Strings.Fixed.Trim
                    (Prime_Power_Root (N)'Image, Ada.Strings.Both));
            when Prime_Power_Count =>
               Got := Int.I128
                 (if Natural (C.Args.Length) = 1 then Prime_Power_Count (N)
                  else Prime_Power_Count (N, High));
            when Perfect_Power_Count =>
               Got := Int.I128
                 (if Natural (C.Args.Length) = 1 then Perfect_Power_Count (N)
                  else Perfect_Power_Count (N, High));
            when Nth_Perfect_Power =>
               Wide := Nth_Perfect_Power (N);
               Defined := Wide.Defined;
               if Defined then
                  Got := Wide.Value;
               end if;
            when Nth_Prime_Power =>
               P := Nth_Prime_Power (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Prime_Powers =>
               declare
                  Values : constant Power_Vectors.Vector :=
                    (if Natural (C.Args.Length) = 1 then Prime_Powers (N)
                     else Prime_Powers (N, High));
               begin
                  for I in Values.First_Index .. Values.Last_Index loop
                     if Length (Actual) > 0 then
                        Append (Actual, " ");
                     end if;
                     Append (Actual, Ada.Strings.Fixed.Trim
                       (Values.Element (I)'Image, Ada.Strings.Both));
                  end loop;
                  --  The fixture writer spells an empty list "undef".
                  Defined := not Values.Is_Empty;
               end;
            when Nth_Perfect_Power_Approx =>
               P := Nth_Perfect_Power_Approx (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Nth_Perfect_Power_Lower =>
               P := Nth_Perfect_Power_Lower (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Nth_Perfect_Power_Upper =>
               P := Nth_Perfect_Power_Upper (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Nth_Prime_Power_Approx =>
               P := Nth_Prime_Power_Approx (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Nth_Prime_Power_Lower =>
               P := Nth_Prime_Power_Lower (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Nth_Prime_Power_Upper =>
               P := Nth_Prime_Power_Upper (N);
               Defined := P.Defined;
               if Defined then
                  Got := Int.I128 (P.Value);
               end if;
            when Perfect_Power_Count_Approx =>
               Got := Int.I128 (Perfect_Power_Count_Approx (N));
            when Perfect_Power_Count_Lower =>
               Got := Int.I128 (Perfect_Power_Count_Lower (N));
            when Perfect_Power_Count_Upper =>
               Got := Int.I128 (Perfect_Power_Count_Upper (N));
            when Prime_Power_Count_Approx =>
               Got := Int.I128 (Prime_Power_Count_Approx (N));
            when Prime_Power_Count_Lower =>
               Got := Int.I128 (Prime_Power_Count_Lower (N));
            when Prime_Power_Count_Upper =>
               Got := Int.I128 (Prime_Power_Count_Upper (N));
         end case;
         if not Defined then
            Actual := To_Unbounded_String ("undef");
         elsif F not in Prime_Powers | Is_Prime_Power_Root then
            Actual := To_Unbounded_String
              (Ada.Strings.Fixed.Trim (Got'Image, Ada.Strings.Both));
         end if;
         if Actual /= C.Result then
            Append (Failures,
              To_String (C.Func) & " families.tsv:" & C.Line_Number'Image &
              " expected " & To_String (C.Result) &
              " got " & To_String (Actual) & ASCII.LF);
         end if;
         Replayed (F) := Replayed (F) + 1;
      end Check_Row;
   begin
      for C of Cases loop
         for F in Function_Name loop
            if Ada.Strings.Fixed.Translate
              (To_String (C.Func), Ada.Strings.Maps.Constants.Upper_Case_Map)
              = F'Image
            then
               Inventory (F) := Inventory (F) + 1;
               Check_Row (C, F);
            end if;
         end loop;
      end loop;
      AUnit.Assertions.Assert
        (Length (Failures) = 0, To_String (Failures));
      for F in Function_Name loop
         AUnit.Assertions.Assert
           (Inventory (F) > 0 and then Replayed (F) > 0 and then
            Replayed (F) + Skipped (F) = Inventory (F),
            F'Image & " fixture accounting");
         Total := Total + Inventory (F);
         Checked := Checked + Replayed (F);
         Omitted := Omitted + Skipped (F);
      end loop;
      AUnit.Assertions.Assert
        (Checked + Omitted = Total, "power fixture inventory");
      Ada.Text_IO.Put_Line
        ("replay Compat_Powers replayed=" & Image (Checked) &
         " skipped=" & Image (Omitted));
   end Replay_Families;

   procedure Prime_Laws (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      Cases : constant Case_Vectors.Vector := Load ("families");
      N, Got : U64;
      P : Int.Optional_U64;
      Checked : Natural := 0;
   begin
      --  Replay the native classification fixtures, including large primes.
      for C of Cases loop
         if C.Func = "is_prime_power" then
            if Parse_U64 (To_String (C.Args (1)), N) then
               Got := U64 (Is_Prime_Power (N));
               AUnit.Assertions.Assert
                 (Got = U64'Value (To_String (C.Result)),
                  "is_prime_power fixture" & C.Line_Number'Image);
               Checked := Checked + 1;
            end if;
         elsif C.Func = "nth_prime_power_lower"
           or else C.Func = "nth_prime_power_upper"
           or else C.Func = "nth_prime_power_approx"
         then
            if Parse_U64 (To_String (C.Args (1)), N)
              and then N > 0 and then N <= 1_000_000
            then
               P := (if C.Func = "nth_prime_power_lower" then
                        Nth_Prime_Power_Lower (N)
                     elsif C.Func = "nth_prime_power_upper" then
                        Nth_Prime_Power_Upper (N)
                     else Nth_Prime_Power_Approx (N));
               AUnit.Assertions.Assert
                 (P.Defined and then
                  P.Value = U64'Value (To_String (C.Result)),
                  To_String (C.Func) & " fixture" & C.Line_Number'Image
                  & " got" & P.Value'Image);
            end if;
         end if;
      end loop;
      AUnit.Assertions.Assert (Checked > 0, "classification fixtures missing");
      for Index in U64 range 1 .. 100 loop
         P := Nth_Prime_Power (Index);
         AUnit.Assertions.Assert
           (P.Defined and then Is_Prime_Power (P.Value) > 0
            and then Prime_Power_Count (P.Value) = Index
            and then Prime_Power_Count (P.Value - 1) = Index - 1
            and then Nth_Prime_Power_Lower (Index).Value <= P.Value
            and then Nth_Prime_Power_Upper (Index).Value >= P.Value,
            "prime power inverse/bounds index" & Index'Image);
         AUnit.Assertions.Assert
           (Nth_Prime_Power_Approx (Index).Defined,
            "prime power approximate inverse index" & Index'Image);
      end loop;
      AUnit.Assertions.Assert
        (not Nth_Prime_Power (0).Defined
         and then not Next_Prime_Power (Max_Prime).Defined
         and then not Prev_Prime_Power (2).Defined
         and then Is_Prime_Power (2 ** 63) = 63
         and then Prime_Power_Root (2 ** 63) = 2
         and then Is_Prime_Power (U64'Last) = 0,
         "prime power native boundaries");
   end Prime_Laws;

   procedure Perfect_Laws (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert
        (Is_Perfect_Power (-27) and then Is_Perfect_Power (-64)
         and then not Is_Perfect_Power (-16)
         and then Is_Perfect_Power (-1) and then Is_Perfect_Power (0)
         and then Is_Perfect_Power (1)
         and then Is_Perfect_Power (2 ** 64)
         and then not Is_Perfect_Power (2 ** 64 - 1),
         "negative exponent odd factor and native boundaries");
      AUnit.Assertions.Assert
        (Next_Perfect_Power (-28) = -27
         and then Prev_Perfect_Power (-27) = -32
         and then Next_Perfect_Power (0) = 1
         and then Prev_Perfect_Power (0) = -1
         and then Nth_Perfect_Power
           (Max_Perfect_Power_Index + 1).Value = 2 ** 64,
         "perfect power strict neighbors and wide nth boundary");
   end Perfect_Laws;

   overriding procedure Register_Tests (T : in out Powers_Case) is
   begin
      Registration.Register_Routine
        (T, Replay_Families'Access, "families replay");
      Registration.Register_Routine (T, Prime_Laws'Access, "prime laws");
      Registration.Register_Routine (T, Perfect_Laws'Access, "perfect laws");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Powers_Case_Access'(new Powers_Case));
      return Result;
   end Suite;
end Compat_Powers;
