--  Names of the files that tests write under the build directory (obj/).
--  The gate runs the tests as parts in processes at the same time, so each
--  name holds the process identifier: no two processes share a file.
package Test_Files is
   --  "obj/" & Stem & "-" & <process identifier> & Extension.
   function Process_Path (Stem, Extension : String) return String;
end Test_Files;
