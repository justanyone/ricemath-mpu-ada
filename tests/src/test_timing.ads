with Ada.Real_Time;
with Interfaces;
--  Time measures for the time limits of the tests.
--
--  A time limit in a test is a limit on the processor time of the whole
--  test process, not on the wall-clock time: on a loaded gate machine the
--  other processes have the processors part of the time, and a wall-clock
--  measure grows without a fault in the test.
--
--  Source of the processor time: the C function clock (through
--  Interfaces.C, imported in the body). It gives the processor time of the
--  process, that is of all its tasks. Ada.Execution_Time gives the time of
--  one task only, and some units do their work in a second task, so it is
--  not used here.
--
--  The wall-clock seconds come from Ada.Real_Time. They are for printed
--  measures only; no test asserts a limit on them.
package Test_Timing is
   type Stopwatch is private;

   --  Processor time also grows somewhat when all processors of the
   --  machine are in use, so the limit is two minutes.
   Limit_Seconds : constant Duration := 120.0;

   --  A stopwatch that starts now.
   function Start_Watch return Stopwatch;

   --  The processor seconds that the whole test process (all its tasks)
   --  used since Watch started.
   function Processor_Seconds (Watch : Stopwatch) return Duration;

   --  The wall-clock seconds since Watch started; for printed measures.
   function Wall_Seconds (Watch : Stopwatch) return Duration;
private
   type Stopwatch is record
      Ticks : Interfaces.Integer_64 := 0;
      Wall : Ada.Real_Time.Time := Ada.Real_Time.Time_First;
   end record;
end Test_Timing;
