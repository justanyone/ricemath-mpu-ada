with Ada.Assertions;
with Ada.Containers;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Big_Fixture_Support;
with Fixture_Support;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Functions;
with Test_Timing;
package body Compat_Big_Functions is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
   use type AUnit.Message_String;
   package Fn renames Math_Prime_Util.Big.Functions;
   --  Data rows of bigint_functions.tsv, all replayed, none skipped.
   Expected_Rows : constant := 197;
   type Functions_Case is new Test_Case with null record;
   overriding function Name (T : Functions_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Functions_Case);
   function Nat_Image (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));
   --  A list is its values separated by spaces; MPU undef is "undef".
   function List_Image (V : Int_Vector) return String is
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in V.First_Index .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append (Text, Image (V.Element (I)));
      end loop;
      return To_String (Text);
   end List_Image;
   function Optional_Image (V : Optional_Big) return String is
     (if V.Defined then Image (V.Value) else "undef");
   function Removal_Image (V : Fn.Removal) return String is
     (if V.Defined then Image (V.Remaining) & " " & Nat_Image (V.Count)
      else "undef");
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      A : constant BI.Big_Integer := Big_Arg (C, 1);
      Has_2 : constant Boolean := Natural (C.Args.Length) >= 2;
   begin
      if F = "abundance" then
         return Image (Fn.Abundance (A));
      elsif F = "aliquot_sum" then
         return Image (Fn.Aliquot_Sum (A));
      elsif F = "crootint" then
         return Image (Fn.Crootint (A, Big_Arg (C, 2)));
      elsif F = "dedekind_psi" then
         return Image (Fn.Dedekind_Psi (A));
      elsif F = "exp_mangoldt" then
         return Image (Fn.Exp_Mangoldt (A));
      elsif F = "inverse_totient" then
         return List_Image (Fn.Inverse_Totient (A));
      elsif F = "jordan_totient" then
         return Image (Fn.Jordan_Totient (A, Big_Arg (C, 2)));
      elsif F = "liouville" then
         return Ada.Strings.Fixed.Trim
           (Fn.Liouville (A)'Image, Ada.Strings.Both);
      elsif F = "powerfree_part" then
         return Image
           (if Has_2 then Fn.Powerfree_Part (A, Big_Arg (C, 2))
            else Fn.Powerfree_Part (A));
      elsif F = "prime_signature" then
         return List_Image (Fn.Prime_Signature (A));
      elsif F = "ramanujan_sum" then
         return Image (Fn.Ramanujan_Sum (A, Big_Arg (C, 2)));
      elsif F = "remove_factors" then
         return Optional_Image (Fn.Remove_Factors (A, Big_Arg (C, 2)));
      elsif F = "remove_factors_exp" then
         return Removal_Image (Fn.Remove_Factors_Exp (A, Big_Arg (C, 2)));
      elsif F = "sopf" then
         return Image (Fn.Sopf (A));
      elsif F = "sopfr" then
         return Image (Fn.Sopfr (A));
      elsif F = "squarefree_kernel" then
         return Image (Fn.Squarefree_Kernel (A));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every one of the 197 rows is replayed and
   --  compared with its oracle, and the whole replay is timed.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_functions");
      Skipped : constant Natural := 0;
      Replayed : Natural := 0;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Assert (T.Name /= null, "named functions replay");
      for C of Rows loop
         Check_Row ("bigint_functions.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      Seconds := Test_Timing.Wall_Seconds (Start);
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Nat_Image (Natural (Seconds)));
      Assert (Natural (Rows.Length) = Expected_Rows,
              "all rows of bigint_functions.tsv are selected");
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "the replay stays under one minute");
      Report ("compat_big_functions", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  Values outside the fixtures: signs, undefined results, errors.
   procedure Edges (T : in out Test_Case'Class) is
      function V (Text : String) return BI.Big_Integer renames Value;
      function Fails_Remove (N, K : String) return Boolean is
      begin
         return Optional_Image (Fn.Remove_Factors (V (N), V (K))) = "none";
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            return True;
      end Fails_Remove;
   begin
      Assert (T.Name /= null, "named functions edges");
      Assert (Fn.Squarefree_Kernel (V ("-360")) = -30, "kernel of -360");
      Assert (Fn.Powerfree_Part (V ("-12")) = -3, "powerfree part of -12");
      Assert (Fn.Powerfree_Part (V ("-1")) = -1, "powerfree part of -1");
      Assert (Fn.Dedekind_Psi (V ("-5")) = 0, "psi of a negative");
      Assert (not Fn.Remove_Factors (V ("0"), V ("3")).Defined,
              "remove_factors of zero is undefined");
      Assert (Fn.Remove_Factors (V ("-72"), V ("2")).Value = -9,
              "remove_factors keeps the sign");
      Assert (Fn.Remove_Factors_Exp (V ("72"), V ("6")).Count = 2,
              "remove_factors_exp counts the divisions");
      Assert (Fails_Remove ("12", "1"), "remove_factors with k = 1 fails");
      Assert (Fn.Exp_Mangoldt (V ("1024")) = 2, "lambda of 2**10");
      Assert (Fn.Exp_Mangoldt (V ("1000")) = 1, "lambda of 1000");
      Assert (Fn.Jordan_Totient (V ("0"), V ("1")) = 1, "J0 of one");
      Assert (Fn.Jordan_Totient (V ("1"), V ("30")) = 8, "J1 of 30");
      Assert (Fn.Ramanujan_Sum (V ("6"), V ("2")) = -1, "c6(2)");
      Assert (Fn.Inverse_Totient (V ("8")).Length = 5, "phi inverse of 8");
      Assert (Fn.Inverse_Totient (V ("14")).Is_Empty, "phi inverse of 14");
      Assert (Fn.Crootint (V ("65"), V ("2")) = 9, "ceiling root of 65");
      Assert (Fn.Crootint (V ("3"), V ("100")) = 2, "huge root index");
      Assert (Fn.Liouville (V ("0")) = -1, "liouville of zero");
   end Edges;
   overriding function Name (T : Functions_Case) return AUnit.Message_String
   is (AUnit.Format ("Big functions"));
   overriding procedure Register_Tests (T : in out Functions_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine (T, Edges'Access, "edges and errors");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Functions_Case));
      return Result;
   end Suite;
end Compat_Big_Functions;
