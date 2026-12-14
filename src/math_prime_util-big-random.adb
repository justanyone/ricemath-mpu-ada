with Ada.Numerics.Long_Elementary_Functions;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Big.Proving;
with Math_Prime_Util.Factor;
with Math_Prime_Util.Int;
with Math_Prime_Util.Random_Primes;
package body Math_Prime_Util.Big.Random with SPARK_Mode => Off is
   use type Math_Prime_Util.Big.Primality.Prime_Result;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Rp renames Math_Prime_Util.Random_Primes;
   package Ef renames Ada.Numerics.Long_Elementary_Functions;
   package Sorting is new Math_Prime_Util.Vec.Int_Vectors.Generic_Sorting
     (BI."<");
   subtype Big is BI.Big_Integer;
   --  The largest native integer; MPU_MAXPARAM in RandomPrimes.pm.
   U64_Max : constant Big := 18_446_744_073_709_551_615;
   --  RandomPrimes.pm: every loop that waits for a prime stops after a
   --  fixed number of rounds (random_nbit_prime 1e6, random_prime 2e6).
   Nbit_Rounds : constant := 1_000_000;
   Prime_Rounds : constant := 2_000_000;
   --  RandomPrimes.pm: is_prob_prime, a BPSW test above 2**64.
   function Is_Prob_Prime (N : Big) return Boolean is
     (Pr.Is_Prime (N) /= 0);
   function To_Optional (Item : Math_Prime_Util.Int.Optional_U64)
      return Optional_Big is
     (if Item.Defined then (Defined => True, Value => To_Big (Item.Value))
      else Undefined);
   function From_Natural (N : Natural) return Big is
     (BI.To_Big_Integer (N));
   --  Ceiling of A / B for positive operands.
   function Cdiv (A, B : Big) return Big is ((A + B - 1) / B);
   type Prime_List is array (Positive range <>) of Positive;
   function Random_Prime_Core (G : in out R.Generator; Low_In, High : Big)
      return Big;
   function Random_Prime_Pp (G : in out R.Generator; Low_In, High_In : Big)
      return Optional_Big;
   function Nbit_Prime_Pp (G : in out R.Generator; Bits : Natural)
      return Big;
   function Rejected (P : Big; List : Prime_List) return Boolean;
   function Safe_Prime_Large (G : in out R.Generator; Bits : Natural)
      return Big;
   function Large_Divisor (G : in out R.Generator; Bits : Natural)
      return Big;
   function Urandomb (G : in out R.Generator; Bits : Natural) return Big is
      Native : U64;
      Count : constant Natural := (Bits + 7) / 8;
      Data : R.Byte_Array (0 .. Count - 1);
      Total : Big := 0;
   begin
      if Bits <= 64 then
         R.Urandomb (G, Bits, Native);
         return To_Big (Native);
      end if;
      R.Random_Bytes (G, Data);
      for Item of Data loop
         Total := Total * 256 + From_Natural (Natural (Item));
      end loop;
      if Bits mod 8 /= 0 then
         Total := Total / 2 ** (Count * 8 - Bits);
      end if;
      return Total;
   end Urandomb;
   function Urandomm (G : in out R.Generator; N : Big) return Big is
      Native : U64;
   begin
      if N <= 1 then
         return 0;
      elsif Fits_U64 (N) then
         R.Urandomm (G, To_U64 (N), Native);
         return To_Big (Native);
      end if;
      declare
         Digits_In_N : constant Natural := Image (N)'Length;
         Count : constant Natural :=
           (Natural (Long_Float'Truncation (3.322 * Long_Float (Digits_In_N)))
            + 15) / 8;
         Top : constant Big := 2 ** (Count * 8) - 1;
         Overflow : constant Big := Top - Top mod N;
         Draw : Big;
      begin
         loop
            Draw := Urandomb (G, Count * 8);
            exit when Draw < Overflow;
         end loop;
         return Draw mod N;
      end;
   end Urandomm;
   function Urandomr (G : in out R.Generator; Low, High : Big)
      return Optional_Big
   is
      Native : U64;
   begin
      if Low > High then
         return Undefined;
      elsif Low = High then
         return (Defined => True, Value => Low);
      elsif Low = 0 and then High = U64_Max then
         R.Urandomb (G, 64, Native);
         return (Defined => True, Value => To_Big (Native));
      end if;
      return (Defined => True, Value => Low + Urandomm (G, High - Low + 1));
   end Urandomr;
   --  RandomPrimes.pm: the sub called _random_prime. Low and High are odd
   --  or Low is two, and Low is below High. The loops accept the first
   --  random candidate that is prime; the trial division by small primes
   --  and the wheel of the MPU code only drop composites, so they change
   --  no draw and are left to Is_Prime.
   function Random_Prime_Core (G : in out R.Generator; Low_In, High : Big)
      return Big
   is
      Low : constant Big := (if Low_In = 2 then 1 else Low_In);
      Oddrange : constant Big := (High - Low) / 2 + 1;
   begin
      if Oddrange < U64_Max then
         for Round in 1 .. Prime_Rounds loop
            declare
               Candidate : constant Big := Low + 2 * Urandomm (G, Oddrange);
            begin
               if Candidate = 1 then
                  return 2;
               elsif Is_Prob_Prime (Candidate) then
                  return Candidate;
               end if;
            end;
         end loop;
         raise Program_Error with "random_prime: random function broken";
      end if;
      --  A huge range is cut into parts of at most 2**32 odd numbers, one
      --  part is chosen at random, and the candidates are drawn inside it.
      declare
         Bins : constant Big := Cdiv (Oddrange, 2 ** 32);
         Bin_Size : constant Big := Cdiv (Oddrange, Bins);
         Parts : Big := Oddrange / Bin_Size;
      begin
         if Parts * Bin_Size = Oddrange then
            Parts := Parts - 1;
         end if;
         declare
            Chosen : constant Big := Urandomm (G, Parts + 1);
            First : constant Big := Low + 2 * Bin_Size * Chosen;
            Part_Size : constant Big :=
              (if Chosen < Parts then Bin_Size
               else Oddrange - Parts * Bin_Size);
         begin
            for Round in 1 .. Prime_Rounds loop
               declare
                  Candidate : constant Big :=
                    First + 2 * Urandomm (G, Part_Size);
               begin
                  if Candidate = 1 then
                     return 2;
                  elsif Is_Prob_Prime (Candidate) then
                     return Candidate;
                  end if;
               end;
            end loop;
         end;
      end;
      raise Program_Error with "random_prime: random function broken";
   end Random_Prime_Core;
   --  RandomPrimes.pm: random_prime for any size, with its range handling.
   function Random_Prime_Pp (G : in out R.Generator; Low_In, High_In : Big)
      return Optional_Big
   is
      Low : Big := (if Low_In < 2 then 2 else Low_In);
      High : Big := High_In;
   begin
      if High < 2 or else Low > High then
         return Undefined;
      end if;
      if High - Low > 1_000_000_000 then
         if Low > 2 and then Low mod 2 = 0 then
            Low := Low + 1;
         end if;
         if High mod 2 = 0 then
            High := High - 1;
         end if;
      else
         Low := (if Low <= 2 then 2 else Pr.Next_Prime (Low - 1));
         High := (if High = U64_Max then Pr.Prev_Prime (High).Value
                  else Pr.Prev_Prime (High + 1).Value);
         if Low = High and then Is_Prob_Prime (Low) then
            return (Defined => True, Value => Low);
         elsif Low >= High then
            return Undefined;
         end if;
      end if;
      return (Defined => True, Value => Random_Prime_Core (G, Low, High));
   end Random_Prime_Pp;
   function Random_Prime
     (G : in out R.Generator; Low, High : Big) return Optional_Big
   is
      Native : Math_Prime_Util.Int.Optional_U64;
   begin
      if Fits_U64 (Low) and then Fits_U64 (High) then
         Rp.Random_Prime (G, To_U64 (Low), To_U64 (High), Native);
         return To_Optional (Native);
      end if;
      return Random_Prime_Pp (G, Low, High);
   end Random_Prime;
   function Random_Prime (G : in out R.Generator; High : Big)
      return Optional_Big is
     (Random_Prime (G, 2, High));
   --  RandomPrimes.pm: random_nbit_prime from 20 bits up, the MPU code that
   --  the pure Perl semiprime and strong prime routines call.
   function Nbit_Prime_Pp (G : in out R.Generator; Bits : Natural)
      return Big
   is
   begin
      if Bits > 64 then
         --  Fouque and Tibouchi A1: Bits = 1 + upper (Mid) + lower + 1.
         declare
            Mid : constant Natural :=
              Natural'Min (Bits - 2, (if Bits > 79 then 63 else 31));
            Lower : constant Natural := Bits - Mid - 1;
            Low_Part : constant Big := Urandomb (G, Bits - Mid - 2) * 2 + 1;
         begin
            for Round in 1 .. Nbit_Rounds loop
               declare
                  Top : constant Big := 2 ** Mid + Urandomb (G, Mid);
                  Candidate : constant Big := Top * 2 ** Lower + Low_Part;
               begin
                  if Is_Prob_Prime (Candidate) then
                     return Candidate;
                  end if;
               end;
            end loop;
         end;
      else
         declare
            Base : constant Big := 2 ** (Bits - 1) + 1;
         begin
            for Round in 1 .. 2 * Nbit_Rounds loop
               declare
                  Candidate : constant Big :=
                    Base + 2 * Urandomb (G, Bits - 2);
               begin
                  if Is_Prob_Prime (Candidate) then
                     return Candidate;
                  end if;
               end;
            end loop;
         end;
      end if;
      raise Program_Error with "random_nbit_prime: random function broken";
   end Nbit_Prime_Pp;
   function Random_Nbit_Prime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Random_Nbit_Prime (G, Bits, Native);
         return To_Big (Native);
      end if;
      return Nbit_Prime_Pp (G, Bits);
   end Random_Nbit_Prime;
   function Random_Ndigit_Prime
     (G : in out R.Generator; Digits_Count : Positive) return Big
   is
      Native : U64;
      --  RandomPrimes.pm: the least and greatest prime of 20 digits.
      Low_20 : constant Big := 10_000_000_000_000_000_051;
      High_20 : constant Big := 99_999_999_999_999_999_989;
   begin
      if Digits_Count <= 19 then
         Rp.Random_Ndigit_Prime (G, Digits_Count, Native);
         return To_Big (Native);
      elsif Digits_Count = 20 then
         return Random_Prime_Core (G, Low_20, High_20);
      end if;
      return Random_Prime_Core
        (G, 10 ** (Digits_Count - 1) + 1, 10 ** Digits_Count - 1);
   end Random_Ndigit_Prime;
   --  True when P mod S is 0 or 1 for a prime S of the list: P or (P - 1) / 2
   --  has the factor S. RandomPrimes.pm: the pre-tests of the large forms.
   function Rejected (P : Big; List : Prime_List) return Boolean is
      Modulus : Big := 1;
   begin
      for S of List loop
         Modulus := Modulus * From_Natural (S);
      end loop;
      declare
         Residue : constant Big := P mod Modulus;
      begin
         for S of List loop
            if (Residue mod From_Natural (S)) / 2 = 0 then
               return True;
            end if;
         end loop;
      end;
      return False;
   end Rejected;
   --  RandomPrimes.pm: _random_safe_prime_large, for 36 bits and more.
   function Safe_Prime_Large (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Base : constant Big :=
        2 ** (Bits - 1) + 3 + 4 * Urandomb (G, Bits - 35);
      P, Q, Remainder : Big;
      Fermat_Base : Int_Vector;
   begin
      Fermat_Base.Append (2);
      loop
         P := Base + Urandomb (G, 32) * 2 ** (Bits - 33);
         Q := P / 2;
         Remainder := (Q + 1) mod 6;
         if Remainder > 0 then
            Q := Q - Remainder;
            if 1 + Ar.Logint (Q, 2) /= Bits - 1 then
               Q := Q + 12;
            end if;
            P := 2 * Q + 1;
         end if;
         if not Rejected (P, [5, 7, 11, 13, 17, 19, 23, 37])
           and then not Rejected (P, [29, 31, 41, 43, 47, 53])
           and then not Rejected (P, [59, 61, 67, 71, 73])
           and then Pr.Is_Pseudoprime (P, Fermat_Base)
           and then Pr.Is_Strong_Pseudoprime (Q, Fermat_Base)
           and then Pr.Is_Extra_Strong_Lucas_Pseudoprime (Q)
         then
            return P;
         end if;
      end loop;
   end Safe_Prime_Large;
   function Random_Safe_Prime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Random_Safe_Prime (G, Bits, Native);
         return To_Big (Native);
      end if;
      return Safe_Prime_Large (G, Bits);
   end Random_Safe_Prime;
   --  RandomPrimes.pm: random_strong_prime, Gordon's algorithm. Q' and Q''
   --  are random primes of about half the size, Q = 2 I Q'' + 1 is a prime
   --  and P = 2 J Q Q' + Pp is the result, with Pp = 2 Q' (Q'^(Q-2) mod Q)
   --  minus one.
   function Random_Strong_Prime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Span : constant Natural := (Bits + 1) / 2 - 2;
      Qp_Bits : constant Natural := Bits / 2 - 20;
      Qpp_Bits : constant Natural := Span - 20;
   begin
      loop
         declare
            Qp : constant Big := Nbit_Prime_Pp (G, Qp_Bits);
            Qpp : constant Big := Nbit_Prime_Pp (G, Qpp_Bits);
            Qp2 : constant Big := 2 * Qp;
            Qpp2 : constant Big := 2 * Qpp;
            I_Low : constant Big := Cdiv (2 ** (Span - 1) - 1, Qpp2);
            I_High : constant Big := (2 ** (Span + 1) - 2) / Qpp2;
            I : Big := I_Low + Urandomm (G, I_High - I_Low + 1);
         begin
            while I <= I_High loop
               declare
                  Q : constant Big := I * Qpp2 + 1;
               begin
                  if Is_Prob_Prime (Q) then
                     declare
                        Qqp2 : constant Big := Q * Qp2;
                        Pp : constant Big :=
                          Qp2 * Ar.Powmod (Qp, Q - 2, Q).Value - 1;
                        J_Low : constant Big :=
                          Cdiv (2 ** (Bits - 1) - Pp, Qqp2);
                        J_High : constant Big :=
                          (2 ** Bits - (Pp + 1)) / Qqp2;
                        J : Big := J_Low + Urandomm (G, J_High - J_Low + 1);
                     begin
                        while J <= J_High loop
                           if Is_Prob_Prime (J * Qqp2 + Pp) then
                              return J * Qqp2 + Pp;
                           end if;
                           J := J + 1;
                        end loop;
                     end;
                  end if;
               end;
               I := I + 1;
            end loop;
         end;
      end loop;
   end Random_Strong_Prime;
   function Random_Semiprime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Native : U64;
      Low : constant Big := 2 ** (Bits - 1);
      High : constant Big := Low + Low - 1;
      Small_Bits : constant Natural := Bits / 2;
   begin
      if Bits <= 64 then
         Rp.Random_Semiprime (G, Bits, Native);
         return To_Big (Native);
      end if;
      loop
         declare
            First : constant Big := Nbit_Prime_Pp (G, Small_Bits);
            Second : constant Big := Nbit_Prime_Pp (G, Bits - Small_Bits);
            Product : constant Big := First * Second;
         begin
            if Product >= Low and then Product <= High then
               return Product;
            end if;
         end;
      end loop;
   end Random_Semiprime;
   --  PP.pm: the probability of each small divisor of an unrestricted
   --  semiprime, the table M of random_unrestricted_semiprime.
   Divisors : constant array (1 .. 31) of Positive :=
     [2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53, 59, 61,
      67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127];
   Weights : constant array (1 .. 31) of Long_Float :=
     [1.91218397452243, 1.33954826555021, 0.854756717114822,
      0.635492301836862, 0.426616792046787, 0.368193843118344,
      0.290512701603111, 0.263359264658156, 0.222406328935102,
      0.181229250520242, 0.170874199059434, 0.146112155735473,
      0.133427839963585, 0.127929010905662, 0.118254609086782,
      0.106316418106489, 0.0966989675438643, 0.0938833658008547,
      0.0864151823151671, 0.0820822953188297, 0.0800964416340746,
      0.0747060914833344, 0.0714973706654851, 0.0672115468436284,
      0.0622818892486191, 0.0600855891549939, 0.0590613570015407,
      0.0570921135626976, 0.0561691667641485, 0.0544330141081874,
      0.0490620204315701];
   --  PP.pm: the large smaller factor drawn from a double precision law,
   --  M + log (log (a)) distributed (Charles Greathouse IV, 2010).
   function Large_Divisor (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Euler : constant Long_Float := 0.26149721284764278375542683860869585905;
      Weight : constant Long_Float :=
        Euler + Ef.Log (Long_Float (Bits) * Ef.Log (2.0) / 2.0);
      Least : constant Long_Float := Ef.Log (Ef.Log (131.0));
      Draw : Long_Float;
      Start : Big;
   begin
      loop
         R.Drand (G, Draw, Weight);
         Draw := Draw - Euler;
         exit when Draw >= Least;
      end loop;
      if Draw <= 3.54 then
         Start := To_Big (U64 (Long_Float'Truncation
                                 (Ef.Exp (Ef.Exp (Draw)) + 0.5)));
      else
         declare
            Level : constant Long_Float := Ef.Exp (Draw);
            Power : constant Natural :=
              1 + Natural (Long_Float'Truncation (Level / 34.5));
            Root : constant U64 := U64 (Long_Float'Truncation
              (Ef.Exp (Level / Long_Float (Power)) + 0.5));
         begin
            Start := To_Big (Root) ** Power;
         end;
      end if;
      return (if Start < 2 then 2 else Pr.Prev_Prime (Start + 1).Value);
   end Large_Divisor;
   function Random_Unrestricted_Semiprime
     (G : in out R.Generator; Bits : Natural) return Big
   is
      Native : U64;
      Low : constant Big := 2 ** (Bits - 1);
      High : constant Big := Low + Low - 1;
      Draw : Long_Float;
      Small : Big := 0;
   begin
      if Bits <= 64 then
         Rp.Random_Unrestricted_Semiprime (G, Bits, Native);
         return To_Big (Native);
      end if;
      R.Drand (G, Draw);
      for K in Divisors'Range loop
         declare
            Share : constant Long_Float :=
              Weights (K) / Long_Float (Bits)
              + 0.19556 / Long_Float (Divisors (K));
         begin
            if Draw <= Share then
               Small := From_Natural (Divisors (K));
               exit;
            end if;
            Draw := Draw - Share;
         end;
      end loop;
      if Small = 0 then
         Small := Large_Divisor (G, Bits);
      end if;
      declare
         Range_Low : constant Big := Cdiv (Low, Small);
         Range_High : constant Big := High / Small;
         Cofactor : constant Optional_Big :=
           Random_Prime_Pp (G, Range_Low, Range_High);
      begin
         if not Cofactor.Defined then
            raise Program_Error with "random_unrestricted_semiprime: no prime";
         end if;
         return Small * Cofactor.Value;
      end;
   end Random_Unrestricted_Semiprime;
   function Random_Factored_Integer
     (G : in out R.Generator; N : Big) return Factored_Integer
   is
      Native_Value : U64;
      Native_List : Math_Prime_Util.Factor.Factor_List;
      Result : Factored_Integer;
   begin
      if Fits_U64 (N) then
         Rp.Random_Factored_Integer (G, To_U64 (N), Native_Value, Native_List);
         Result.Value := To_Big (Native_Value);
         for K in 1 .. Native_List.Count loop
            Result.Factors.Append (To_Big (Native_List.Value (K)));
         end loop;
         return Result;
      end if;
      loop
         declare
            Chain : Int_Vector;
            Current : Big := N;
            Product : Big := 1;
            Primes : Int_Vector;
         begin
            while Current > 1 loop
               Current := 1 + Urandomm (G, Current);
               Chain.Append (Current);
            end loop;
            for Item of Chain loop
               if Is_Prob_Prime (Item) then
                  Primes.Append (Item);
                  Product := Product * Item;
               end if;
            end loop;
            if Product <= N and then 1 + Urandomm (G, N) <= Product then
               Sorting.Sort (Primes);
               return (Value => Product, Factors => Primes);
            end if;
         end;
      end loop;
   end Random_Factored_Integer;
   function Miller_Rabin_Random
     (G : in out R.Generator; N : Big; K : Big := 1) return Boolean
   is
      Native : Boolean;
      Tests : constant U64 := (if Fits_U64 (K) then To_U64 (K) else U64'Last);
      Remaining : Big := K;
      Range_Size : constant Big := N - 2;
      Bases : Int_Vector;
   begin
      if N < 2 then
         return False;
      elsif Fits_U64 (N) then
         Rp.Miller_Rabin_Random (G, To_U64 (N), Tests, Native);
         return Native;
      end if;
      if Remaining >= 3 * N / 4 then
         declare
            Last : constant Big := 3 * N / 4 + 2;
            Base : Big := 2;
         begin
            while Base <= Last loop
               Bases.Clear;
               Bases.Append (Base);
               if not Pr.Is_Strong_Pseudoprime (N, Bases) then
                  return False;
               end if;
               Base := Base + 1;
            end loop;
            return True;
         end;
      end if;
      Bases.Append (Urandomm (G, Range_Size) + 2);
      if not Pr.Is_Strong_Pseudoprime (N, Bases) then
         return False;
      end if;
      Remaining := Remaining - 1;
      while Remaining > 0 loop
         declare
            Count : constant Natural :=
              (if Remaining >= 20 then 20 else BI.To_Integer (Remaining));
         begin
            Bases.Clear;
            for Round in 1 .. Count loop
               Bases.Append (Urandomm (G, Range_Size) + 2);
            end loop;
            if not Pr.Is_Strong_Pseudoprime (N, Bases) then
               return False;
            end if;
            Remaining := Remaining - From_Natural (Count);
         end;
      end loop;
      return True;
   end Miller_Rabin_Random;
   package Bp renames Math_Prime_Util.Big.Proving;
   LF : constant Character := ASCII.LF;
   function Small_Certified (N : Big) return Certified_Prime;
   function Headed (Chain : Certified_Prime) return Certified_Prime;
   function Looks_Prime (N : Big) return Boolean;
   function Maurer_Chain (G : in out R.Generator; Bits : Natural)
      return Certified_Prime;
   function Seed_Number (Seed : in out Rp.Seed_Bytes; Count : Positive)
      return Big;
   function Shawe_Taylor_Chain
     (Bits : Natural; Seed : in out Rp.Seed_Bytes; Counter : in out Natural)
      return Certified_Prime;
   --  The certificate head that RandomPrimes.pm writes and that its
   --  _strip_proof_header removes from a factor's proof. The levels below
   --  keep the proof body without this head, so no strip is needed.
   function Proof_Head (N : Big) return String is
     ("[MPU - Primality Certificate]" & LF & "Version 1.0" & LF & LF
      & "Proof for:" & LF & "N " & Image (N) & LF & LF);
   --  Prime and certificate of a native result: Big.Proving gives the
   --  Type Small certificate, as is_provable_prime_with_cert does.
   function Small_Certified (N : Big) return Certified_Prime is
      Text : constant String := Bp.Prime_Certificate (N);
   begin
      return (Certificate_Length => Text'Length, Value => N,
              Certificate => Text);
   end Small_Certified;
   --  Add the head to a chain and check it as RandomPrimes.pm and PP.pm do
   --  (croak "failed certificate verification").
   function Headed (Chain : Certified_Prime) return Certified_Prime is
      Text : constant String := Proof_Head (Chain.Value) & Chain.Certificate;
   begin
      if not Bp.Verify_Prime (Text) then
         raise Program_Error with "random prime failed certificate"
           & " verification";
      end if;
      return (Certificate_Length => Text'Length, Value => Chain.Value,
              Certificate => Text);
   end Headed;
   --  RandomPrimes.pm: the pre-test of a candidate when no big-number
   --  library is used: no factor 3 .. 23 (gcd with 111546435) and a strong
   --  probable prime to base 3. The test only drops composites and reads
   --  no random byte.
   function Looks_Prime (N : Big) return Boolean is
      Base_Three : Int_Vector;
   begin
      Base_Three.Append (3);
      return Ar.Gcd (N, 111_546_435) = 1
        and then Pr.Is_Strong_Pseudoprime (N, Base_Three);
   end Looks_Prime;
   --  The proof body of a factor: empty for a factor below 2**64, which
   --  the verifier proves itself (RandomPrimes.pm sets the text to "").
   function Factor_Proof (Q : Certified_Prime) return String is
     (if Q.Value <= U64_Max then "" else Q.Certificate);
   function Proof_Line (Kind : String; N, Q, A : Big) return String is
     ("Type " & Kind & LF & "N " & Image (N) & LF & "Q " & Image (Q) & LF
      & "A " & Image (A) & LF);
   --  BLS75 theorem 3 bases in the order of RandomPrimes.pm.
   Bls3_Bases : constant Prime_List := [2, 3, 5, 7, 11, 13];
   --  RandomPrimes.pm: random_maurer_prime_with_cert from 65 bits up, the
   --  certificate without its head. Below 65 bits the level is the pure
   --  Perl random_nbit_prime: the recursion reaches it only with 33 to 64
   --  bits (at least half of 65 plus one), where it is the trivial method
   --  of Nbit_Prime_Pp. The relative size F = 2**(S - 1) and its floor are
   --  taken in binary64 where MPU uses a 40-digit Math::BigFloat; the two
   --  differ only when F * Bits is within about 1e-13 of an integer.
   function Maurer_Chain (G : in out R.Generator; Bits : Natural)
      return Certified_Prime
   is
      M : constant := 20;
      Size : Long_Float := 0.5;
      Draw : Long_Float;
   begin
      if Bits <= 64 then
         return (Certificate_Length => 0, Value => Nbit_Prime_Pp (G, Bits),
                 Certificate => "");
      end if;
      if Bits > 2 * M then
         loop
            R.Drand (G, Draw);
            Size := Ef."**" (2.0, Draw - 1.0);
            exit when Long_Float (Bits) * Size < Long_Float (Bits - M);
         end loop;
      end if;
      declare
         Small_Bits : constant Natural :=
           Natural (Long_Float'Floor (Size * Long_Float (Bits))) + 1;
         Q : constant Certified_Prime := Maurer_Chain (G, Small_Bits);
         Q_Text : constant String := Factor_Proof (Q);
         I : constant Big := 2 ** (Bits - 2) / Q.Value;
      begin
         for Round in 1 .. 1_000_000 + Bits * 1_000 loop
            declare
               Half : constant Big := I + 1 + Urandomm (G, I);
               Nm1 : constant Big := 2 * Half * Q.Value;
               N : constant Big := Nm1 + 1;
            begin
               --  The theorem 3 conditions hold by construction; MPU checks
               --  them again and draws a new R when they fail.
               if Looks_Prime (N)
                 and then Q.Value mod 2 = 1 and then Q.Value > 2
                 and then 2 * Q.Value + 1 > Ar.Sqrtint (N)
               then
                  for A of Bls3_Bases loop
                     if Ar.Powmod (From_Natural (A), Half, N).Value /= Nm1
                       and then Ar.Powmod (From_Natural (A), Half * Q.Value,
                                           N).Value = Nm1
                     then
                        if not Is_Prob_Prime (N) then
                           raise Program_Error with "Maurer prime failed BPSW";
                        end if;
                        declare
                           Text : constant String :=
                             Proof_Line ("BLS3", N, Q.Value, From_Natural (A))
                             & Q_Text;
                        begin
                           return (Certificate_Length => Text'Length,
                                   Value => N, Certificate => Text);
                        end;
                     end if;
                  end loop;
               end if;
            end;
         end loop;
      end;
      raise Program_Error with "random_maurer_prime: could not find a prime";
   end Maurer_Chain;
   function Random_Maurer_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
   is
      Native : U64;
      Native_Cert : Rp.Prime_Certificate;
   begin
      if Bits <= 64 then
         Rp.Random_Maurer_Prime_With_Cert (G, Bits, Native, Native_Cert);
         if not Rp.Verify_Certificate (Native_Cert) then
            raise Program_Error with "small maurer prime not proven";
         end if;
         return Small_Certified (To_Big (Native));
      end if;
      return Headed (Maurer_Chain (G, Bits));
   end Random_Maurer_Prime_With_Cert;
   function Random_Maurer_Prime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Random_Maurer_Prime (G, Bits, Native);
         return To_Big (Native);
      end if;
      return Random_Maurer_Prime_With_Cert (G, Bits).Value;
   end Random_Maurer_Prime;
   function Random_Proven_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
   is
      Native : U64;
      Native_Cert : Rp.Prime_Certificate;
   begin
      if Bits <= 64 then
         Rp.Random_Proven_Prime_With_Cert (G, Bits, Native, Native_Cert);
         if not Rp.Verify_Certificate (Native_Cert) then
            raise Program_Error with "small proven prime not proven";
         end if;
         return Small_Certified (To_Big (Native));
      end if;
      return Random_Maurer_Prime_With_Cert (G, Bits);
   end Random_Proven_Prime_With_Cert;
   function Random_Proven_Prime (G : in out R.Generator; Bits : Natural)
      return Big
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Random_Proven_Prime (G, Bits, Native);
         return To_Big (Native);
      end if;
      return Random_Maurer_Prime (G, Bits);
   end Random_Proven_Prime;
   --  The number of RandomPrimes.pm: Count SHA-256 digests of the seed,
   --  the seed advanced after each, the last digest most significant (the
   --  hex strings are prepended).
   function Seed_Number (Seed : in out Rp.Seed_Bytes; Count : Positive)
      return Big
   is
      Total : Big := 0;
   begin
      for Index in 0 .. Count - 1 loop
         declare
            Hash : constant Rp.Digest := Rp.Seed_Hash (Seed);
            Part : Big := 0;
         begin
            for K in Hash'Range loop
               Part := Part * 256 + From_Natural (Natural (Hash (K)));
            end loop;
            Total := Total + Part * 2 ** (256 * Index);
         end;
         Rp.Seed_Plus_One (Seed);
      end loop;
      return Total;
   end Seed_Number;
   --  RandomPrimes.pm: _ST_Random_prime (FIPS 186-4 C.6), the certificate
   --  without its head. Up to 64 bits the native level of
   --  Math_Prime_Util.Random_Primes continues the same seed and counter.
   --  A candidate that fails the pre-test advances the seed as if the
   --  Pocklington check had read its digests.
   function Shawe_Taylor_Chain
     (Bits : Natural; Seed : in out Rp.Seed_Bytes; Counter : in out Natural)
      return Certified_Prime
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Shawe_Taylor_Seeded (Bits, Seed, Counter, Native);
         return (Certificate_Length => 0, Value => To_Big (Native),
                 Certificate => "");
      end if;
      declare
         C0 : constant Certified_Prime :=
           Shawe_Taylor_Chain ((Bits + 1) / 2 + 1, Seed, Counter);
         C0_Text : constant String := Factor_Proof (C0);
         Count : constant Positive := (Bits + 255) / 256;
         Old_Counter : constant Natural := Counter;
         Twice : constant Big := 2 * C0.Value;
         Low : constant Big := 2 ** (Bits - 1);
         T : Big := Cdiv (Low + Seed_Number (Seed, Count) mod Low, Twice);
         C, A, Z : Big;
      begin
         loop
            C := T * Twice + 1;
            if C > 2 * Low then
               T := Cdiv (Low, Twice);
               C := T * Twice + 1;
            end if;
            Counter := Counter + 1;
            if Looks_Prime (C) then
               A := Seed_Number (Seed, Count) mod (C - 3) + 2;
               Z := Ar.Powmod (A, 2 * T, C).Value;
               if Ar.Gcd (Z - 1, C) = 1
                 and then Ar.Powmod (Z, C0.Value, C).Value = 1
               then
                  if not Is_Prob_Prime (C) then
                     raise Program_Error with "Shawe-Taylor prime not prime";
                  end if;
                  declare
                     Text : constant String :=
                       Proof_Line ("Pocklington", C, C0.Value, A) & C0_Text;
                  begin
                     return (Certificate_Length => Text'Length, Value => C,
                             Certificate => Text);
                  end;
               end if;
            else
               for Index in 1 .. Count loop
                  Rp.Seed_Plus_One (Seed);
               end loop;
            end if;
            if Counter > Old_Counter + 10_000 + 16 * Bits then
               raise Rp.Generation_Error with "Shawe-Taylor retry limit";
            end if;
            T := T + 1;
         end loop;
      end;
   end Shawe_Taylor_Chain;
   function Random_Shawe_Taylor_Prime_With_Cert
     (G : in out R.Generator; Bits : Natural) return Certified_Prime
   is
      Native : U64;
      Native_Cert : Rp.Prime_Certificate;
      Seed : Rp.Seed_Bytes;
      Counter : Natural := 0;
   begin
      if Bits <= 64 then
         Rp.Random_Shawe_Taylor_Prime_With_Cert
           (G, Bits, Native, Native_Cert);
         if not Rp.Verify_Certificate (Native_Cert) then
            raise Program_Error with "small Shawe-Taylor prime not proven";
         end if;
         return Small_Certified (To_Big (Native));
      end if;
      R.Random_Bytes (G, Seed);
      return Headed (Shawe_Taylor_Chain (Bits, Seed, Counter));
   end Random_Shawe_Taylor_Prime_With_Cert;
   function Random_Shawe_Taylor_Prime
     (G : in out R.Generator; Bits : Natural) return Big
   is
      Native : U64;
   begin
      if Bits <= 64 then
         Rp.Random_Shawe_Taylor_Prime (G, Bits, Native);
         return To_Big (Native);
      end if;
      return Random_Shawe_Taylor_Prime_With_Cert (G, Bits).Value;
   end Random_Shawe_Taylor_Prime;
end Math_Prime_Util.Big.Random;
