with Ada.Assertions;
with Ada.Real_Time;
with Ada.Strings;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with AUnit.Assertions;
with AUnit.Test_Cases;
with Fixture_Support;
with Math_Prime_Util.Int;
with Math_Prime_Util.Rational;

package body Compat_Farey_Full is
   use AUnit.Assertions;
   use AUnit.Test_Cases;
   use Ada.Strings.Unbounded;
   use Fixture_Support;
   use Math_Prime_Util;
   use Math_Prime_Util.Rational;
   use type U64;
   use type I128;
   use type Ada.Real_Time.Time;

   type Full_Case is new Test_Case with null record;
   type Full_Access is access all Full_Case;
   overriding function Name (T : Full_Case) return AUnit.Message_String;
   overriding procedure Register_Tests (T : in out Full_Case);

   --  The largest order of the product contract.
   Top : constant U64 := 2 ** 32 - 1;

   --  The order of the gate test Rank_Top (33_554_431).
   Gate_Order : constant U64 := 2 ** 25 - 1;

   function Image (Value : U64) return String is
     (Ada.Strings.Fixed.Trim (U64'Image (Value), Ada.Strings.Both));

   --  Print the measured time; no limit is asserted (loaded gate hosts).
   procedure Report
     (Label : String; Start : Ada.Real_Time.Time) is
   begin
      Ada.Text_IO.Put_Line
        ("farey_full " & Label & " seconds="
         & Duration'Image
             (Ada.Real_Time.To_Duration (Ada.Real_Time.Clock - Start)));
   end Report;

   --  Parse "p/q" or a plain number from a fixture argument.
   procedure Parse_Fraction (Text : String; Num, Den : out U64) is
      Slash : constant Natural := Ada.Strings.Fixed.Index (Text, "/");
      Ok : Boolean;
   begin
      if Slash = 0 then
         Ok := Parse_U64 (Text, Num);
         Den := 1;
      else
         Ok := Parse_U64 (Text (Text'First .. Slash - 1), Num)
           and then Parse_U64 (Text (Slash + 1 .. Text'Last), Den);
      end if;
      Assert (Ok, "fixture fraction " & Text);
   end Parse_Fraction;

   --  Acceptance 1: orders above the old bound 20_000_000, generator rows.
   procedure Rank_Rows (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), "farey_rank");
      Seen : Natural := 0;
      Seen_Big : Natural := 0;
   begin
      Assert (T in Full_Case, "full case");
      for C of Cases loop
         declare
            Order, Num, Den, Expected : U64;
            Start : Ada.Real_Time.Time;
         begin
            Assert (Parse_U64 (To_String (C.Args (1)), Order), "order");
            if Order > Rank_Limit and then not C.Error and then not C.Undef
            then
               Parse_Fraction (To_String (C.Args (2)), Num, Den);
               Assert (Parse_U64 (To_String (C.Result), Expected), "value");
               Start := Ada.Real_Time.Clock;
               Assert (Farey_Rank (Order, Num, Den) = Expected,
                       "rank of the generator row at order " & Image (Order));
               Report ("rank order=" & Image (Order), Start);
               Seen := Seen + 1;
               if Order = 100_000_000 then
                  Seen_Big := Seen_Big + 1;
               end if;
            end if;
         end;
      end loop;
      Assert (Seen >= 2 and then Seen_Big >= 1,
              "generator rows above the old rank bound");
   end Rank_Rows;

   --  Acceptance 2: the rank of 1/2 at a large order. F_N is symmetric about
   --  1/2 and holds 1/2, so the members below 1/2 number (Farey_Len - 1) / 2;
   --  Farey_Len comes from the summatory totient, not from the sieve.
   --  The gate runs the order Gate_Order = 2**25 - 1 (above the old bound
   --  20_000_000). The order 2**32 - 1 was run one time by hand: 2160 s and
   --  16.8 GB resident (measured on trillian, commit af15259c). It is not in
   --  the gate because of its time and memory.
   procedure Rank_Top (T : in out Test_Case'Class) is
      Len : constant Int.Optional_U64 := Farey_Len (Gate_Order);
      Start : Ada.Real_Time.Time;
      Rank : U64;
   begin
      Assert (T in Full_Case, "full case");
      Assert (Len.Defined and then Len.Value mod 2 = 1, "length of F_N");
      Start := Ada.Real_Time.Clock;
      Rank := Farey_Rank (Gate_Order, 1, 2);
      Report ("rank order=" & Image (Gate_Order), Start);
      Assert (Rank = (Len.Value - 1) / 2, "rank of 1/2 at the gate order");
   end Rank_Top;

   --  Acceptance 3: order 10**7 with K from the generator.
   procedure Nth_Rows (T : in out Test_Case'Class) is
      Cases : constant Case_Vectors.Vector :=
        For_Function (Load ("rational"), "farey");
      Seen : Natural := 0;
   begin
      Assert (T in Full_Case, "full case");
      for C of Cases loop
         declare
            Order, K : U64;
            Parts : constant String := To_String (C.Result);
            Start : Ada.Real_Time.Time;
            F : Fraction;
         begin
            Assert (Parse_U64 (To_String (C.Args (1)), Order), "order");
            if Order = 10_000_000 and then Natural (C.Args.Length) = 2
              and then Parse_U64 (To_String (C.Args (2)), K)
              and then K > 1
            then
               Start := Ada.Real_Time.Clock;
               F := Farey_Nth (Order, K);
               Report ("nth order=10000000 k=" & Image (K), Start);
               Assert (F.Defined and then F.Den in 1 .. Order
                       and then F.Num >= 0 and then F.Num <= I128 (F.Den),
                       "member is defined and in range");
               Assert (Int.Gcd (U64 (F.Num), F.Den) = 1, "member is reduced");
               Start := Ada.Real_Time.Clock;
               Assert (Farey_Rank (Order, U64 (F.Num), F.Den) = K,
                       "rank of the member is K");
               Report ("rank of member k=" & Image (K), Start);
               declare
                  Image_Pair : constant String :=
                    Ada.Strings.Fixed.Trim
                      (I128'Image (F.Num), Ada.Strings.Both)
                    & " " & Image (F.Den);
               begin
                  Assert (Image_Pair = Parts,
                          "member equals the generator row " & Parts);
               end;
               Seen := Seen + 1;
            end if;
         end;
      end loop;
      Assert (Seen >= 2, "generator rows of order 10**7");
   end Nth_Rows;

   --  The order bound of Farey_Nth is 2**32 - 1 now; cheap indexes at the top.
   procedure Nth_Top (T : in out Test_Case'Class) is
      Raised : Boolean := False;
      F : Fraction := (0, 1, False);
   begin
      Assert (T in Full_Case, "full case");
      Assert (Farey_Nth (Top, 0) = (0, 1, True), "first member at the top");
      Assert (Farey_Nth (Top, 1) = (1, Top, True), "second member at the top");
      begin
         F := Farey_Nth (2 ** 32, 0);
      exception
         when Ada.Assertions.Assertion_Error => Raised := True;
      end;
      Assert (Raised and then not F.Defined, "order 2**32 is refused");
   end Nth_Top;

   overriding function Name (T : Full_Case) return AUnit.Message_String is
     (AUnit.Format ("Compat_Farey_Full"));

   overriding procedure Register_Tests (T : in out Full_Case) is
   begin
      Registration.Register_Routine (T, Rank_Rows'Access, "rank rows");
      Registration.Register_Routine (T, Nth_Rows'Access, "nth rows");
      Registration.Register_Routine (T, Nth_Top'Access, "nth top");
      Registration.Register_Routine (T, Rank_Top'Access, "rank top");
   end Register_Tests;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (Full_Access'(new Full_Case));
      return Result;
   end Suite;
end Compat_Farey_Full;
