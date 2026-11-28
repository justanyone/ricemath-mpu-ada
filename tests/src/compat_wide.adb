with Ada.Assertions;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Caller;
with AUnit.Test_Fixtures;
with Fixture_Support; use Fixture_Support;
with Math_Prime_Util.Int.Wide;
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
      Raised : Boolean := False;
      R : U128 := 0;
   begin
      Assert (Int.Wide.Powmod (0, 0, 1) = 0, "zero exponent modulus one");
      Assert (Int.Wide.Powmod (U128'Last, 0, U128'Last) = 1,
              "zero exponent at maximum");
      Assert (Int.Wide.Powmod (0, U128'Last, 7) = 0, "zero base");
      Assert (Int.Wide.Powmod
        (18446744073709551619,
         2,
         170141183460469231731687303715884105727) =
         110680464442257309707,
         "independent modular residue");
      Assert (Int.Wide.Powmod
        (340282366920938463463374607431768211455,
         340282366920938463463374607431768211455,
         340282366920938463463374607431768211297) =
         35898014598534873870144428801907492363,
         "independent modular residue");
      Assert (Int.Wide.Powmod
        (340282366920938463463374607431768211454,
         2,
         340282366920938463463374607431768211455) =
         1,
         "independent modular residue");
      Assert (Int.Wide.Powmod
        (1267650600228229401496703205407,
         36893488147419103233,
         340282366920938463463374607431768211455) =
         56722943559856325775224053832471602322,
         "independent modular residue");
      Assert (Int.Wide.Powmod
        (340282366920938463463374607431768211455,
         123,
         170141183460469231731687303715884105728) =
         170141183460469231731687303715884105727,
         "independent modular residue");
      Assert (Int.Wide.Powmod
        (18446744073709551617,
         1,
         18446744073709551617) =
         0,
         "independent modular residue");
      for A in U64 range 0 .. 20 loop
         for K in U64 range 0 .. 10 loop
            for N in U64 range 1 .. 12 loop
               Assert (Int.Wide.Powmod (U128 (A), U128 (K), U128 (N)) =
                 U128 (Int.Powmod (A, K, N).Value), "native power parity");
            end loop;
         end loop;
      end loop;
      begin
         R := Int.Wide.Powmod (2, 3, 0);
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised and then R = 0, "zero modulus precondition");
   end Power;

   procedure Parity (Unused_T : in out Wide_Case);
   procedure Parity (Unused_T : in out Wide_Case) is
      N : U64 := 20_261_128;
      Count : Natural := 0;
   begin
      --  Exactly 20,000 cases: explicit edges, a dense prefix, seeded U64s.
      for I in 1 .. 20_000 loop
         if I <= Edges'Length then
            N := Edges (I);
         elsif I <= 10_000 then
            N := U64 (I - Edges'Length - 1);
         else
            N := N * 6_364_136_223_846_793_005 + 1;
         end if;
         Assert (Primality.Is_Prime (U128 (N)) =
           (Primality.Is_Prime (N) /= 0), "parity seed 20261128 N=" & N'Image);
         Count := Count + 1;
      end loop;
      Assert (Count = 20_000, "parity case count");
      Assert (not Primality.Is_Prime (U128'Last), "maximum composite");
      Assert (not Primality.Is_Prime (U128 (U64'Last) ** 2),
              "wide perfect square");
      Assert (Primality.Is_Prime (U128'(2 ** 127 - 1)), "Mersenne prime");
   end Parity;

   procedure Replay (Unused_T : in out Wide_Case);
   procedure Replay (Unused_T : in out Wide_Case) is
      N : U128;
      Selected, Replayed, Skipped : Natural := 0;
   begin
      --  bigint_primality.tsv: arguments >= 2**128 exceed U128.
      --  bigint_primality.tsv lines 34 .. 36: exceeds U128.
      --  bigint_primality.tsv lines 82 .. 84: exceeds U128.
      --  bigint_primality.tsv lines 130 .. 132: exceeds U128.
      --  bigint_primality.tsv lines 146 .. 148: exceeds U128.
      --  bigint_primality.tsv lines 162 .. 164: exceeds U128.
      --  bigint_primality.tsv lines 178 .. 180: exceeds U128.
      --  bigint_primality.tsv lines 194 .. 196: exceeds U128.
      --  bigint_primality.tsv lines 210 .. 212: exceeds U128.
      --  bigint_primality.tsv lines 226 .. 228: exceeds U128.
      --  bigint_primality.tsv lines 242 .. 244: exceeds U128.
      --  bigint_primality.tsv lines 258 .. 260: exceeds U128.
      --  bigint_primality.tsv lines 274 .. 276: exceeds U128.
      --  bigint_primality.tsv lines 290 .. 292: exceeds U128.
      --  bigint_primality.tsv lines 306 .. 308: exceeds U128.
      --  bigint_primality.tsv lines 322 .. 324: exceeds U128.
      --  bigint_primality.tsv lines 338 .. 340: exceeds U128.
      --  bigint_primality.tsv lines 354 .. 356: exceeds U128.
      --  bigint_primality.tsv lines 370 .. 372: exceeds U128.
      --  bigint_primality.tsv lines 386 .. 388: exceeds U128.
      --  bigint_primality.tsv lines 402 .. 404: exceeds U128.
      --  bigint_primality.tsv lines 418 .. 420: exceeds U128.
      --  bigint_primality.tsv lines 434 .. 436: exceeds U128.
      --  bigint_primality.tsv lines 450 .. 452: exceeds U128.
      --  bigint_primality.tsv lines 466 .. 468: exceeds U128.
      --  bigint_primality.tsv lines 498 .. 500: exceeds U128.
      --  bigint_primality.tsv lines 514 .. 516: exceeds U128.
      --  bigint_primality.tsv lines 530 .. 532: exceeds U128.
      --  bigint_primality.tsv lines 546 .. 548: exceeds U128.
      --  bigint_primality.tsv lines 562 .. 564: exceeds U128.
      --  bigint_primality.tsv lines 578 .. 580: exceeds U128.
      --  bigint_primality.tsv lines 594 .. 596: exceeds U128.
      --  bigint_primality.tsv lines 626 .. 628: exceeds U128.
      --  bigint_primality.tsv lines 642 .. 644: exceeds U128.
      --  bigint_primality.tsv lines 674 .. 676: exceeds U128.
      --  bigint_primality.tsv lines 690 .. 692: exceeds U128.
      --  bigint_primality.tsv lines 866 .. 868: exceeds U128.
      --  bigint_primality.tsv lines 882 .. 884: exceeds U128.
      --  bigint_primality.tsv lines 898 .. 900: exceeds U128.
      --  bigint_primality.tsv lines 914 .. 916: exceeds U128.
      --  bigint_primality.tsv lines 930 .. 932: exceeds U128.
      --  bigint_primality.tsv lines 946 .. 948: exceeds U128.
      --  bigint_primality.tsv lines 962 .. 964: exceeds U128.
      --  bigint_primality.tsv lines 978 .. 980: exceeds U128.
      --  bigint_primality.tsv lines 994 .. 996: exceeds U128.
      --  bigint_primality.tsv lines 1010 .. 1012: exceeds U128.
      --  bigint_primality.tsv lines 1026 .. 1028: exceeds U128.
      --  bigint_primality.tsv lines 1042 .. 1044: exceeds U128.
      --  bigint_primality.tsv lines 1058 .. 1060: exceeds U128.
      --  bigint_primality.tsv lines 1074 .. 1076: exceeds U128.
      --  bigint_primality.tsv lines 1106 .. 1108: exceeds U128.
      --  bigint_primality.tsv lines 1122 .. 1124: exceeds U128.
      --  bigint_primality.tsv lines 1138 .. 1140: exceeds U128.
      --  bigint_primality.tsv lines 1186 .. 1188: exceeds U128.
      --  bigint_primality.tsv lines 1202 .. 1204: exceeds U128.
      --  bigint_primality.tsv lines 1218 .. 1220: exceeds U128.
      --  bigint_primality.tsv lines 1234 .. 1236: exceeds U128.
      --  bigint_primality.tsv lines 1250 .. 1252: exceeds U128.
      --  bigint_primality.tsv lines 1266 .. 1268: exceeds U128.
      --  bigint_primality.tsv lines 1282 .. 1284: exceeds U128.
      --  bigint_primality.tsv lines 1938 .. 1940: exceeds U128.
      --  bigint_primality.tsv lines 2002 .. 2004: exceeds U128.
      --  bigint_primality.tsv lines 2018 .. 2020: exceeds U128.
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
               Ada.Text_IO.Put_Line ("SKIP bigint_primality.tsv line" &
                 C.Line_Number'Image & ": argument exceeds U128");
               Skipped := Skipped + 1;
            end if;
         end if;
      end loop;
      Ada.Text_IO.Put_Line ("bigint_primality selected=" & Selected'Image &
        " replayed=" & Replayed'Image & " skipped=" & Skipped'Image);
      Assert (Selected = 384 and then Replayed = 198 and then Skipped = 186
        and then Replayed + Skipped = Selected, "wide replay accounting");
   end Replay;

   procedure Random_Miller (Unused_T : in out Wide_Case);
   procedure Random_Miller (Unused_T : in out Wide_Case) is
      G, H : Generator;
      A, B : Boolean;
      Tail_G, Tail_H : Byte_Array (1 .. 2048);
      type Wide_Values is array (Positive range <>) of U128;
      Values : constant Wide_Values :=
        [2 ** 64 + 1, 2 ** 64 + 13, 2 ** 127 - 1, U128'Last,
         U128'Last - 158, U128 (U64'Last) ** 2, 2 ** 64 + 2];
   begin
      for Seed in 0 .. 2 loop
         for N of Edges loop
            for K of Native_Values'[1, 2, 20, U64'Last] loop
               Csrand (G, [1 .. 40 => Byte (Seed)]);
               Csrand (H, [1 .. 40 => Byte (Seed)]);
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
      end loop;
      for N of Values loop
         Csrand (G, [1 .. 40 => 0]);
         Miller_Rabin_Random (G, N, 20, A);
         Assert (A = Primality.Is_Prime (N), "wide random MR");
      end loop;
      Csrand (G, [1 .. 40 => 0]);
      Csrand (H, [1 .. 40 => 0]);
      Miller_Rabin_Random (G, U128'(2 ** 64 + 13), U64'Last, A);
      Assert (A, "wide deterministic shortcut");
      Random_Bytes (G, Tail_G);
      Random_Bytes (H, Tail_H);
      Assert (Tail_G = Tail_H, "shortcut consumes no random bytes");
   end Random_Miller;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test
        (Caller.Create ("Compat_Wide : powmod", Power'Access));
      Result.Add_Test
        (Caller.Create ("Compat_Wide : parity", Parity'Access));
      Result.Add_Test
        (Caller.Create ("Compat_Wide : replay", Replay'Access));
      Result.Add_Test
        (Caller.Create ("Compat_Wide : random MR", Random_Miller'Access));
      return Result;
   end Suite;
end Compat_Wide;
