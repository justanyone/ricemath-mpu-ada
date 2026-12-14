with AUnit.Assertions;
with Ada.Assertions;
with Interfaces;
with AUnit.Test_Cases;
with Ada.Strings.Unbounded;
with Fixture_Support;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Proving;

package body Compat_Primality is
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Primality;
   use type U64;
   use type Prime_Result;
   use type Interfaces.Integer_64;
   type Primality_Case is new Test_Case with null record;
   type Primality_Case_Access is access all Primality_Case;
   overriding function Name (T : Primality_Case)
      return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Primality_Case);
   overriding function Name (T : Primality_Case)
      return AUnit.Message_String is
   begin
      return AUnit.Format ("Compat_Primality");
   end Name;

   function Evaluate (C : Case_Record; F : String) return Integer is
      N : U64;
      A : U64 := 2;
      B : Boolean := True;
      M : Mersenne_Result;
   begin
      --  Negative integer arguments are outside the native unsigned API.
      --  Their fixture result is composite, as in MPU's signed wrapper.
      if not Parse_U64 (To_String (C.Args (1)), N) then
         if To_String (C.Args (1)) (1) = '-' then
            return 0;
         end if;
         raise Constraint_Error with "non-native fixture input";
      end if;
      if F = "is_aks_prime" then
         return Boolean'Pos (Proving.Is_Aks_Prime (N));
      elsif F = "is_provable_prime" then
         return Integer (Proving.Is_Provable_Prime (N));
      elsif F = "is_prime" then
         return Integer (Is_Prime (N));
      elsif F = "is_prob_prime" then
         return Integer (Is_Prob_Prime (N));
      elsif F = "is_bpsw_prime" then
         return (if Is_Bpsw_Prime (N) then 2 else 0);
      elsif F = "is_pseudoprime" then
         if Natural (C.Args.Length) = 1 then
            return Boolean'Pos (Is_Pseudoprime (N));
         end if;
         for J in 2 .. Natural (C.Args.Length) loop
            A := U64'Value (To_String (C.Args (J)));
            B := Is_Pseudoprime (N, A) and then B;
         end loop;
         return Boolean'Pos (B);
      elsif F = "is_euler_pseudoprime" then
         if Natural (C.Args.Length) = 1 then
            return Boolean'Pos (Is_Euler_Pseudoprime (N));
         end if;
         for J in 2 .. Natural (C.Args.Length) loop
            A := U64'Value (To_String (C.Args (J)));
            B := Is_Euler_Pseudoprime (N, A) and then B;
         end loop;
         return Boolean'Pos (B);
      elsif F = "is_strong_pseudoprime" then
         if Natural (C.Args.Length) = 1 then
            return Boolean'Pos (Is_Strong_Pseudoprime (N));
         end if;
         for J in 2 .. Natural (C.Args.Length) loop
            A := U64'Value (To_String (C.Args (J)));
            B := Is_Strong_Pseudoprime (N, A) and then B;
         end loop;
         return Boolean'Pos (B);
      elsif F = "is_euler_plumb_pseudoprime" then
         return Boolean'Pos (Is_Euler_Plumb_Pseudoprime (N));
      elsif F = "is_lucas_pseudoprime" then
         return Boolean'Pos (Is_Lucas_Pseudoprime (N));
      elsif F = "is_strong_lucas_pseudoprime" then
         return Boolean'Pos (Is_Strong_Lucas_Pseudoprime (N));
      elsif F = "is_extra_strong_lucas_pseudoprime" then
         return Boolean'Pos (Is_Extra_Strong_Lucas_Pseudoprime (N));
      elsif F = "is_almost_extra_strong_lucas_pseudoprime" then
         A := 1;
         if Natural (C.Args.Length) > 1 then
            A := U64'Value (To_String (C.Args (2)));
         end if;
         return Boolean'Pos
           (Is_Almost_Extra_Strong_Lucas_Pseudoprime (N, A));
      elsif F = "is_perrin_pseudoprime" then
         if Natural (C.Args.Length) > 1 then
            A := U64'Value (To_String (C.Args (2)));
         else
            A := 0;
         end if;
         return Boolean'Pos (Is_Perrin_Pseudoprime (N, Natural (A)));
      elsif F = "is_frobenius_pseudoprime" then
         if Natural (C.Args.Length) = 2 then
            raise Constraint_Error with "both P and Q are required";
         end if;
         if Natural (C.Args.Length) = 3 then
            return Boolean'Pos (Is_Frobenius_Pseudoprime
              (N, Interfaces.Integer_64'Value (To_String (C.Args (2))),
               Interfaces.Integer_64'Value (To_String (C.Args (3)))));
         end if;
         return Boolean'Pos (Is_Frobenius_Pseudoprime (N));
      elsif F = "is_frobenius_khashin_pseudoprime" then
         return Boolean'Pos (Is_Frobenius_Khashin_Pseudoprime (N));
      elsif F = "is_frobenius_underwood_pseudoprime" then
         return Boolean'Pos (Is_Frobenius_Underwood_Pseudoprime (N));
      elsif F = "is_catalan_pseudoprime" then
         return Boolean'Pos (Is_Catalan_Pseudoprime (N));
      elsif F = "is_chen_prime" then
         return Boolean'Pos (Is_Chen_Prime (N));
      elsif F = "is_delicate_prime" then
         A := 10;
         if Natural (C.Args.Length) > 1 then
            A := U64'Value (To_String (C.Args (2)));
         end if;
         M := Is_Delicate_Prime (N, A);
         return (if M.Defined then Boolean'Pos (M.Value) else -1);
      elsif F = "is_safe_prime" then
         return Boolean'Pos (Is_Safe_Prime (N));
      elsif F = "is_mersenne_prime" then
         M := Is_Mersenne_Prime (N);
         return (if M.Defined then Boolean'Pos (M.Value) else -1);
      end if;
      raise Constraint_Error with "unknown function";
   end Evaluate;

   procedure Replay (F : String) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("primality"), F);
      Value : Integer;
      Raised : Boolean;
   begin
      AUnit.Assertions.Assert (not Cases.Is_Empty, "missing " & F);
      for C of Cases loop
         --  Native_Frobenius_Parameters: MPU's Perl wrapper falls back to
         --  bigint arithmetic beyond the documented native C bounds.
         --  Those successful wrapper rows are outside this U64 port.
         if F = "is_frobenius_pseudoprime" and then not C.Error
           and then Natural (C.Args.Length) = 3
           and then
             (abs Interfaces.Integer_64'Value
                (To_String (C.Args (2))) > 3_037_000_497
              or else abs Interfaces.Integer_64'Value
                (To_String (C.Args (3))) > 3_037_000_497)
         then
            null;
         else
            Raised := False;
            begin
               Value := Evaluate (C, F);
            exception
               when Constraint_Error | Ada.Assertions.Assertion_Error =>
                  Raised := True;
            end;
            AUnit.Assertions.Assert
              (Raised = C.Error, F & " error row" & C.Line_Number'Image);
            --  Skipped: is_delicate_prime base 10 with n >= 10**19 returns -1
            --  in util.c (not checkable natively); MPU's Perl wrapper then
            --  computes the answer with bigints. The port reports undef.
            if not Raised and then not
              (F = "is_delicate_prime" and then Value = -1 and then
               not C.Undef)
            then
               AUnit.Assertions.Assert
                 (Value = (if C.Undef then -1
                           else Integer'Value (To_String (C.Result))),
                  F & " row" & C.Line_Number'Image & " got" & Value'Image);
            end if;
         end if;
      end loop;
   end Replay;
   procedure Test_0 (T : in out Test_Case'Class);
   procedure Test_0 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_prime");
   end Test_0;
   procedure Test_1 (T : in out Test_Case'Class);
   procedure Test_1 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_prob_prime");
   end Test_1;
   procedure Test_2 (T : in out Test_Case'Class);
   procedure Test_2 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_bpsw_prime");
   end Test_2;
   procedure Test_3 (T : in out Test_Case'Class);
   procedure Test_3 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_pseudoprime");
   end Test_3;
   procedure Test_4 (T : in out Test_Case'Class);
   procedure Test_4 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_euler_pseudoprime");
   end Test_4;
   procedure Test_5 (T : in out Test_Case'Class);
   procedure Test_5 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_strong_pseudoprime");
   end Test_5;
   procedure Test_6 (T : in out Test_Case'Class);
   procedure Test_6 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_euler_plumb_pseudoprime");
   end Test_6;
   procedure Test_7 (T : in out Test_Case'Class);
   procedure Test_7 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_lucas_pseudoprime");
   end Test_7;
   procedure Test_8 (T : in out Test_Case'Class);
   procedure Test_8 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_strong_lucas_pseudoprime");
   end Test_8;
   procedure Test_9 (T : in out Test_Case'Class);
   procedure Test_9 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_extra_strong_lucas_pseudoprime");
   end Test_9;
   procedure Test_10 (T : in out Test_Case'Class);
   procedure Test_10 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_almost_extra_strong_lucas_pseudoprime");
   end Test_10;
   procedure Test_11 (T : in out Test_Case'Class);
   procedure Test_11 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_safe_prime");
   end Test_11;
   procedure Test_12 (T : in out Test_Case'Class);
   procedure Test_12 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_mersenne_prime");
   end Test_12;
   procedure Test_13 (T : in out Test_Case'Class);
   procedure Test_13 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_perrin_pseudoprime");
   end Test_13;
   procedure Test_14 (T : in out Test_Case'Class);
   procedure Test_14 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_frobenius_pseudoprime");
   end Test_14;
   procedure Test_15 (T : in out Test_Case'Class);
   procedure Test_15 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_frobenius_khashin_pseudoprime");
   end Test_15;
   procedure Test_16 (T : in out Test_Case'Class);
   procedure Test_16 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_frobenius_underwood_pseudoprime");
   end Test_16;
   procedure Test_17 (T : in out Test_Case'Class);
   procedure Test_17 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_catalan_pseudoprime");
   end Test_17;
   procedure Test_18 (T : in out Test_Case'Class);
   procedure Test_18 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_chen_prime");
   end Test_18;
   procedure Test_19 (T : in out Test_Case'Class);
   procedure Test_19 (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_delicate_prime");
   end Test_19;
   procedure Test_Proving (T : in out Test_Case'Class);
   procedure Test_Proving (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
   begin
      Replay ("is_aks_prime");
      Replay ("is_provable_prime");
   end Test_Proving;
   procedure Test_Certificates (T : in out Test_Case'Class);
   procedure Test_Certificates (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      use AUnit.Assertions;
      LF : constant Character := ASCII.LF;
      Header : constant String := "[MPU - Primality Certificate]" & LF &
        "Version 1.0" & LF & LF & "Proof for:" & LF;
      function Bls (N, Body_N, Fields : String) return String is
        (Header & "N " & N & LF & LF & "Type BLS5" & LF &
         "N " & Body_N & LF & Fields);
      Edges : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 3, 4, 2 ** 32 - 1, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63 + 1, U64'Last,
         18_446_744_073_709_551_557];
   begin
      for N of Edges loop
         declare
            Cert : constant String := Proving.Prime_Certificate (N);
         begin
            Assert (Proving.Verify_Prime (Cert) = (Is_Prime (N) = 2),
                    "certificate round trip" & N'Image);
            Assert ((Cert'Length = 0) = (Is_Prime (N) = 0),
                    "composite certificate is empty");
         end;
      end loop;
      Assert (Proving.Prime_Certificate (2) = Header & "N 2" & LF & LF &
              "Type Small" & LF & "N 2" & LF, "MPU Small formatting");
      Assert (not Proving.Verify_Prime (Header & "N 3" & LF &
              "Type Small" & LF & "N 2" & LF), "candidate mismatch");
      Assert (not Proving.Verify_Prime (Header &
              "N 18446744073709551616" & LF & "Type Small" & LF &
              "N 2" & LF), "non-native candidate");
      Assert (not Proving.Verify_Prime (Header & "N -2" & LF),
              "signed candidate rejected");
      Assert (not Proving.Verify_Prime ("garbage"), "bad header");
      Assert (not Proving.Verify_Prime (Header), "incomplete certificate");
      Assert (Proving.Verify_Prime (Bls ("101", "101", "----" & LF)),
              "BLS5 partial n-1 factorization");
      Assert (Proving.Verify_Prime (Bls ("13", "13", "----" & LF)),
              "BLS5 F above square root");
      Assert (Proving.Verify_Prime (Bls ("101", "101",
              "Q[1] 5" & LF & "----" & LF)), "BLS5 complete factors");
      Assert (not Proving.Verify_Prime (Bls ("101", "101", "")),
              "BLS5 missing terminator");
      Assert (not Proving.Verify_Prime (Bls ("101", "103", "----")),
              "BLS5 wrong candidate");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "Q[1] 25" & LF & "----")), "composite factor");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "Q[1] 3" & LF & "----")), "nondividing factor");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "Q[2] 5" & LF & "----")), "missing factor index");
      --  Q[1] 2 repeats the implicit Q[0] 2; PrimalityProving.pm accepts it.
      Assert (Proving.Verify_Prime (Bls ("101", "101",
              "Q[1] 2" & LF & "----")) = (Is_Prime (101) = 2),
              "repeated factor");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "A[0] 1" & LF & "----")), "witness out of range");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "A[0] 4" & LF & "----")), "witness gcd failure");
      Assert (not Proving.Verify_Prime (Bls ("127", "127", "----")),
              "insufficient factored part");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "Q[999999999999999999999999] 5" & LF & "----")),
              "index overflow");
      Assert (not Proving.Verify_Prime (Bls ("101", "101",
              "Q[1" & LF & "----")), "malformed field");
   end Test_Certificates;
   type Base_Kind is (Fermat, Euler, Strong);
   --  Run one of the three base-taking tests; -1 stands for a failed
   --  precondition, 0 and 1 for the Boolean result.
   function Run_Base_Test (K : Base_Kind; N, A : U64) return Integer is
      Value : Boolean;
   begin
      case K is
         when Fermat => Value := Is_Pseudoprime (N, A);
         when Euler => Value := Is_Euler_Pseudoprime (N, A);
         when Strong => Value := Is_Strong_Pseudoprime (N, A);
      end case;
      return Boolean'Pos (Value);
   exception
      when Ada.Assertions.Assertion_Error =>
         return -1;
   end Run_Base_Test;
   procedure Test_Small_N_Base (T : in out Test_Case'Class);
   procedure Test_Small_N_Base (T : in out Test_Case'Class) is
      pragma Unreferenced (T);
      use AUnit.Assertions;
   begin
      --  Criterion 1: N < 3 accepts any base; only N = 2 is a pseudoprime,
      --  which agrees with Is_Prime on this range.
      for K in Base_Kind loop
         for N in U64 range 0 .. 2 loop
            for A in U64 range 0 .. 1 loop
               Assert (Run_Base_Test (K, N, A)
                       = Boolean'Pos (Is_Prime (N) = 2),
                       K'Image & " small N" & N'Image & " base" & A'Image);
            end loop;
         end loop;
      end loop;
      --  Criterion 2: an even N gives False for the euler and strong
      --  forms before the base is read; 4 and 6 are composite.
      Assert (Is_Prime (4) = 0 and then Is_Prime (6) = 0,
              "even test inputs are composite");
      for K in Euler .. Strong loop
         for N in U64'(4) .. 6 loop
            for A in U64 range 0 .. 1 loop
               if N mod 2 = 0 then
                  Assert (Run_Base_Test (K, N, A) = 0,
                          K'Image & " even N" & N'Image & " base" & A'Image);
               end if;
            end loop;
         end loop;
      end loop;
      --  Criterion 3: for other N a base below 2 fails the precondition.
      for K in Base_Kind loop
         Assert (Run_Base_Test (K, 9, 1) = -1,
                 K'Image & " N 9 base 1 must fail the precondition");
         Assert (Run_Base_Test (K, 9, 0) = -1,
                 K'Image & " N 9 base 0 must fail the precondition");
         Assert (Run_Base_Test (K, 3, 1) = -1,
                 K'Image & " N 3 base 1 must fail the precondition");
      end loop;
      --  The Fermat form checks the base for every N >= 3, even or odd.
      Assert (Run_Base_Test (Fermat, 4, 1) = -1,
              "Fermat N 4 base 1 must fail the precondition");
   end Test_Small_N_Base;
   overriding procedure Register_Tests (T : in out Primality_Case) is
   begin
      Registration.Register_Routine
        (T, Test_Certificates'Access, "native certificates and BLS5");
      Registration.Register_Routine
        (T, Test_Small_N_Base'Access, "pseudoprime base small n");
      Registration.Register_Routine
        (T, Test_Proving'Access, "AKS and native proving fixtures");
      Registration.Register_Routine
        (T, Test_0'Access, "is_prime");
      Registration.Register_Routine
        (T, Test_1'Access, "is_prob_prime");
      Registration.Register_Routine
        (T, Test_2'Access, "is_bpsw_prime");
      Registration.Register_Routine
        (T, Test_3'Access, "is_pseudoprime");
      Registration.Register_Routine
        (T, Test_4'Access, "is_euler_pseudoprime");
      Registration.Register_Routine
        (T, Test_5'Access, "is_strong_pseudoprime");
      Registration.Register_Routine
        (T, Test_6'Access, "is_euler_plumb_pseudoprime");
      Registration.Register_Routine
        (T, Test_7'Access, "is_lucas_pseudoprime");
      Registration.Register_Routine
        (T, Test_8'Access, "is_strong_lucas_pseudoprime");
      Registration.Register_Routine
        (T, Test_9'Access, "is_extra_strong_lucas_pseudoprime");
      Registration.Register_Routine
        (T, Test_10'Access, "is_almost_extra_strong_lucas_pseudoprime");
      Registration.Register_Routine
        (T, Test_11'Access, "is_safe_prime");
      Registration.Register_Routine
        (T, Test_12'Access, "is_mersenne_prime");
      Registration.Register_Routine
        (T, Test_13'Access, "is_perrin_pseudoprime");
      Registration.Register_Routine
        (T, Test_14'Access, "is_frobenius_pseudoprime");
      Registration.Register_Routine
        (T, Test_15'Access, "is_frobenius_khashin_pseudoprime");
      Registration.Register_Routine
        (T, Test_16'Access, "is_frobenius_underwood_pseudoprime");
      Registration.Register_Routine
        (T, Test_17'Access, "is_catalan_pseudoprime");
      Registration.Register_Routine
        (T, Test_18'Access, "is_chen_prime");
      Registration.Register_Routine
        (T, Test_19'Access, "is_delicate_prime");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Primality_Case_Access'(new Primality_Case));
      return Result;
   end Suite;
end Compat_Primality;
