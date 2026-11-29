with Interfaces.C;
package body Test_Timing is
   use type Ada.Real_Time.Time;
   use type Interfaces.Integer_64;
   use type Interfaces.C.long;

   --  clock_t is a signed 64-bit integer (C long) on this platform; POSIX
   --  fixes CLOCKS_PER_SEC at one million.
   function C_Clock return Interfaces.C.long
     with Import, Convention => C, External_Name => "clock";
   Clocks_Per_Second : constant := 1_000_000;

   function Process_Ticks return Interfaces.Integer_64 is
      Ticks : constant Interfaces.C.long := C_Clock;
   begin
      if Ticks < 0 then
         raise Program_Error with "clock gives no processor time";
      end if;
      return Interfaces.Integer_64 (Ticks);
   end Process_Ticks;

   function Start_Watch return Stopwatch is
     (Ticks => Process_Ticks, Wall => Ada.Real_Time.Clock);

   function Processor_Seconds (Watch : Stopwatch) return Duration is
     (Duration (Long_Float (Process_Ticks - Watch.Ticks)
                / Long_Float (Clocks_Per_Second)));

   function Wall_Seconds (Watch : Stopwatch) return Duration is
     (Ada.Real_Time.To_Duration (Ada.Real_Time.Clock - Watch.Wall));
end Test_Timing;
