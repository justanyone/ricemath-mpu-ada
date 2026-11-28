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
      type Power_Row is record
         A, K, N, Expected : U128;
      end record;
      type Power_Rows is array (Positive range <>) of Power_Row;
      Rows : constant Power_Rows :=
        [(0, 0, 1, 0), (U128'Last, 0, U128'Last, 1),
         (0, U128'Last, 7, 0),
         (18446744073709551619, 2, 2 ** 127 - 1, 110680464442257309707),
         (U128'Last, U128'Last, U128'Last - 158,
          35898014598534873870144428801907492363),
         (U128'Last - 1, 2, U128'Last, 1),
         (1267650600228229401496703205407, 36893488147419103233,
          U128'Last, 56722943559856325775224053832471602322),
         (U128'Last, 123, 2 ** 127, 2 ** 127 - 1),
         (2 ** 64 + 1, 1, 2 ** 64 + 1, 0)];
   begin
      for R of Rows loop
         Assert (Int.Wide.Powmod (R.A, R.K, R.N) = R.Expected,
                 "independent modular residue A=" & R.A'Image);
      end loop;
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
      --  bigint_primality.tsv: skip these lines; arguments exceed U128.
      -- 34-36, 82-84, 130-132, 146-148, 162-164, 178-180, 194-196, 210-212
      -- 226-228, 242-244, 258-260, 274-276, 290-292, 306-308, 322-324
      -- 338-340, 354-356, 370-372, 386-388, 402-404, 418-420, 434-436
      -- 450-452, 466-468, 498-500, 514-516, 530-532, 546-548, 562-564
      -- 578-580, 594-596, 626-628, 642-644, 674-676, 690-692, 866-868
      -- 882-884, 898-900, 914-916, 930-932, 946-948, 962-964, 978-980
      -- 994-996, 1010-1012, 1026-1028, 1042-1044, 1058-1060, 1074-1076
      -- 1106-1108, 1122-1124, 1138-1140, 1186-1188, 1202-1204, 1218-1220
      -- 1234-1236, 1250-1252, 1266-1268, 1282-1284, 1938-1940, 2002-2004
      -- 2018-2020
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
