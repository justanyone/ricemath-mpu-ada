with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Caller;
with AUnit.Test_Fixtures;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Proving; use Math_Prime_Util.Proving;

package body Compat_Proving is
   use Math_Prime_Util;
   use type U64;
   use type Primality.Prime_Result;
   type Proving_Case is new AUnit.Test_Fixtures.Test_Fixture with null record;
   package Caller is new AUnit.Test_Caller (Proving_Case);
   LF : constant Character := ASCII.LF;
   Header : constant String := "[MPU - Primality Certificate]" & LF &
     "Version 1.0" & LF & LF & "Proof for:" & LF;

   function Small (N, Body_N : String) return String;
   function Small (N, Body_N : String) return String is
     (Header & "N " & N & LF & "Type Small" & LF & "N " & Body_N & LF);
   function Bls (N, Body_N, Fields : String) return String;
   function Bls (N, Body_N, Fields : String) return String is
     (Header & "N " & N & LF & LF & "Type BLS5" & LF &
      "N " & Body_N & LF & Fields);

   procedure Check (Text : String; Expected : Verify_Status; Label : String);
   procedure Check (Text : String; Expected : Verify_Status; Label : String) is
   begin
      Assert (Verify_Prime_Status (Text) = Expected, Label & " status");
      Assert (Verify_Prime (Text) = (Expected = Proven), Label & " Boolean");
   end Check;

   procedure Outcomes (Unused_T : in out Proving_Case);
   procedure Outcomes (Unused_T : in out Proving_Case) is
      Edges : constant array (Positive range <>) of U64 :=
        [0, 1, 2, 3, 4, 2 ** 32 - 1, 2 ** 32 + 1,
         2 ** 63 - 1, 2 ** 63 + 1, U64'Last,
         18_446_744_073_709_551_557];
      Large : constant String := "18446744073709551616";
      Shifted : String (Integer'Last - Header'Length + 1 .. Integer'Last);
   begin
      --  Replay compat_primality's native certificate and BLS5 cases.
      for N of Edges loop
         Check (Prime_Certificate (N),
           (if Primality.Is_Prime (N) = 2 then Proven else Malformed),
           "native edge" & N'Image);
      end loop;
      Check (Small ("2", "2"), Proven, "Small prime");
      Check (Small ("9", "9"), Not_Proven, "Small composite");
      Check (Small ("3", "2"), Not_Proven, "candidate mismatch");
      Check (Small (Large, "2"), Unsupported, "non-native candidate");
      Check (Small ("2", Large), Unsupported, "non-native proof");
      Check (Header & "N -2" & LF, Malformed, "signed candidate");
      Check ("garbage", Malformed, "bad header");
      Check ("", Malformed, "empty certificate");
      Check (Header, Malformed, "incomplete certificate");
      Check (Header & "N 2" & LF & "Type UNKNOWN" & LF,
             Unsupported, "unknown kind");
      Check (Header & "N 2" & LF & "invalid kind" & LF,
             Malformed, "missing Type keyword");
      Check (Bls ("101", "101", "----" & LF), Proven, "partial factors");
      Check (Bls ("13", "13", "----" & LF), Proven, "F above sqrt");
      Check (Bls ("101", "101", "Q[1] 5" & LF & "----" & LF),
             Proven, "complete factors");
      Check (Bls ("101", "101", ""), Malformed, "missing terminator");
      Check (Bls ("101", "103", "----"), Not_Proven, "BLS mismatch");
      Check (Bls ("101", "101", "Q[1] 25" & LF & "----"),
             Not_Proven, "composite factor");
      Check (Bls ("101", "101", "Q[1] 3" & LF & "----"),
             Not_Proven, "nondividing factor");
      Check (Bls ("101", "101", "Q[2] 5" & LF & "----"),
             Malformed, "missing index");
      Check (Bls ("101", "101", "Q[1] 2" & LF & "----"),
             Not_Proven, "duplicate factor");
      Check (Bls ("101", "101", "A[0] 1" & LF & "----"),
             Not_Proven, "witness range");
      Check (Bls ("101", "101", "A[0] 4" & LF & "----"),
             Not_Proven, "witness gcd");
      Check (Bls ("127", "127", "----"), Not_Proven, "insufficient factors");
      Check (Bls ("101", "101", "Q[999999999999999999999999] 5" & LF &
             "----"), Unsupported, "index overflow");
      Check (Bls ("101", "101", "Q[1" & LF & "----"),
             Malformed, "malformed field");
      Check (Bls ("101", "101", "Q[1] " & Large & LF & "----"),
             Unsupported, "factor overflow");
      Check (Bls ("101", "101", "A[0] " & Large & LF & "----"),
             Unsupported, "witness overflow");
      Check (Small (Large & "x", "2"), Malformed, "invalid decimal");
      Check (Small ("0", "0"), Not_Proven, "zero");
      Check (Small ("1", "1"), Not_Proven, "one");
      Check (Small ("18446744073709551615", "18446744073709551615"),
             Not_Proven, "U64 maximum");
      Check (Small ("340282366920938463463374607431768211455", "2"),
             Unsupported, "U128 maximum");
      Check (Bls ("91", "91", "----"), Not_Proven, "composite BLS5");
      Check (Bls ("101", "101", "A[0] 101" & LF & "----"),
             Not_Proven, "witness at modulus");
      Check (Bls ("101", "101", "A[0] 2" & LF & "A[0] 2" & LF &
             "----"), Malformed, "duplicate witness");
      Check (Bls ("101", "101", "A[1] 2" & LF & "----"),
             Malformed, "witness without factor");
      Check (Bls ("101", "101", "Q[64] 5" & LF & "----"),
             Malformed, "index outside proof array");
      Check (Bls ("101", "101", "Q[x] 5" & LF & "----"),
             Malformed, "invalid index");
      Check (Bls ("101", "101", "Q[1] x" & LF & "----"),
             Malformed, "invalid factor");
      Check (Bls ("101", "101", "----" & LF & "----"),
             Malformed, "extra proof data");
      Check (Small ("2", "2") & "extra", Malformed, "Small extra data");
      Check (Header & "N 2" & LF & "Type" & LF, Malformed, "missing kind");
      Check (Header & "N 2" & LF & "Type Small" & LF,
             Malformed, "missing proof N");
      Check (Small ("2x", "2"), Malformed, "invalid candidate");
      Check (Small ("2", "x"), Malformed, "invalid proof candidate");
      Shifted := Header;
      Check (Shifted, Malformed, "String upper bound");
      Check (" " & ASCII.HT & ASCII.CR, Malformed, "only whitespace");
      Check ("# comment" & LF & Prime_Certificate (2), Proven, "comment");
   end Outcomes;

   procedure Generated (Unused_T : in out Proving_Case);
   procedure Generated (Unused_T : in out Proving_Case) is
      Count : Natural := 0;
   begin
      for N in U64 range 2 .. 4_999 loop
         if Primality.Is_Prime (N) = 2 then
            Check (Prime_Certificate (N), Proven, "generated" & N'Image);
            Count := Count + 1;
         end if;
      end loop;
      Assert (Count = 669, "all primes below 5000");
   end Generated;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Caller.Create ("proving outcomes", Outcomes'Access));
      Result.Add_Test (Caller.Create ("proving generated", Generated'Access));
      return Result;
   end Suite;
end Compat_Proving;
