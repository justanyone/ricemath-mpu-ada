with Fixture_Support;
with Math_Prime_Util.Big;

--  Shared unbounded fixture adapters; no MPU algorithm is translated here.
package Big_Fixture_Support is
   package B renames Math_Prime_Util.Big;

   --  Parse argument Index without narrowing; invalid text raises CE.
   function Big_Arg (C : Fixture_Support.Case_Record; Index : Positive)
      return B.BI.Big_Integer
     with Pre => Index <= Natural (C.Args.Length);
   --  Split a result on single spaces; empty result gives no words.
   --  Repeated or surrounding spaces raise Constraint_Error.
   function Result_Words (C : Fixture_Support.Case_Record)
      return Fixture_Support.String_Vectors.Vector;
   --  Compare canonical result, ERROR, or undef; failure names file/line/func.
   procedure Check_Row
     (File : String; C : Fixture_Support.Case_Record; Actual : String)
     with Pre => File'Length > 0;
   --  Evaluate and format; Constraint_Error and Assertion_Error become ERROR.
   --  Other exceptions propagate.
   function Error_Or_Image
     (Compute : not null access function return B.BI.Big_Integer)
      return String;
   --  Print replay counters and assert that all Expected rows are accounted.
   procedure Report (Unit : String; Replayed, Skipped, Expected : Natural)
     with Pre => Unit'Length > 0;
end Big_Fixture_Support;
