with AUnit.Test_Suites;

--  The usage example of README.md, run and checked by the tests. The lines
--  of Run are the lines of the README example.
package Readme_Example is
   procedure Run;
   function Suite return AUnit.Test_Suites.Access_Test_Suite;
end Readme_Example;
