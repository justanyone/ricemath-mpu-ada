with Ada.Assertions;
with Ada.Calendar;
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
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
package body Compat_Big_Factor is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Ada.Strings.Unbounded;
   use Math_Prime_Util.Big;
   use Big_Fixture_Support;
   use type BI.Big_Integer;
   use type Ada.Containers.Count_Type;
      use type AUnit.Message_String;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   --  Rows of bigint_factor.tsv and of the three functions in
   --  bigint_moretests.tsv (the other rows there belong to primality).
   Factor_Rows : constant := 1_115;
   More_Rows : constant := 26;
   Expected_Rows : constant := Factor_Rows + More_Rows;
   --  Products of two 12-digit primes to factor in the seeded test.
   Seeded_Count : constant := 300;
   type Factor_Case is new Test_Case with null record;
   overriding function Name (T : Factor_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Factor_Case);
   function Is_More (F : String) return Boolean is
     (F in "cheb_factor" | "fermat_factor" | "lehman_factor");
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
   function Exp_Image (V : Fa.Prime_Power_Vector) return String is
      Text : Unbounded_String;
   begin
      if V.Is_Empty then
         return "undef";
      end if;
      for I in V.First_Index .. V.Last_Index loop
         if Length (Text) > 0 then
            Append (Text, ' ');
         end if;
         Append
           (Text, Image (V.Element (I).Prime) & "^"
            & Nat_Image (V.Element (I).Exponent));
      end loop;
      return To_String (Text);
   end Exp_Image;
   --  Optional argument Index, or Default when the row has fewer.
   function Arg_Or
     (C : Fixture_Support.Case_Record; Index : Positive;
      Default : BI.Big_Integer) return BI.Big_Integer is
     (if Natural (C.Args.Length) >= Index then Big_Arg (C, Index)
      else Default);
   --  Compute one fixture row; contract and parse errors map to ERROR.
   function Compute (C : Fixture_Support.Case_Record) return String is
      F : constant String := To_String (C.Func);
      N : constant BI.Big_Integer := Big_Arg (C, 1);
      Has_2 : constant Boolean := Natural (C.Args.Length) >= 2;
   begin
      if F = "factor" then
         return List_Image (Fa.Factor (N));
      elsif F = "factor_exp" then
         return Exp_Image (Fa.Factor_Exp (N));
      elsif F = "trial_factor" then
         return List_Image (Fa.Trial_Factor (N, Arg_Or (C, 2, 0)));
      elsif F = "ecm_factor" then
         return List_Image
           (Fa.Ecm_Factor (N, Arg_Or (C, 2, 0), Arg_Or (C, 3, 0),
                           Arg_Or (C, 4, 10)));
      elsif F = "holf_factor" then
         return List_Image
           (Fa.Holf_Factor (N, Arg_Or (C, 2, 8_000_000), Arg_Or (C, 3, 1)));
      elsif F = "pbrent_factor" then
         return List_Image
           (Fa.Pbrent_Factor (N, Arg_Or (C, 2, 4_000_000), Arg_Or (C, 3, 1)));
      elsif F = "pminus1_factor" then
         return List_Image
           (Fa.Pminus1_Factor (N, Arg_Or (C, 2, 1_000_000), Arg_Or (C, 3, 0)));
      elsif F = "pplus1_factor" then
         return List_Image (Fa.Pplus1_Factor (N, Arg_Or (C, 2, 200)));
      elsif F = "prho_factor" then
         return List_Image
           (Fa.Prho_Factor (N, Arg_Or (C, 2, 4_000_000), Arg_Or (C, 3, 3)));
      elsif F = "squfof_factor" then
         return List_Image (Fa.Squfof_Factor (N, Arg_Or (C, 2, 4_000_000)));
      elsif F = "cheb_factor" then
         return List_Image
           (Fa.Cheb_Factor (N, Arg_Or (C, 2, 0), Arg_Or (C, 3, 0)));
      elsif F = "fermat_factor" then
         return List_Image (Fa.Fermat_Factor (N, Arg_Or (C, 2, 64_000_000)));
      elsif F = "lehman_factor" then
         return List_Image (Fa.Lehman_Factor (N, Arg_Or (C, 2, 4_000_000)));
      elsif F = "divisors" then
         return List_Image
           (if Has_2 then Fa.Divisors (N, Big_Arg (C, 2))
            else Fa.Divisors (N));
      elsif F = "divisor_sum" then
         return Image (Fa.Divisor_Sum (N, Arg_Or (C, 2, 1)));
      elsif F = "euler_phi" then
         return Image (Fa.Euler_Phi (N));
      elsif F = "carmichael_lambda" then
         return Image (Fa.Carmichael_Lambda (N));
      elsif F = "moebius" then
         return Ada.Strings.Fixed.Trim
           (Fa.Moebius (N)'Image, Ada.Strings.Both);
      elsif F = "is_square_free" then
         return (if Fa.Is_Square_Free (N) then "1" else "0");
      elsif F = "prime_omega" then
         return Nat_Image (Fa.Prime_Omega (N));
      elsif F = "prime_bigomega" then
         return Nat_Image (Fa.Prime_Bigomega (N));
      end if;
      raise Program_Error with "unreplayed function " & F;
   exception
      when Constraint_Error | Ada.Assertions.Assertion_Error =>
         return "ERROR";
   end Compute;
   --  No fixture row is skipped: every row of the 21 functions is replayed
   --  and compared with its oracle. One line reports both files.
   procedure Replay (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_factor");
      More : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_moretests");
      Skipped : constant Natural := 0;
      Replayed, Selected_More : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
   begin
      Assert (T.Name /= null, "named factor replay");
      for C of Rows loop
         Check_Row ("bigint_factor.tsv", C, Compute (C));
         Replayed := Replayed + 1;
      end loop;
      for C of More loop
         if Is_More (To_String (C.Func)) then
            Selected_More := Selected_More + 1;
            Check_Row ("bigint_moretests.tsv", C, Compute (C));
            Replayed := Replayed + 1;
         end if;
      end loop;
      Assert (Natural (Rows.Length) = Factor_Rows,
              "all rows of bigint_factor.tsv are selected");
      Assert (Selected_More = More_Rows,
              "all factoring rows of bigint_moretests.tsv are selected");
      Ada.Text_IO.Put_Line
        ("timing replay seconds=" & Nat_Image
           (Natural (Ada.Calendar."-" (Ada.Calendar.Clock, Start))));
      Report ("compat_big_factor", Replayed, Skipped, Expected_Rows);
   end Replay;
   --  True when the list is ascending primes whose product is N.
   function Is_Prime_Factorization
     (V : Int_Vector; N : BI.Big_Integer) return Boolean is
     (Fa.Product (V) = N
      and then (for all I in V.First_Index .. V.Last_Index =>
                  Pr.Is_Prime (V.Element (I)) in 1 .. 2
                  and then (I = V.First_Index
                            or else V.Element (I - 1) <= V.Element (I))));
   --  300 seeded products of two 12-digit primes (a linear generator keeps
   --  the run repeatable), each factored and multiplied back.
   procedure Seeded_Products (T : in out Test_Case'Class) is
      Seed : BI.Big_Integer := 20_261_129;
      Low : constant BI.Big_Integer := 100_000_000_000;
      function Next_Twelve return BI.Big_Integer is
      begin
         Seed := (Seed * 6_364_136_223_846_793_005 + 1_442_695_040_888_963_407)
           mod 2 ** 64;
         return Pr.Next_Prime (Low + Seed mod 899_999_999_999);
      end Next_Twelve;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
   begin
      Assert (T.Name /= null, "named seeded products");
      for Case_No in 1 .. Seeded_Count loop
         declare
            P : constant BI.Big_Integer := Next_Twelve;
            Q : constant BI.Big_Integer := Next_Twelve;
            Got : constant Int_Vector := Fa.Factor (P * Q);
         begin
            Assert (Got.Length = 2, "two prime factors of product"
                    & Case_No'Image);
            Assert (Is_Prime_Factorization (Got, P * Q),
                    "factors are prime and multiply back" & Case_No'Image);
            Assert ((Got.Element (1) = BI.Min (P, Q)
                    and then Got.Element (2) = BI.Max (P, Q)),
                    "the factors are the seeded primes" & Case_No'Image);
         end;
      end loop;
      Ada.Text_IO.Put_Line
        ("timing seeded seconds=" & Nat_Image
           (Natural (Ada.Calendar."-" (Ada.Calendar.Clock, Start))));
   end Seeded_Products;
   --  Every fixture row of factor whose largest prime has 25 or more
   --  digits is factored again and checked to multiply back.
   procedure Large_Primes (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_factor");
      Floor : constant BI.Big_Integer := Value ("1000000000000000000000000");
      Checked : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
   begin
      Assert (T.Name /= null, "named large primes");
      for C of Rows loop
         if To_String (C.Func) = "factor" and then not C.Undef then
            declare
               N : constant BI.Big_Integer := Big_Arg (C, 1);
               Got : constant Int_Vector := Fa.Factor (N);
            begin
               if Got.Last_Element >= Floor then
                  Assert (Is_Prime_Factorization (Got, N),
                          "large-prime row multiplies back");
                  Assert (List_Image (Got) = To_String (C.Result),
                          "large-prime row matches the oracle");
                  Checked := Checked + 1;
               end if;
            end;
         end if;
      end loop;
      Assert (Checked >= 20, "25-digit prime factor rows were checked");
      Ada.Text_IO.Put_Line
        ("timing large seconds=" & Nat_Image
           (Natural (Ada.Calendar."-" (Ada.Calendar.Clock, Start))));
   end Large_Primes;
   --  True when every prime factor of X is at most B (trial division).
   function Smooth (X, B : BI.Big_Integer) return Boolean is
     (Fa.Trial_Factor (X, B).Last_Element <= B);
   --  True when the prime B is the largest prime of F + 1 and F - 1 has a
   --  prime above B: the p+1 case of the generator's rows.
   function Plus_Case (F, B : BI.Big_Integer) return Boolean is
     ((F + 1) mod B = 0 and then Smooth (F + 1, B)
      and then not Smooth (F - 1, B));
   --  The p+1 rows of bigint_factor.tsv above 2**64 that split into P and
   --  Q, checked without the fixture value: P * Q = N and both prime.
   --  Where B1 is a prime, the largest of P + 1 (or Q + 1), and P - 1 is
   --  not smooth below it (the generator's p+1 rows), the split comes back
   --  with that B1, and N alone with B1 one below it.
   procedure Pplus1_Smooth (T : in out Test_Case'Class) is
      Rows : constant Fixture_Support.Case_Vectors.Vector :=
        Fixture_Support.Load ("bigint_factor");
      Two_64 : constant BI.Big_Integer := Value ("18446744073709551616");
      Smooth_Cases : Natural := 0;
      Start : constant Ada.Calendar.Time := Ada.Calendar.Clock;
   begin
      Assert (T.Name /= null, "named p+1 smooth splits");
      for C of Rows loop
         if To_String (C.Func) = "pplus1_factor"
           and then Natural (C.Args.Length) = 2
           and then Big_Arg (C, 1) > Two_64
         then
            declare
               N : constant BI.Big_Integer := Big_Arg (C, 1);
               B1 : constant BI.Big_Integer := Big_Arg (C, 2);
               Got : constant Int_Vector := Fa.Pplus1_Factor (N, B1);
            begin
               if Got.Length = 2 then
                  declare
                     P : constant BI.Big_Integer := Got.Element (1);
                     Q : constant BI.Big_Integer := Got.Element (2);
                  begin
                     Assert (P * Q = N and then P <= Q,
                             "the split multiplies back in order");
                     Assert (Pr.Is_Prime (P) in 1 .. 2
                             and then Pr.Is_Prime (Q) in 1 .. 2,
                             "both parts of the split are prime");
                     if Pr.Is_Prime (B1) in 1 .. 2
                       and then (Plus_Case (P, B1) or else Plus_Case (Q, B1))
                     then
                        Smooth_Cases := Smooth_Cases + 1;
                        Assert (List_Image (Fa.Pplus1_Factor (N, B1))
                                = Image (P) & " " & Image (Q),
                                "B1 at the largest prime of p + 1 splits");
                        Assert (List_Image (Fa.Pplus1_Factor (N, B1 - 1))
                                = Image (N),
                                "B1 below the largest prime of p + 1 gives N");
                     end if;
                  end;
               end if;
            end;
         end if;
      end loop;
      Assert (Smooth_Cases >= 2, "the p+1 smooth rows were checked");
      Ada.Text_IO.Put_Line
        ("timing p+1 smooth seconds=" & Nat_Image
           (Natural (Ada.Calendar."-" (Ada.Calendar.Clock, Start)))
         & " cases=" & Nat_Image (Smooth_Cases));
   end Pplus1_Smooth;
   procedure Contracts (T : in out Test_Case'Class) is
      Bad : Boolean := False;
   begin
      Assert (T.Name /= null, "named factor contracts");
      Assert (List_Image (Fa.Factor (Value ("0"))) = "0", "factor 0");
      Assert (List_Image (Fa.Factor (Value ("1"))) = "undef", "factor 1");
      Assert (Fa.Moebius (Value ("-30")) = -1, "moebius of a negative");
      Assert (Fa.Euler_Phi (Value ("0")) = 0, "phi 0");
      Assert (Fa.Prime_Omega (Value ("360")) = 3, "omega 360");
      Assert (Fa.Prime_Bigomega (Value ("360")) = 6, "bigomega 360");
      Assert (Fa.Divisors (Value ("12")).Length = 6, "divisors 12");
      Assert (Fa.Divisor_Sum (Value ("12")) = 28, "sigma 12");
      Assert (Fa.Carmichael_Lambda (Value ("8")) = 2, "lambda 8");
      begin
         declare
            Unused : constant Int_Vector := Fa.Factor (Value ("-5"));
         begin
            Bad := Unused.Is_Empty;
         end;
      exception
         when Constraint_Error | Ada.Assertions.Assertion_Error =>
            Bad := True;
      end;
      Assert (Bad, "a negative Factor input is a contract error");
   end Contracts;
   overriding function Name (T : Factor_Case) return AUnit.Message_String is
     (AUnit.Format ("Big factor"));
   overriding procedure Register_Tests (T : in out Factor_Case) is
   begin
      Registration.Register_Routine (T, Replay'Access, "complete fixtures");
      Registration.Register_Routine
        (T, Seeded_Products'Access, "seeded products");
      Registration.Register_Routine
        (T, Large_Primes'Access, "25-digit prime factors");
      Registration.Register_Routine
        (T, Contracts'Access, "contract errors");
      Registration.Register_Routine
        (T, Pplus1_Smooth'Access, "p+1 smooth splits");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Factor_Case));
      return Result;
   end Suite;
end Compat_Big_Factor;
