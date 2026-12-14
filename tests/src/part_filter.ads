with Ada.Containers.Indefinite_Vectors;
with AUnit.Options;
with AUnit.Reporter;
with AUnit.Test_Filters;
with AUnit.Test_Results;
with AUnit.Tests;
with Interfaces;

--  Parts of a test run: tools/gate_tests_run.sh starts the runner as
--  processes `--part I N` at the same time. The part of a test routine is a
--  function of its full name only, so each routine is in exactly one part
--  for a given N, and the parts do not depend on the order of the suites.
package Part_Filter is
   Max_Parts : constant := 64;
   subtype Part_Count is Positive range 1 .. Max_Parts;

   --  FNV-1a, 32 bits, of the characters of Name.
   function Hash (Name : String) return Interfaces.Unsigned_32;

   --  The part of the routine with full name Name: Hash (Name) mod Count
   --  plus 1.
   function Part_Of (Name : String; Count : Part_Count) return Part_Count
     with Post => Part_Of'Result <= Count;

   --  The full name of T as AUnit.Test_Filters.Name_Filter matches it: the
   --  test name, " : " and the routine name; the test name alone when T has
   --  no routine name (a Test_Caller test); "" when T has no name.
   function Full_Name (T : AUnit.Tests.Test'Class) return String;

   --  Accepts the routines of part Part of Count parts.
   type Filter is new AUnit.Test_Filters.Test_Filter with record
      Part  : Part_Count := 1;
      Count : Part_Count := 1;
   end record;
   overriding function Is_Active
     (F : Filter; T : AUnit.Tests.Test'Class) return Boolean;

   package Name_Lists is new Ada.Containers.Indefinite_Vectors
     (Positive, String);

   --  Appends the full name of each routine that AUnit asks about to Names
   --  and accepts none: a run with it walks all routines and runs no test.
   type List_Filter (Names : not null access Name_Lists.Vector) is
     new AUnit.Test_Filters.Test_Filter with null record;
   overriding function Is_Active
     (F : List_Filter; T : AUnit.Tests.Test'Class) return Boolean;

   --  A reporter that prints nothing (the list mode prints only its lines).
   type Silent_Reporter is new AUnit.Reporter.Reporter with null record;
   overriding procedure Report
     (Engine  : Silent_Reporter;
      R       : in out AUnit.Test_Results.Result'Class;
      Options : AUnit.Options.AUnit_Options := AUnit.Options.Default_Options)
   is null;
end Part_Filter;
