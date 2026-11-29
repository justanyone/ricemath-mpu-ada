with Ada.Characters.Handling;
with AUnit.Simple_Test_Cases;
with Math_Prime_Util.Combinat;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Iter;
with Math_Prime_Util.Iter.Ranges;
with Math_Prime_Util.Primality;
with Prop_Support;
package body Prop_Iter is
   use AUnit.Simple_Test_Cases;
   use Math_Prime_Util;
   use Math_Prime_Util.Iter;
   use Prop_Support;
   use type U64;
   use type Math_Prime_Util.Primality.Prime_Result;
   type Law_Kind is
     (Partitions, Compositions, Permutations, Multiset_Permutations,
      Derangements, Primes_Composites, Divisors, Semiprimes, Restarts);
   type Property_Case is new Test_Case with record
      Law : Law_Kind;
   end record;
   type Property_Case_Access is access all Property_Case;
   overriding procedure Run_Test (T : in out Property_Case);
   overriding function Name
     (T : Property_Case) return AUnit.Message_String is
     (AUnit.Format ("Prop_Iter seed 20261020 : " &
        Ada.Characters.Handling.To_Lower (T.Law'Image)));
   --  Callback state: the iterators take access-to-procedure arguments.
   type Buffer is array (1 .. 5_000) of U64;
   Seen : Buffer;
   Codes : array (0 .. 16_383) of Boolean;
   Seen_Count, Stop_After : Natural;
   Bad : Boolean;
   Target : U64;
   Items : Value_Array (1 .. 6) := [others => 0];
   Previous : Value_Array (1 .. 8) := [others => 0];
   function Prime (N : U64) return Boolean is (Primality.Is_Prime (N) = 2);
   function Occurs (V : Value_Array; X : U64) return Natural is
      Count : Natural := 0;
   begin
      for Y of V loop
         Count := Count + (if Y = X then 1 else 0);
      end loop;
      return Count;
   end Occurs;
   function Same_Items (V : Value_Array) return Boolean is
     (V'Length = Items'Length and then
      (for all X in U64 range 0 .. 9 => Occurs (V, X) = Occurs (Items, X)));
   function Arrangement (V : Value_Array) return Boolean is
     (for all A in V'Range => V (A) < U64 (V'Length)
        and then (for all B in V'Range => A = B or else V (A) /= V (B)));
   --  Lexical successor of the previous tuple; vacuous for the first one.
   function Follows (V : Value_Array) return Boolean is
   begin
      for J in V'Range when Seen_Count > 0 loop
         if V (J) /= Previous (J) then
            return V (J) > Previous (J);
         end if;
      end loop;
      return Seen_Count = 0;
   end Follows;
   --  Count one callback, remember the tuple, and stop when asked.
   procedure Step (V : Value_Array; Context : in out Loop_Context) is
   begin
      Seen_Count := Seen_Count + 1;
      if V'Length <= Previous'Length then
         Previous (1 .. V'Length) := V;
      end if;
      if Seen_Count = Stop_After then
         Lastfor (Context);
      end if;
   end Step;
   procedure Collect (Value : U64; Context : in out Loop_Context) is
   begin
      Bad := Bad or else
        (Seen_Count > 0 and then Value <= Seen (Seen_Count));
      Seen_Count := Seen_Count + 1;
      Seen (Seen_Count) := Value;
      if Seen_Count = Stop_After then
         Lastfor (Context);
      end if;
   end Collect;
   procedure Part (Parts : Value_Array; Context : in out Loop_Context) is
      Sum : U64 := 0;
   begin
      for J in Parts'Range loop
         Sum := Sum + Parts (J);
         Bad := Bad or else Parts (J) = 0 or else
           (J > 1 and then Parts (J) < Parts (J - 1));
      end loop;
      Bad := Bad or else Sum /= Target;
      Step (Parts, Context);
   end Part;
   procedure Comp (Parts : Value_Array; Context : in out Loop_Context) is
      Sum, Code : U64 := 0;
   begin
      for X of Parts loop
         Sum := Sum + X;
         Bad := Bad or else X = 0;
         if Sum < Target then
            Code := Code + 2 ** Natural (Sum - 1);
         end if;
      end loop;
      --  The cut positions identify a composition; repeats are visible.
      Bad := Bad or else Sum /= Target or else Codes (Natural (Code));
      Codes (Natural (Code)) := True;
      Step (Parts, Context);
   end Comp;
   procedure Perm (Values : Value_Array; Context : in out Loop_Context) is
   begin
      Bad := Bad or else not Arrangement (Values) or else
        not Follows (Values);
      Step (Values, Context);
   end Perm;
   procedure Derange (Values : Value_Array; Context : in out Loop_Context) is
   begin
      Bad := Bad or else not Arrangement (Values) or else
        not Follows (Values) or else
        (for some J in Values'Range => Values (J) = U64 (J - 1));
      Step (Values, Context);
   end Derange;
   procedure Multi (Values : Value_Array; Context : in out Loop_Context) is
   begin
      Bad := Bad or else not Same_Items (Values) or else
        not Follows (Values);
      Step (Values, Context);
   end Multi;
   procedure Reset (Stop : Natural := 0) is
   begin
      Seen_Count := 0;
      Stop_After := Stop;
      Bad := False;
      Target := 0;
   end Reset;
   function Derangement_Count (N : Natural) return U64 is
   begin
      Reset;
      Forderange (N, Derange'Access);
      return U64 (Seen_Count);
   end Derangement_Count;
   function Split_Count (Low, High : U64) return Natural is
      Count : Natural := 0;
   begin
      for V in Low .. High loop
         Count := Count + (if Factor.Factor (V).Count = 2 then 1 else 0);
      end loop;
      return Count;
   end Split_Count;
   procedure Semi (Value : U64; Context : in out Loop_Context) is
      F : constant Factor.Factor_List := Factor.Factor (Value);
   begin
      Bad := Bad or else F.Count /= 2 or else not Prime (F.Value (1))
        or else not Prime (F.Value (2)) or else F.Value (1) * F.Value (2) /=
          Value;
      Collect (Value, Context);
   end Semi;
   overriding procedure Run_Test (T : in out Property_Case) is
      Law : constant Law_Kind := T.Law;
      Seed : U64 := Default_Seed;
      N, Low, High, Expected : U64;
      Good : Boolean;
      Marks : array (0 .. 4_000) of Natural;
      Full : Buffer;
      Full_Count : Natural;
   begin
      for I in 1 .. Case_Count loop
         Reset;
         Good := False;
         N := (if I <= 2 then U64 (I - 1) else Below (Seed, 8));
         case Law is
            when Partitions =>
               N := N * 4 + Below (Seed, 4);
               Target := N;
               Forpart (Natural (N), Part'Access);
               Good := not Bad and then
                 U64 (Seen_Count) = Combinat.Partitions (N).Value;
            when Compositions =>
               N := N + 1;
               Target := N;
               Codes := [others => False];
               Forcomp (Natural (N), Comp'Access);
               Good := not Bad and then
                 U64 (Seen_Count) = 2 ** Natural (N - 1);
            when Permutations =>
               Expected := 1;
               for J in 2 .. N loop
                  Expected := Expected * J;
               end loop;
               Forperm (Natural (N), Perm'Access);
               Good := not Bad and then U64 (Seen_Count) = Expected;
            when Multiset_Permutations =>
               --  Distinct arrangements: n! over the factorials of repeats.
               Items := [others => 0];
               for J in Items'Range loop
                  Items (J) := Below (Seed, 4);
               end loop;
               Expected := 720;
               for X in U64 range 0 .. 3 loop
                  for J in 2 .. Occurs (Items, X) loop
                     Expected := Expected / U64 (J);
                  end loop;
               end loop;
               Formultiperm (Items, Multi'Access);
               Good := not Bad and then U64 (Seen_Count) = Expected;
            when Derangements =>
               --  Base cases D(0)=1, D(1)=0, then D(n)=(n-1)(D(n-1)+D(n-2)).
               Expected := Derangement_Count (Natural (N));
               Good := not Bad and then (case N is
                  when 0 => Expected = 1,
                  when 1 => Expected = 0,
                  when others => Expected = (N - 1) *
                    (Derangement_Count (Natural (N - 1)) +
                     Derangement_Count (Natural (N - 2))));
            when Primes_Composites =>
               Low := Below (Seed, 2_000);
               High := Low + Below (Seed, 1_500);
               Marks := [others => 0];
               Forprimes (Low, High, Collect'Access);
               Good := not Bad and then
                 (for all K in 1 .. Seen_Count => Prime (Seen (K)));
               for K in 1 .. Seen_Count loop
                  Marks (Natural (Seen (K))) := 1;
               end loop;
               Reset;
               Forcomposites (Low, High, Collect'Access);
               Good := Good and then not Bad and then
                 (for all K in 1 .. Seen_Count =>
                    Seen (K) >= 4 and then not Prime (Seen (K)));
               for K in 1 .. Seen_Count loop
                  Marks (Natural (Seen (K))) := Marks (Natural (Seen (K))) + 1;
               end loop;
               Good := Good and then (for all V in Low .. High =>
                  Marks (Natural (V)) = (if V >= 2 then 1 else 0));
            when Divisors =>
               N := (if I = 1 then 1 else In_Range (Seed, 1, 100_000));
               Ranges.Fordivisors (N, Collect'Access);
               Expected := 0;
               for D in U64 range 1 .. N loop
                  Expected := Expected + (if N mod D = 0 then 1 else 0);
               end loop;
               Good := not Bad and then U64 (Seen_Count) = Expected and then
                 Seen (1) = 1 and then Seen (Seen_Count) = N and then
                 (for all K in 1 .. Seen_Count => N mod Seen (K) = 0);
            when Semiprimes =>
               Low := Below (Seed, 1_000);
               High := Low + Below (Seed, 1_500);
               Ranges.Forsemiprimes (Low, High, Semi'Access);
               Good := not Bad and then
                 Seen_Count = Split_Count (Low, High);
            when Restarts =>
               Low := Below (Seed, 500);
               High := Low + In_Range (Seed, 20, 400);
               Good := True;
               for Which in 1 .. 4 loop
                  for Run in 1 .. 3 loop
                     --  Run 1 is complete, run 2 stops early, run 3 restarts.
                     Reset (if Run = 2 then Natural (In_Range (Seed, 1, 8))
                            else 0);
                     case Which is
                        when 1 => Forprimes (Low, High, Collect'Access);
                        when 2 => Forcomposites (Low, High, Collect'Access);
                        when 3 => Ranges.Fordivisors
                                    (High * 7, Collect'Access);
                        when others =>
                           Ranges.Forsemiprimes (Low, High, Collect'Access);
                     end case;
                     if Run = 1 then
                        Full_Count := Seen_Count;
                        Full (1 .. Full_Count) := Seen (1 .. Full_Count);
                     else
                        Good := Good and then not Bad and then
                          Seen_Count =
                            (if Run = 3 then Full_Count
                             else Natural'Min (Stop_After, Full_Count))
                          and then (for all K in 1 .. Seen_Count =>
                                      Seen (K) = Full (K));
                     end if;
                  end loop;
               end loop;
         end case;
         Check (Good, "Prop_Iter", Default_Seed, I, Law'Image);
      end loop;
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
end Prop_Iter;
