with Ada.Execution_Time;
with Ada.Real_Time;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Simple_Test_Cases;
with Interfaces;
with Test_Timing;
package body Test_Timing_Tests is
   use AUnit.Simple_Test_Cases;
   use type Ada.Execution_Time.CPU_Time;
   use type Ada.Real_Time.Time;
   use type Ada.Real_Time.Time_Span;
   use type Interfaces.Unsigned_64;
   type Timing_Case is new Test_Case with null record;
   overriding function Name (T : Timing_Case) return AUnit.Message_String;

   --  A second task computes for one second of its own processor time
   --  (at most six wall-clock seconds on a starved machine).
   task type Worker is
      entry Result (Value : out Interfaces.Unsigned_64);
   end Worker;
   task body Worker is
      CPU_Start : constant Ada.Execution_Time.CPU_Time :=
        Ada.Execution_Time.Clock;
      Wall_End : constant Ada.Real_Time.Time :=
        Ada.Real_Time.Clock + Ada.Real_Time.Seconds (6);
      X : Interfaces.Unsigned_64 := 1;
   begin
      loop
         for I in 1 .. 100_000 loop
            X := X * 6_364_136_223_846_793_005 + 1_442_695_040_888_963_407;
         end loop;
         exit when Ada.Execution_Time.Clock - CPU_Start
           >= Ada.Real_Time.Seconds (1)
           or else Ada.Real_Time.Clock >= Wall_End;
      end loop;
      accept Result (Value : out Interfaces.Unsigned_64) do
         Value := X;
      end Result;
   end Worker;

   overriding procedure Run_Test (T : in out Timing_Case) is
      Value : Interfaces.Unsigned_64;
   begin
      AUnit.Assertions.Assert (T.Name.all'Length > 0, "named test");
      declare
         Watch : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      begin
         delay 2.0;
         Ada.Text_IO.Put_Line
           ("test timing sleep processor seconds="
            & Duration'Image (Test_Timing.Processor_Seconds (Watch))
            & " wall seconds="
            & Duration'Image (Test_Timing.Wall_Seconds (Watch)));
         AUnit.Assertions.Assert
           (Test_Timing.Processor_Seconds (Watch) < 0.5,
            "a sleep adds no processor time");
         AUnit.Assertions.Assert
           (Test_Timing.Wall_Seconds (Watch) >= 2.0,
            "a sleep adds wall-clock time");
      end;
      declare
         Watch : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
         Main_Start : constant Ada.Execution_Time.CPU_Time :=
           Ada.Execution_Time.Clock;
      begin
         declare
            W : Worker;
         begin
            W.Result (Value);
         end;
         Ada.Text_IO.Put_Line
           ("test timing task processor seconds="
            & Duration'Image (Test_Timing.Processor_Seconds (Watch))
            & " main task seconds="
            & Duration'Image (Ada.Real_Time.To_Duration
                (Ada.Execution_Time.Clock - Main_Start))
            & " value=" & Interfaces.Unsigned_64'Image (Value mod 10));
         AUnit.Assertions.Assert
           (Test_Timing.Processor_Seconds (Watch) >= 0.5,
            "the work of a second task counts");
      end;
   end Run_Test;

   overriding function Name (T : Timing_Case) return AUnit.Message_String is
     (AUnit.Format ("Test timing : process processor time"));
   type Case_Access is access all Timing_Case;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Case_Access'(new Timing_Case));
      return Result;
   end Suite;
end Test_Timing_Tests;
