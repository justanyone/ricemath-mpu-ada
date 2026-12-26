with Ada.Strings;
with Ada.Strings.Fixed;
with Interfaces.C;

package body Test_Files is
   --  The POSIX process identifier (the GNAT runtime has no portable call).
   function Getpid return Interfaces.C.int
     with Import, Convention => C, External_Name => "getpid";

   function Process_Path (Stem, Extension : String) return String is
     ("obj/" & Stem & "-"
      & Ada.Strings.Fixed.Trim
          (Interfaces.C.int'Image (Getpid), Ada.Strings.Left)
      & Extension);
end Test_Files;
