with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Math_Prime_Util;
with Math_Prime_Util.Big;
with Math_Prime_Util.Big.Families;
with Math_Prime_Util.Sieve;
with Math_Prime_Util.Vec;
with Test_Timing;
package body Compat_Big_Sieve_Depth is
   use AUnit.Test_Cases;
   use AUnit.Assertions;
   use Math_Prime_Util.Big;
   use type BI.Big_Integer;
   use type Math_Prime_Util.Vec.Int_Vectors.Vector;
   use type AUnit.Message_String;
   package Fm renames Math_Prime_Util.Big.Families;
   package Sv renames Math_Prime_Util.Sieve;
   subtype U64 is Math_Prime_Util.U64;
   type Depth_Case is new Test_Case with null record;
   overriding function Name (T : Depth_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Depth_Case);
   function Big (X : Natural) return BI.Big_Integer is
     (BI.To_Big_Integer (X));
   Two_To_100 : constant BI.Big_Integer := Big (2) ** 100;
   --  True when the offset K is in the sorted result.
   function Contains (Items : Int_Vector; K : Natural) return Boolean is
   begin
      for I in Items.First_Index .. Items.Last_Index loop
         if Items.Element (I) = Big (K) then
            return True;
         end if;
      end loop;
      return False;
   end Contains;
   --  True when X has a prime factor P of the list with P < X, found by
   --  Big_Integer division only.
   function Has_Proper_Factor
     (X : BI.Big_Integer; Primes : Sv.Prime_Vectors.Vector) return Boolean is
   begin
      for I in Primes.First_Index .. Primes.Last_Index loop
         declare
            P : constant BI.Big_Integer := To_Big (Primes.Element (I));
         begin
            if P < X and then X mod P = 0 then
               return True;
            end if;
         end;
      end loop;
      return False;
   end Has_Proper_Factor;
   --  Proof of one result: K is in the result exactly when N + K has no
   --  prime factor up to Depth. The primes come from the native sieve and
   --  the division is Big_Integer arithmetic; nothing is typed by hand.
   procedure Prove
     (N : BI.Big_Integer; Width, Depth : Natural; Message : String)
   is
      Primes : constant Sv.Prime_Vectors.Vector := Sv.Primes (U64 (Depth));
      Result : constant Int_Vector :=
        Fm.Sieve_Range (N, Big (Width), Big (Depth));
      Kept : Natural := 0;
   begin
      for K in 0 .. Width - 1 loop
         Assert (Contains (Result, K)
                   = not Has_Proper_Factor (N + Big (K), Primes),
                 Message & ": offset " & Natural'Image (K));
         if Contains (Result, K) then
            Kept := Kept + 1;
         end if;
      end loop;
      Assert (Natural (Result.Length) = Kept,
              Message & ": no offset outside the interval");
      Ada.Text_IO.Put_Line (Message & " kept=" & Natural'Image (Kept));
   end Prove;
   procedure Timed (Seconds : out Duration; Start : Test_Timing.Stopwatch)
   is
   begin
      Seconds := Test_Timing.Wall_Seconds (Start);
   end Timed;
   procedure Depth_2_25 (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Prove (Two_To_100, 100, 2 ** 25, "depth 2**25");
      Assert (T.Name /= null, "named depth 2**25");
      Timed (Seconds, Start);
      Ada.Text_IO.Put_Line
        ("sieve_range depth 2**25 seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "depth 2**25 stays under one minute");
   end Depth_2_25;
   procedure Depth_16_Million (T : in out Test_Case'Class) is
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Seconds : Duration;
   begin
      Prove (Two_To_100, 10, 16_000_000, "depth 16000000");
      Assert (T.Name /= null, "named depth 16000000");
      Timed (Seconds, Start);
      Ada.Text_IO.Put_Line
        ("sieve_range depth 16000000 seconds=" & Duration'Image (Seconds));
      Ada.Text_IO.Put_Line
        ("processor seconds="
         & Duration'Image (Test_Timing.Processor_Seconds (Start)));
      Assert (Test_Timing.Processor_Seconds (Start)
              < Test_Timing.Limit_Seconds,
              "depth 16000000 stays under one minute");
   end Depth_16_Million;
   --  The largest 64-bit depth with a small N: every composite is crossed
   --  out and a prime stays, since a number is never crossed out by itself.
   procedure Depth_U64_Last (T : in out Test_Case'Class) is
      Primes : constant Sv.Prime_Vectors.Vector := Sv.Primes (200);
      Result : constant Int_Vector :=
        Fm.Sieve_Range (Big (100), Big (10), To_Big (U64'Last));
   begin
      Assert (T.Name /= null, "named largest depth");
      for K in 0 .. 9 loop
         Assert (Contains (Result, K)
                   = not Has_Proper_Factor (Big (100 + K), Primes),
                 "largest depth, offset " & Natural'Image (K));
      end loop;
      Assert (Fm.Sieve_Range (Big (100), Big (10), To_Big (U64'Last))
                = Fm.Sieve_Range (Big (100), Big (10), Big (7)),
              "the same offsets as depth 7");
   end Depth_U64_Last;
   overriding function Name (T : Depth_Case) return AUnit.Message_String
   is (AUnit.Format ("Big sieve depth"));
   overriding procedure Register_Tests (T : in out Depth_Case) is
   begin
      Registration.Register_Routine (T, Depth_2_25'Access, "depth 2**25");
      Registration.Register_Routine
        (T, Depth_16_Million'Access, "depth 16000000");
      Registration.Register_Routine
        (T, Depth_U64_Last'Access, "largest 64-bit depth");
   end Register_Tests;
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Test_Case_Access'(new Depth_Case));
      return Result;
   end Suite;
end Compat_Big_Sieve_Depth;
