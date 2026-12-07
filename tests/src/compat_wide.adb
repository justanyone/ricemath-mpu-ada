with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Caller;
with AUnit.Test_Fixtures;
with Fixture_Support; use Fixture_Support;
with Math_Prime_Util.Factor.Wide;
with Math_Prime_Util.Int.Wide;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Modular;
with Math_Prime_Util.Primality;
with Math_Prime_Util.Random; use Math_Prime_Util.Random;
with Math_Prime_Util.Random_Primes; use Math_Prime_Util.Random_Primes;
package body Compat_Wide is
   use Ada.Strings.Unbounded;
   use Math_Prime_Util;
   use type U64;
   use type U128;
   use type Primality.Prime_Result;
   type Wide_Case is new AUnit.Test_Fixtures.Test_Fixture with null record;
   package Caller is new AUnit.Test_Caller (Wide_Case);
   type Native_Values is array (Positive range <>) of U64;
   Edges : constant Native_Values :=
     [0, 1, 2, 3, 4, 341, 561, 1_373_653,
      2 ** 32 - 1, 2 ** 32, 2 ** 32 + 1,
      2 ** 63 - 1, 2 ** 63, 2 ** 63 + 1, U64'Last - 1, U64'Last];
   procedure Power (Unused_T : in out Wide_Case);
   procedure Power (Unused_T : in out Wide_Case) is
      type Power_Row is record
         A, K, N, Expected : U128;
      end record;
      Rows : constant array (1 .. 7) of Power_Row :=
        [(0, 0, 1, 0), (U128'Last, 0, U128'Last, 1),
         (0, U128'Last, 7, 0),
         (18446744073709551619, 2, 2 ** 127 - 1, 110680464442257309707),
         (U128'Last, U128'Last, U128'Last - 158,
          35898014598534873870144428801907492363),
         (U128'Last - 1, 2, U128'Last, 1),
         (U128'Last, 123, 2 ** 127, 2 ** 127 - 1)];
   begin
      for R of Rows loop
         Assert (Int.Wide.Powmod (R.A, R.K, R.N) = R.Expected,
                 "independent modular residue A=" & R.A'Image);
      end loop;
   end Power;
   procedure Parity (Unused_T : in out Wide_Case);
   procedure Parity (Unused_T : in out Wide_Case) is
      N : U64 := 20_261_128;
   begin
      --  Exactly 20,000 cases: explicit edges followed by seeded U64s.
      for I in 1 .. 20_000 loop
         N := (if I <= Edges'Length then Edges (I)
               else N * 6_364_136_223_846_793_005 + 1);
         Assert (Primality.Is_Prime (U128 (N)) =
           (Primality.Is_Prime (N) /= 0), "parity seed 20261128 N=" & N'Image);
      end loop;
   end Parity;
   procedure Replay (Unused_T : in out Wide_Case);
   procedure Replay (Unused_T : in out Wide_Case) is
      N : U128;
      Selected, Replayed, Skipped : Natural := 0;
   begin
      --  Each skip comment names its fixture, exact line and range error.
      for C of Load ("bigint_primality") loop
         if C.Func = "is_prime" or else C.Func = "is_prob_prime"
           or else C.Func = "is_bpsw_prime"
         then
            Selected := Selected + 1;
            if Parse_U128 (To_String (C.Args (1)), N) then
               Assert (Primality.Is_Prime (N) = (C.Result /= "0"),
                 "bigint_primality.tsv line" & C.Line_Number'Image);
               Replayed := Replayed + 1;
            else
               Ada.Text_IO.Put_Line ("--  SKIP bigint_primality.tsv line" &
                 C.Line_Number'Image & ": argument exceeds U128");
               Skipped := Skipped + 1;
            end if;
         end if;
      end loop;
      Ada.Text_IO.Put_Line ("bigint_primality selected=" & Selected'Image &
        " replayed=" & Replayed'Image & " skipped=" & Skipped'Image);
      Ada.Text_IO.Put_Line ("replay bigint_primality replayed=" &
        Replayed'Image & " skipped=" & Skipped'Image);
      Assert (Selected = 384 and then Replayed = 198 and then Skipped = 186
        and then Replayed + Skipped = Selected, "wide replay accounting");
   end Replay;
   procedure Random_Miller (Unused_T : in out Wide_Case);
   procedure Random_Miller (Unused_T : in out Wide_Case) is
      G, H : Generator;
      A, B : Boolean;
      Tail_G, Tail_H : Byte_Array (1 .. 2048);
      Values : constant array (1 .. 7) of U128 :=
        [2 ** 64 + 1, 2 ** 64 + 13, 2 ** 127 - 1, U128'Last,
         U128'Last - 158, U128 (U64'Last) ** 2, 2 ** 64 + 2];
   begin
      for N of Edges loop
         for K of Native_Values'[1, 2, 20, U64'Last] loop
            Csrand (G, [1 .. 40 => 0]);
            Csrand (H, [1 .. 40 => 0]);
            --  U64'Last rounds is only used on the small shortcut cases.
            if K /= U64'Last or else N < 100 then
               Miller_Rabin_Random (G, N, K, A);
               Miller_Rabin_Random (H, U128 (N), K, B);
               Assert (A = B, "MR outcome parity");
               Random_Bytes (G, Tail_G);
               Random_Bytes (H, Tail_H);
               Assert (Tail_G = Tail_H, "MR stream parity");
            end if;
         end loop;
      end loop;
      for N of Values loop
         Csrand (G, [1 .. 40 => 0]);
         Miller_Rabin_Random (G, N, 20, A);
         Assert (A = Primality.Is_Prime (N), "wide random MR");
      end loop;
   end Random_Miller;
   subtype Wide_Result is Factor.Wide.Wide_Factor_Result;
   function Img (X : U128) return String;
   function Img (X : U128) return String is
      S : constant String := X'Image;
   begin
      return S (S'First + 1 .. S'Last);
   end Img;
   --  Product of the slots and the cofactor, wrapped to catch overflow.
   function Product (R : Wide_Result) return U128;
   function Product (R : Wide_Result) return U128 is
      P : U128 := R.Cofactor;
   begin
      for I in 1 .. R.Count loop
         P := P * R.Value (I);
      end loop;
      return P;
   end Product;
   procedure Wide_Conventions (Unused_T : in out Wide_Case);
   procedure Wide_Conventions (Unused_T : in out Wide_Case) is
      Zero : constant Wide_Result := Factor.Wide.Factor (0);
      One : constant Wide_Result := Factor.Wide.Factor (1);
      --  2**70 * 3**5 * 11**2 * 13: repeated primes, wide input.
      Input : constant U128 := 2 ** 70 * 243 * 121 * 13;
      Rep : constant Wide_Result := Factor.Wide.Factor (Input);
      Top : constant Wide_Result := Factor.Wide.Factor (2 ** 127);
   begin
      Assert (Zero.Complete and then Zero.Count = 1
              and then Zero.Value (1) = 0 and then Zero.Cofactor = 1,
              "zero has one zero entry");
      Assert (One.Complete and then One.Count = 0 and then One.Cofactor = 1,
              "one has no entries");
      Assert (Rep.Complete and then Rep.Cofactor = 1,
              "repeated primes complete");
      Assert (Rep.Count = 70 + 5 + 2 + 1, "repeated prime count");
      for I in 1 .. 70 loop
         Assert (Rep.Value (I) = 2, "twos first");
      end loop;
      for I in 71 .. 75 loop
         Assert (Rep.Value (I) = 3, "threes next");
      end loop;
      Assert (Rep.Value (76) = 11 and then Rep.Value (77) = 11
              and then Rep.Value (78) = 13, "ascending tail");
      Assert (Top.Complete and then Top.Count = 127
              and then (for all I in 1 .. 127 => Top.Value (I) = 2),
              "127 slots are enough");
   end Wide_Conventions;
   procedure Wide_Failed_Split (Unused_T : in out Wide_Case);
   procedure Wide_Failed_Split (Unused_T : in out Wide_Case) is
      P61 : constant U128 := 2 ** 61 - 1;
      P31 : constant U128 := 2 ** 31 - 1;
      Input : constant U128 := 2 * 2 * 3 * P61 * P31;
      --  A budget of one step cannot split the product of two primes.
      R : constant Wide_Result := Factor.Wide.Factor (Input, 1);
      Full : constant Wide_Result := Factor.Wide.Factor (Input);
   begin
      Assert (not R.Complete, "split failed");
      Assert (R.Count = 3 and then R.Value (1) = 2 and then R.Value (2) = 2
              and then R.Value (3) = 3, "confirmed primes kept");
      Assert (R.Cofactor = P61 * P31, "cofactor is the unsplit product");
      Assert (not Primality.Is_Prime (R.Cofactor), "cofactor is composite");
      Assert (Product (R) = Input, "product equals input");
      Assert (Full.Complete and then Full.Count = 5
              and then Full.Value (4) = P31 and then Full.Value (5) = P61,
              "default budget splits the same input");
   end Wide_Failed_Split;
   procedure Wide_Laws (Unused_T : in out Wide_Case);
   procedure Wide_Laws (Unused_T : in out Wide_Case) is
      type Inputs is array (Positive range <>) of U128;
      Fixed : constant Inputs :=
        [2 ** 64, 2 ** 64 + 1, 2 ** 64 + 13, 2 ** 127 - 1, 2 ** 127,
         U128'Last, U128'Last - 158, U128 (U64'Last) ** 2,
         18_446_743_979_220_271_189 * 3, 36_803_912_137_803_496_523,
         36_832_540_935_240_707_603, 10 ** 30, 10 ** 38,
         (2 ** 61 - 1) * (2 ** 61 - 1) * 4];
      Seed : U64 := 20_261_128;
      A, B : U128;
      procedure Check (N : U128);
      procedure Check (N : U128) is
         R : constant Wide_Result := Factor.Wide.Factor (N);
      begin
         for I in 1 .. R.Count loop
            Assert (Primality.Is_Prime (R.Value (I)),
                    "factor is prime for " & Img (N));
         end loop;
         Assert (Product (R) = N, "product for " & Img (N));
         Assert (R.Complete = (R.Cofactor = 1),
                 "complete flag for " & Img (N));
      end Check;
      function Next return U128;
      function Next return U128 is
      begin
         Seed := Seed * 6_364_136_223_846_793_005 + 1_442_695_040_888_963_407;
         return U128 (Seed / 2 ** 24);
      end Next;
   begin
      for N of Fixed loop
         Check (N);
      end loop;
      --  Seeded products of two 40-bit values: wide, with modest factors.
      for I in 1 .. 60 loop
         A := 2 ** 33 + Next mod 2 ** 39;
         B := 2 ** 33 + Next mod 2 ** 39;
         Check (A * B);
      end loop;
      for I in 1 .. 24 loop
         Check (2 ** 64 + U128 (I));
      end loop;
   end Wide_Laws;
   procedure Wide_Parity (Unused_T : in out Wide_Case);
   procedure Wide_Parity (Unused_T : in out Wide_Case) is
      N : U64 := 20_261_129;
   begin
      for I in 1 .. 2_000 loop
         N := (if I <= Edges'Length then Edges (I)
               else N * 6_364_136_223_846_793_005 + 1);
         declare
            L : constant Factor.Factor_List := Factor.Factor (N);
            W : constant Wide_Result := Factor.Wide.Factor (U128 (N));
         begin
            Assert (W.Complete and then W.Cofactor = 1
                    and then W.Count = L.Count, "parity count N=" & N'Image);
            for J in 1 .. L.Count loop
               Assert (W.Value (J) = U128 (L.Value (J)),
                       "parity factor N=" & N'Image);
            end loop;
         end;
      end loop;
   end Wide_Parity;
   --  True when the text holds a decimal run that exceeds U64.
   function Has_Wide_Number (Text : String) return Boolean;
   function Has_Wide_Number (Text : String) return Boolean is
      First : Natural := 0;
      Dummy : U64;
      function Over (A, B : Positive) return Boolean is
        (not Parse_U64 (Text (A .. B), Dummy));
   begin
      for I in Text'Range loop
         if Text (I) in '0' .. '9' then
            if First = 0 then
               First := I;
            end if;
            if I = Text'Last or else Text (I + 1) not in '0' .. '9' then
               if Over (First, I) then
                  return True;
               end if;
               First := 0;
            end if;
         end if;
      end loop;
      return False;
   end Has_Wide_Number;
   type Pair is record
      P : U128;
      E : Positive;
   end record;
   type Pairs is array (1 .. 127) of Pair;
   procedure Group
     (R : Wide_Result; Out_Pairs : out Pairs; Last : out Natural);
   procedure Group
     (R : Wide_Result; Out_Pairs : out Pairs; Last : out Natural)
   is
   begin
      Out_Pairs := [others => (0, 1)];
      Last := 0;
      for I in 1 .. R.Count loop
         if Last > 0 and then Out_Pairs (Last).P = R.Value (I) then
            Out_Pairs (Last).E := Out_Pairs (Last).E + 1;
         else
            Last := Last + 1;
            Out_Pairs (Last) := (R.Value (I), 1);
         end if;
      end loop;
   end Group;
   --  Functions selected from the wide rows that the wide factors decide.
   function Is_Derived (Name : String) return Boolean;
   function Is_Derived (Name : String) return Boolean is
     (Name in "factor" | "factor_exp" | "prime_omega" | "prime_bigomega"
        | "prime_signature" | "is_square_free" | "is_semiprime"
        | "is_almost_prime" | "squarefree_kernel" | "powerfree_part"
        | "is_cyclic");
   procedure Wide_Laws_And_Parity (T : in out Wide_Case);
   procedure Wide_Laws_And_Parity (T : in out Wide_Case) is
   begin
      Wide_Laws (T);
      Wide_Parity (T);
   end Wide_Laws_And_Parity;
   procedure Wide_Replay (Unused_T : in out Wide_Case);
   procedure Wide_Replay (Unused_T : in out Wide_Case) is
      Selected, Replayed, Skipped : Natural := 0;
      Wide_Rows, Wide_Replayed, Wide_Skipped : Natural := 0;
      procedure Skip (C : Case_Record; Wide : Boolean; Reason : String);
      procedure Skip (C : Case_Record; Wide : Boolean; Reason : String) is
      begin
         Ada.Text_IO.Put_Line ("--  SKIP factor.tsv line" &
           C.Line_Number'Image & ": " & Reason);
         if Is_Derived (To_String (C.Func)) then
            Skipped := Skipped + 1;
         end if;
         if Wide then
            Wide_Skipped := Wide_Skipped + 1;
         end if;
      end Skip;
      --  Returns the expected text and sets Ok False when the row is not
      --  decided by the factor list.
      procedure Replay_Row (C : Case_Record; Wide : Boolean);
      procedure Replay_Row (C : Case_Record; Wide : Boolean) is
         F : constant String := To_String (C.Func);
         Arg : constant String := To_String (C.Args (1));
         N : U128;
         K : U64 := 2;
         Count : Natural;
         Text : Unbounded_String;
         Expect_Empty : Boolean := False;
         Last : Natural;
         Group_Pairs : Pairs;
         Part : U128;
         Truth : Boolean := False;
      begin
         if C.Error then
            Skip (C, Wide, "fixture row expects an error");
            return;
         elsif (for some Ch of Arg => Ch not in '0' .. '9') then
            Skip (C, Wide, "signed or non-numeric argument");
            return;
         elsif F = "is_almost_prime" then
            --  Arguments are K then N; K may itself exceed U64.
            if not Parse_U64 (Arg, K) then
               Skip (C, Wide, "count K exceeds U64, N is not wide");
               return;
            end if;
            if not Parse_U128 (To_String (C.Args (2)), N) then
               Skip (C, Wide, "argument exceeds U128");
               return;
            end if;
         elsif not Parse_U128 (Arg, N) then
            Skip (C, Wide, "argument exceeds U128");
            return;
         elsif F = "powerfree_part" and then Natural (C.Args.Length) > 1 then
            if not Parse_U64 (To_String (C.Args (2)), K) or else K < 2 then
               Skip (C, Wide, "power below two");
               return;
            end if;
         end if;
         declare
            R : constant Wide_Result := Factor.Wide.Factor (N);
         begin
            Assert (R.Complete, "complete factorization, line" &
                    C.Line_Number'Image);
            Group (R, Group_Pairs, Last);
            Count := R.Count;
            if F = "factor" then
               for I in 1 .. Count loop
                  Append (Text, (if I > 1 then " " else "")
                          & Img (R.Value (I)));
               end loop;
               Expect_Empty := Count = 0;
            elsif F = "factor_exp" then
               for I in 1 .. Last loop
                  Append (Text, (if I > 1 then " " else "")
                    & Img (Group_Pairs (I).P) & "^"
                    & Img (U128 (Group_Pairs (I).E)));
               end loop;
               Expect_Empty := Count = 0;
            elsif F = "prime_omega" then
               Append (Text, Img (U128 (Last)));
            elsif F = "prime_bigomega" then
               Append (Text, Img (U128 (Count)));
            elsif F = "prime_signature" then
               --  Exponents, descending.
               for Level in reverse 1 .. 127 loop
                  for I in 1 .. Last loop
                     if Group_Pairs (I).E = Level then
                        Append (Text, (if Length (Text) > 0 then " " else "")
                          & Img (U128 (Level)));
                     end if;
                  end loop;
               end loop;
               Expect_Empty := Count = 0;
            elsif F = "is_square_free" then
               Truth := N /= 0 and then
                 (for all I in 1 .. Last => Group_Pairs (I).E = 1);
               Append (Text, (if Truth then "1" else "0"));
            elsif F = "is_semiprime" then
               Truth := N /= 0 and then Count = 2;
               Append (Text, (if Truth then "1" else "0"));
            elsif F = "is_almost_prime" then
               Truth := (if N = 0 then False else U64 (Count) = K);
               Append (Text, (if Truth then "1" else "0"));
            elsif F = "squarefree_kernel" then
               Part := 1;
               for I in 1 .. Last loop
                  Part := Part * Group_Pairs (I).P;
               end loop;
               Append (Text, Img (Part));
            elsif F = "powerfree_part" then
               Part := 1;
               for I in 1 .. Last loop
                  for J in 1 .. Group_Pairs (I).E mod Natural (K) loop
                     Part := Part * Group_Pairs (I).P;
                  end loop;
               end loop;
               Append (Text, Img (Part));
            elsif F = "is_cyclic" then
               --  gcd (N, phi (N)) = 1, with phi built from the pairs.
               Part := 1;
               for I in 1 .. Last loop
                  for J in 2 .. Group_Pairs (I).E loop
                     Part := Part * Group_Pairs (I).P;
                  end loop;
                  Part := Part * (Group_Pairs (I).P - 1);
               end loop;
               Truth := N /= 0 and then Int.Wide.Gcd (N, Part) = 1;
               Append (Text, (if Truth then "1" else "0"));
            else
               Assert (False, "unhandled derived function " & F);
            end if;
            if Expect_Empty then
               Assert (C.Undef, F & " empty list, line" &
                       C.Line_Number'Image);
            else
               Assert (To_String (Text) = To_String (C.Result),
                 F & " " & Arg & " line" & C.Line_Number'Image & " got "
                 & To_String (Text) & " want " & To_String (C.Result));
            end if;
            Replayed := Replayed + 1;
            if Wide then
               Wide_Replayed := Wide_Replayed + 1;
            end if;
         end;
      end Replay_Row;
   begin
      for C of Load ("factor") loop
         declare
            Wide : Boolean := Has_Wide_Number (To_String (C.Result));
         begin
            for A of C.Args loop
               Wide := Wide or else Has_Wide_Number (To_String (A));
            end loop;
            if Wide then
               Wide_Rows := Wide_Rows + 1;
            end if;
            if Is_Derived (To_String (C.Func)) then
               Selected := Selected + 1;
               Replay_Row (C, Wide);
            elsif Wide then
               --  Replayed through Big by compat_big_native_wide_2.
               Skip (C, True, "function " & To_String (C.Func) &
                 " is not decided by the factor list alone");
            end if;
         end;
      end loop;
      Ada.Text_IO.Put_Line ("factor.tsv wide selected=" & Selected'Image &
        " replayed=" & Replayed'Image & " skipped=" & Skipped'Image &
        " wide_rows=" & Wide_Rows'Image & " wide_replayed=" &
        Wide_Replayed'Image & " wide_skipped=" & Wide_Skipped'Image);
      Ada.Text_IO.Put_Line ("replay factor replayed=" &
        Wide_Replayed'Image & " skipped=" & Wide_Skipped'Image);
      Assert (Replayed + Skipped = Selected, "selected row accounting");
      Assert (Wide_Rows = 52 and then Wide_Replayed + Wide_Skipped = 52,
              "all 52 wide rows are accounted for");
      Assert (Replayed > 0, "some rows replayed");
   end Wide_Replay;
   procedure Wide_Scope (Unused_T : in out Wide_Case);
   procedure Wide_Scope (Unused_T : in out Wide_Case) is
      R : Wide_Result;
   begin
      Assert (R.Value'Length = 127 and then R.Count = 0 and then R.Complete
              and then R.Cofactor = 1, "result fields and 127 slots");
      Assert (Factor.Wide.Wide_Factor_Values'Length = 127, "slot type");
   end Wide_Scope;
   --  True when K is a multiple of the Fibonacci period modulo N: the pair
   --  (F (K), F (K+1)) is (0, 1). Fast doubling in U128, N above one.
   function Returns_To_Start (K, N : U128) return Boolean;
   function Returns_To_Start (K, N : U128) return Boolean is
      X : U128 := 0;
      Y : U128 := 1 mod N;
      C, D, Twice : U128;
      Mask : U128 := 2 ** 127;
   begin
      while Mask > 0 loop
         Twice := Int.Wide.Submod (Int.Wide.Addmod (Y, Y, N), X, N);
         C := Int.Wide.Mulmod (X, Twice, N);
         D := Int.Wide.Addmod (Int.Wide.Mulmod (X, X, N),
                               Int.Wide.Mulmod (Y, Y, N), N);
         if (K and Mask) = 0 then
            X := C;
            Y := D;
         else
            X := D;
            Y := Int.Wide.Addmod (C, D, N);
         end if;
         Mask := Mask / 2;
      end loop;
      return X = 0 and then Y = 1 mod N;
   end Returns_To_Start;
   --  Period is the Pisano period of N when it returns to (0, 1) and no
   --  quotient by a distinct prime divisor does (the periods are exactly
   --  the multiples of the least one).
   function Is_Pisano_Period (N, Period : U128) return Boolean;
   function Is_Pisano_Period (N, Period : U128) return Boolean is
      R : constant Wide_Result := Factor.Wide.Factor (Period);
      Ok : Boolean := R.Complete and then Returns_To_Start (Period, N);
   begin
      for I in 1 .. R.Count loop
         if I = 1 or else R.Value (I) /= R.Value (I - 1) then
            Ok := Ok and then
              not Returns_To_Start (Period / R.Value (I), N);
         end if;
      end loop;
      return Ok;
   end Is_Pisano_Period;
   procedure Wide_Pisano_Api (Unused_T : in out Wide_Case);
   procedure Wide_Pisano_Api (Unused_T : in out Wide_Case) is
      W : Modular.Optional_U128;
      L : Int.Optional_U64;
      F0, F1, Next, Period : U64;
      N : U64;
      Expect : U128;
      Beyond : Natural := 0;
   begin
      W := Modular.Pisano_Period_Wide (0);
      Assert (not W.Defined, "wide zero is undefined");
      L := Modular.Pisano_Period (0);
      Assert (L.Defined and then L.Value = 0, "legacy zero is zero");
      W := Modular.Pisano_Period_Wide (1);
      Assert (W.Defined and then W.Value = 1, "wide one");
      for M in U64 range 2 .. 100 loop
         F0 := 0;
         F1 := 1;
         Period := 0;
         loop
            Next := (F0 + F1) mod M;
            F0 := F1;
            F1 := Next;
            Period := Period + 1;
            exit when F0 = 0 and then F1 = 1;
         end loop;
         W := Modular.Pisano_Period_Wide (M);
         L := Modular.Pisano_Period (M);
         Assert (W.Defined and then W.Value = U128 (Period),
                 "wide least period" & M'Image);
         Assert (L.Defined and then L.Value = Period,
                 "legacy least period" & M'Image);
      end loop;
      for C of For_Function (Load ("modular"), "pisano_period") loop
         if Parse_U64 (To_String (C.Args (1)), N)
           and then Parse_U128 (To_String (C.Result), Expect)
         then
            W := Modular.Pisano_Period_Wide (N);
            L := Modular.Pisano_Period (N);
            if N = 0 then
               Assert (not W.Defined, "wide zero row");
            else
               Assert (W.Defined and then W.Value = Expect,
                       "wide period, modular.tsv line" & C.Line_Number'Image);
            end if;
            if Expect > U128 (U64'Last) then
               --  The legacy API cannot hold this period.
               Assert (not L.Defined,
                       "legacy overflow, modular.tsv line" &
                       C.Line_Number'Image);
               Beyond := Beyond + 1;
            else
               Assert (L.Defined and then U128 (L.Value) = Expect,
                       "legacy period, modular.tsv line" &
                       C.Line_Number'Image);
            end if;
         end if;
      end loop;
      Assert (Beyond > 0, "a fixture period exceeds U64");
   end Wide_Pisano_Api;
   procedure Wide_Pisano_Replay (Unused_T : in out Wide_Case);
   procedure Wide_Pisano_Replay (Unused_T : in out Wide_Case) is
      Rows, Selected, Replayed, Skipped, Beyond : Natural := 0;
      N, Expect : U128;
      W : Modular.Optional_U128;
      L : Int.Optional_U64;
   begin
      for C of Load ("modular") loop
         if C.Func = "pisano_period" then
            Rows := Rows + 1;
         end if;
      end loop;
      for C of For_Function (Load ("modular"), "pisano_period") loop
         Selected := Selected + 1;
         if C.Error or else C.Undef
           or else not Parse_U128 (To_String (C.Args (1)), N)
           or else not Parse_U128 (To_String (C.Result), Expect)
         then
            Ada.Text_IO.Put_Line ("--  SKIP modular.tsv line" &
              C.Line_Number'Image & ": row is not an unsigned period");
            Skipped := Skipped + 1;
         elsif N <= U128 (U64'Last) then
            W := Modular.Pisano_Period_Wide (U64 (N));
            if N = 0 then
               L := Modular.Pisano_Period (0);
               Assert (not W.Defined and then L.Defined
                       and then U128 (L.Value) = Expect,
                       "zero row, line" & C.Line_Number'Image);
            else
               Assert (W.Defined and then W.Value = Expect,
                       "pisano_period line" & C.Line_Number'Image);
            end if;
            Replayed := Replayed + 1;
         else
            --  Above the API range: verify the fixture period directly.
            Assert (Is_Pisano_Period (N, Expect),
                    "fixture period verified, line" & C.Line_Number'Image);
            Assert (not Is_Pisano_Period (N, Expect * 2)
                    and then not Is_Pisano_Period (N, Expect + 1),
                    "verifier rejects other multiples, line" &
                    C.Line_Number'Image);
            Beyond := Beyond + 1;
            Replayed := Replayed + 1;
         end if;
      end loop;
      Ada.Text_IO.Put_Line ("replay pisano_period replayed=" &
        Replayed'Image & " skipped=" & Skipped'Image);
      Assert (Selected = Rows and then Replayed + Skipped = Rows,
              "pisano_period row accounting");
      Assert (Beyond = 2, "two moduli at or above 2**64");
   end Wide_Pisano_Replay;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      R : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      R.Add_Test (Caller.Create ("Compat_Wide : powmod", Power'Access));
      R.Add_Test (Caller.Create ("Compat_Wide : parity", Parity'Access));
      R.Add_Test (Caller.Create ("Compat_Wide : replay", Replay'Access));
      R.Add_Test
        (Caller.Create ("Compat_Wide : random MR", Random_Miller'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide factor conventions",
            Wide_Conventions'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide factor failed split",
            Wide_Failed_Split'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide factor laws and parity",
            Wide_Laws_And_Parity'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide factor fixture replay",
            Wide_Replay'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide factor scope",
            Wide_Scope'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide pisano api", Wide_Pisano_Api'Access));
      R.Add_Test
        (Caller.Create
           ("Compat_Wide : wide pisano fixture replay",
            Wide_Pisano_Replay'Access));
      return R;
   end Suite;
end Compat_Wide;
