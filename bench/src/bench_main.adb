with Ada.Command_Line;
with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Count;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Sieve;

procedure Bench_Main is
   use Math_Prime_Util;
   use type U64;
   use Ada.Real_Time;
   use type Primality.Prime_Result;

   type Workload is
     (Is_Prime, Bpsw, Next_Prime, Prime_Count_10, Prime_Count_12,
      Nth_Prime, Factor_Semiprime, Factor_Small);
   type Counts is array (Workload) of Positive;
   Full_Count : constant Counts :=
     [1_000_000, 100_000, 100_000, 1, 1, 1, 20_000, 2_000];
   Smoke, Inputs, List : Boolean := False;
   Selected : Boolean := False;
   Selection : Workload := Is_Prime;
   Arg : Positive := 1;
   Modulus : constant U64 := 1_000_000_007;

   function Image (N : U64) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));

   function Name (W : Workload) return String is
     (case W is
         when Is_Prime => "is_prime",
         when Bpsw => "bpsw",
         when Next_Prime => "next_prime",
         when Prime_Count_10 => "prime_count_1e10",
         when Prime_Count_12 => "prime_count_1e12",
         when Nth_Prime => "nth_prime",
         when Factor_Semiprime => "factor_semiprime",
         when Factor_Small => "factor_small");

   --  All successors used here are far below the native upper boundary.
   function Successor (N : U64) return U64 is
     (Sieve.Next_Prime (N).Value);

   procedure Run (W : Workload);

   procedure Run (W : Workload) is
      Items : constant Positive :=
        (if Smoke then Positive'Min (Full_Count (W), 4)
         else Full_Count (W));
      type Input_Array is array (Positive range <>) of U64;
      Values : Input_Array (1 .. Items);
      State : U64 := 16#1234_5678#;
      Checksum : U64 := 0;
      Chain : U64 := 10 ** 15;
      Started : Time;
      Seconds : Duration;
      package Seconds_IO is new Ada.Text_IO.Fixed_IO (Duration);

      --  A 32-bit LCG, evaluated without overflowing the U64 intermediate.
      function Draw return U64;
      procedure Mix (N : U64);

      function Draw return U64 is
      begin
         State := (1_664_525 * State + 1_013_904_223) mod 2 ** 32;
         return State;
      end Draw;

      procedure Mix (N : U64) is
      begin
         Checksum := (Checksum * 65_599 + N mod Modulus) mod Modulus;
      end Mix;
   begin
      --  Input construction is outside the measured interval in both ports.
      for I in Values'Range loop
         case W is
            when Is_Prime =>
               Values (I) := 10 ** 12 + 2 * U64 (I) - 1;
            when Bpsw =>
               declare
                  High : constant U64 := Draw;
                  Low : constant U64 := Draw;
               begin
                  Values (I) := 2 ** 63 + High * 2 ** 31
                    + ((Low mod 2 ** 31) or 1);
               end;
            when Next_Prime =>
               Values (I) := Chain;
            when Prime_Count_10 =>
               Values (I) := (if Smoke then 10_000 else 10 ** 10);
            when Prime_Count_12 =>
               Values (I) := (if Smoke then 100_000 else 10 ** 12);
            when Nth_Prime =>
               Values (I) := (if Smoke then 1_000 else 10 ** 9);
            when Factor_Semiprime =>
               declare
                  P : constant U64 :=
                    Successor (2 ** 31 + 2 * (Draw mod 1_000_000));
                  Q : constant U64 :=
                    Successor (2 ** 31 + 2 * (Draw mod 1_000_000));
               begin
                  Values (I) := P * Q;
               end;
            when Factor_Small =>
               Values (I) := U64'Last - U64'Last mod 15_015
                 - 15_015 * (Draw mod 1_000_000);
         end case;
      end loop;
      Started := Clock;
      for I in Values'Range loop
         if W = Next_Prime then
            Values (I) := Chain;
         end if;
         if Inputs then
            Ada.Text_IO.Put_Line
              (Name (W) & " " & Image (U64 (I)) & " "
               & Image (Values (I)));
            if W = Next_Prime then
               Chain := Successor (Chain);
            end if;
         else
            Mix (Values (I));
            case W is
               when Is_Prime =>
                  Mix (Boolean'Pos (Primality.Is_Prime (Values (I)) /= 0));
               when Bpsw =>
                  Mix (Boolean'Pos (Primality.Is_Bpsw_Prime (Values (I))));
               when Next_Prime =>
                  Chain := Successor (Chain);
                  Mix (Chain);
               when Prime_Count_10 | Prime_Count_12 =>
                  Mix (Count.Prime_Count (Values (I)));
               when Nth_Prime =>
                  Mix (Count.Nth_Prime (Values (I)));
               when Factor_Semiprime | Factor_Small =>
                  declare
                     Factors : constant Factor.Factor_List :=
                       Factor.Factor (Values (I));
                  begin
                     Mix (U64 (Factors.Count));
                     for J in 1 .. Factors.Count loop
                        Mix (Factors.Value (J));
                     end loop;
                  end;
            end case;
         end if;
      end loop;
      Seconds := Duration'Max (0.000_000_001, To_Duration (Clock - Started));
      if not Inputs then
         Ada.Text_IO.Put (Name (W) & " " & Image (U64 (Items)) & " ");
         Seconds_IO.Put (Seconds, Fore => 1, Aft => 9, Exp => 0);
         Ada.Text_IO.Put_Line (" " & Image (Checksum));
      end if;
   end Run;
begin
   while Arg <= Ada.Command_Line.Argument_Count loop
      declare
         Value : constant String := Ada.Command_Line.Argument (Arg);
      begin
         if Value = "--smoke" then
            Smoke := True;
         elsif Value = "--inputs" then
            Inputs := True;
         elsif Value = "--list" then
            List := True;
         elsif Value = "--workload"
           and then Arg < Ada.Command_Line.Argument_Count
         then
            Arg := Arg + 1;
            declare
               Found : Boolean := False;
            begin
               for W in Workload loop
                  if Name (W) = Ada.Command_Line.Argument (Arg) then
                     Selection := W;
                     Found := True;
                  end if;
               end loop;
               if not Found then
                  raise Constraint_Error with "unknown workload";
               end if;
            end;
            Selected := True;
         else
            raise Constraint_Error with "unknown or incomplete option";
         end if;
         Arg := Arg + 1;
      end;
   end loop;
   for W in Workload loop
      if not Selected or else W = Selection then
         if List then
            Ada.Text_IO.Put_Line
              (Name (W) & " " & Image (U64 (Full_Count (W))));
         else
            Run (W);
         end if;
      end if;
   end loop;
end Bench_Main;
