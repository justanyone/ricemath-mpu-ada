with Test_Timing;
with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Rational;
with Math_Prime_Util.Int;
with Math_Prime_Util.Rational;
with Prop_Support;

--  Seeded laws of Math_Prime_Util.Big.Rational. Each law compares two
--  independent computations; the fractions and indices of every law but
--  the native one are above 2**64 (Prop_Support.Big_Above).
package body Prop_Big_Rational is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Big;
   use Prop_Support;
   use type BI.Big_Integer;
   use type U64;
   use type Math_Prime_Util.Big.Rational.Fraction;
   package A renames Math_Prime_Util.Big.Arith;
   package R renames Math_Prime_Util.Big.Rational;
   Suite_Name : constant String := "Prop_Big_Rational";
   --  Farey ranks are sums over the order; keep that order small.
   Rank_Order : constant U64 := 100_000;
   type Law_Kind is
     (Contfrac_Inverse, Convergent_Determinant, Tree_Inverse,
      Farey_Neighbours, Native_Form);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format (Suite_Name & " seed" & Default_Seed'Image & " : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));

   --  A reduced fraction Num / Den with 1 <= Num < Den <= Order.
   procedure Draw_Member
     (Seed : in out U64; Order : BI.Big_Integer; Num, Den : out BI.Big_Integer)
     with Pre => Order >= 2;
   procedure Draw_Member
     (Seed : in out U64; Order : BI.Big_Integer; Num, Den : out BI.Big_Integer)
   is
   begin
      Den := 2 + Big_Below (Seed, Order - 1);
      Num := 1 + Big_Below (Seed, Den - 1);
      while A.Gcd (Num, Den) /= 1 loop
         Num := Num - 1;
      end loop;
   end Draw_Member;

   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      Start : constant Test_Timing.Stopwatch := Test_Timing.Start_Watch;
      Num, Den, G, Order : BI.Big_Integer;
      F : R.Fraction;
      Good : Boolean;
   begin
      for I in 1 .. Case_Count loop
         case Law is
            when Contfrac_Inverse =>
               --  From_Contfrac (Contfrac (Num / Den)) is Num / Den in
               --  lowest terms; every third case has a common factor.
               Num := Big_Above (Seed);
               Den := Big_Above (Seed);
               if I mod 3 = 0 then
                  G := Big_Above (Seed);
                  Num := Num * G;
                  Den := Den * G;
               end if;
               if I mod 2 = 0 then
                  Num := -Num;
               end if;
               G := A.Gcd (Num, Den);
               F := R.From_Contfrac (R.Contfrac (Num, Den));
               Good := F.Num = Num / G and then F.Den = Den / G;
            when Convergent_Determinant =>
               --  p(k) q(k-1) - p(k-1) q(k) = (-1)**(k-1), and the last
               --  convergent is From_Contfrac of the same terms.
               Num := Big_Above (Seed);
               Den := Big_Above (Seed);
               declare
                  Terms : constant Int_Vector := R.Contfrac (Num, Den);
                  Cv : constant Int_Vector := R.Convergents (Terms);
                  Last : constant Natural := Natural (Cv.Length);
                  Sign : BI.Big_Integer := 1;
               begin
                  F := R.From_Contfrac (Terms);
                  Good := Last = 2 * Natural (Terms.Length) and then
                    Cv.Element (Last - 1) = F.Num and then
                    Cv.Element (Last) = F.Den;
                  for K in 2 .. Last / 2 loop
                     Good := Good and then
                       Cv.Element (2 * K - 1) * Cv.Element (2 * K - 2) -
                       Cv.Element (2 * K - 3) * Cv.Element (2 * K) = Sign;
                     Sign := -Sign;
                  end loop;
               end;
            when Tree_Inverse =>
               --  Index and fraction maps of both trees invert each other.
               Num := Big_Above (Seed);
               F := R.Nth_Calkin_Wilf (Num);
               declare
                  S : constant R.Fraction := R.Nth_Stern_Brocot (Num);
               begin
                  Good := R.Calkin_Wilf_N (F.Num, F.Den) = Num
                    and then R.Stern_Brocot_N (S.Num, S.Den) = Num
                    and then R.Next_Calkin_Wilf (F.Num, F.Den) =
                      R.Nth_Calkin_Wilf (Num + 1)
                    and then R.Next_Stern_Brocot (S.Num, S.Den) =
                      R.Nth_Stern_Brocot (Num + 1)
                    and then R.Nth_Stern_Diatomic (Num) = F.Num
                    and then R.Nth_Stern_Diatomic (Num + 1) = F.Den;
               end;
            when Farey_Neighbours =>
               --  The successor c/d of a/b in the Farey sequence of order
               --  N has b c - a d = 1, d <= N and b + d > N; with a
               --  native order its rank is one more.
               Order := Big_Above (Seed);
               Draw_Member (Seed, Order, Num, Den);
               declare
                  Next : constant R.Optional_Fraction :=
                    R.Next_Farey (Order, Num, Den);
               begin
                  Good := Next.Defined and then
                    Den * Next.Value.Num - Num * Next.Value.Den = 1
                    and then Next.Value.Den <= Order
                    and then Den + Next.Value.Den > Order;
               end;
               Order := To_Big (In_Range (Seed, 2, Rank_Order));
               Draw_Member (Seed, Order, Num, Den);
               declare
                  Next : constant R.Optional_Fraction :=
                    R.Next_Farey (Order, Num, Den);
               begin
                  Good := Good and then Next.Defined and then
                    R.Farey_Rank (Order, Next.Value.Num, Next.Value.Den) =
                      R.Farey_Rank (Order, Num, Den) + 1;
               end;
            when Native_Form =>
               declare
                  V : constant U64 := Next_U64 (Seed);
                  D : constant U64 := In_Range (Seed, 1, U64'Last);
                  Native : constant Math_Prime_Util.Rational.Coefficients :=
                    Math_Prime_Util.Rational.Contfrac (Int.I128 (V), D);
                  Terms : constant Int_Vector :=
                    R.Contfrac (To_Big (V), To_Big (D));
               begin
                  Good := Natural (Terms.Length) = Native'Length;
                  for J in Native'Range loop
                     Good := Good and then
                       J - Native'First + 1 <= Natural (Terms.Length)
                       and then Terms.Element (J - Native'First + 1) =
                         To_Big (Native (J));
                  end loop;
               end;
         end case;
         Check (Good, Suite_Name, Default_Seed, I, Law'Image);
      end loop;
      Report_Time (Suite_Name, Law'Image, Start);
   end Run_Test;

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      for Law in Law_Kind loop
         Result.Add_Test
           (Property_Case_Access'(new Property_Case'(Test_Case with Law)));
      end loop;
      return Result;
   end Suite;
end Prop_Big_Rational;
