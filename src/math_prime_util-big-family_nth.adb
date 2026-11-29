with Ada.Containers;
with Ada.Numerics.Long_Long_Elementary_Functions;
with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Counts;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
with Math_Prime_Util.Families;
with Math_Prime_Util.Powers;
package body Math_Prime_Util.Big.Family_Nth with SPARK_Mode => Off is
   use type U64;
   use type U128;
   use type Ada.Containers.Count_Type;
   package Ar renames Math_Prime_Util.Big.Arith;
   package Bc renames Math_Prime_Util.Big.Counts;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   package Nf renames Math_Prime_Util.Families;
   package Np renames Math_Prime_Util.Powers;
   package Vc renames Math_Prime_Util.Vec;
   package Sorting is new Vc.Int_Vectors.Generic_Sorting;
   subtype Big is BI.Big_Integer;
   use Ada.Numerics.Long_Long_Elementary_Functions;
   Two : constant Big := BI.To_Big_Integer (2);
   --  Two to the 64th power: the first integer above U64.
   Two_64 : constant Big := To_Big (U64'Last) + 1;
   --  Largest index of nth_omega_prime above U64 that is searched.
   Omega_Index_Limit : constant := 1_000_000;
   --  Largest K that nth_almost_prime and nth_omega_prime accept, since
   --  the value is about K bits wide.
   K_Limit : constant := 100_000;
   function Small (N : Natural) return Big is (BI.To_Big_Integer (N));
   function Nat (X : Big) return Natural is (Natural (BI.To_Integer (X)));
   function Larger (A, B : Big) return Big is (if A > B then A else B);
   --  Raised where no stated algorithm reaches the value.
   procedure Unsupported (Why : String)
     with No_Return;
   procedure Unsupported (Why : String) is
   begin
      raise Constraint_Error with Why;
   end Unsupported;
   function Defined_Value (X : Big) return Optional_Big is (True, X);
   function Length_Of (V : Vc.Int_Vector) return Big is
     (BI.To_Big_Integer (Integer (V.Length)));
   --  Marks of the squarefree table, one bit each.
   type Mark_Array is array (Positive range <>) of Boolean with Pack;
   --  Largest index of nth_prime above the native limit that is walked.
   Nth_Prime_Index_Limit : constant Big :=
     Value ("425656284035217743")
     + BI.To_Big_Integer (Bc.Nth_Prime_Chain_Limit);
   --  A078843, as _first_3 in almost_primes.c: the smallest index N at
   --  which the first N K-almost primes no longer all carry a factor two
   --  is First_Three (K); below it nth_almost_prime (K, N) is twice
   --  nth_almost_prime (K - 1, N).
   First_Three : constant array (0 .. 49) of U64 :=
     [1, 2, 3, 5, 8, 14, 23, 39, 64, 103, 169, 269, 427, 676, 1065, 1669,
      2628, 4104, 6414, 10023, 15608, 24281, 37733, 58503, 90616, 140187,
      216625, 334527, 516126, 795632, 1225641, 1886570, 2901796, 4460359,
      6851532, 10518476, 16138642, 24748319, 37932129, 58110457, 88981343,
      136192537, 208364721, 318653143, 487128905, 744398307, 1137129971,
      1736461477, 2650785552, 4045250962];
   --  The first seven semiprimes, and the first seven three-almost
   --  primes (PP.pm: _fast_small_nth_almost_prime).
   Semi : constant array (1 .. 7) of Natural := [4, 6, 9, 10, 14, 15, 21];
   Triple : constant array (1 .. 7) of Natural :=
     [8, 12, 18, 20, 27, 28, 30];
   --  Product of the first K primes (one for K of zero).
   function Primorial (K : Natural) return Big;
   function Primorial (K : Natural) return Big is
      P : Big := 1;
      Total : Big := 1;
   begin
      for I in 1 .. K loop
         P := Pr.Next_Prime (P);
         Total := Total * P;
      end loop;
      return Total;
   end Primorial;
   --  Widest bracket that is walked integer by integer.
   Walk_Width : constant := 16_384;
   --  PP.pm: nth_almost_prime for K of three or more, by _inverse_interpolate
   --  on the exact almost_prime_count. The bracket starts at the native
   --  lower bound and grows by the estimated ratio; linear interpolation
   --  runs while the count at the top is above N and bisection after it
   --  (the count is a step function, where Ridder's method of PP.pm needs
   --  two counts for each halving), and the last Walk_Width integers are
   --  tested by their factor count. Undefined above U64.
   function Find_Almost (K : Natural; N : U64) return Int.Optional_U64;
   function Find_Almost (K : Natural; N : U64) return Int.Optional_U64 is
      Lower : constant Int.Optional_U64 := Nf.Nth_Almost_Prime_Lower (K, N);
      Lo, Hi, Mid, Rlo, Rhi, Rmid : U64;
      Ratio : U128;
      Steps : Natural := 0;
      function Count (X : U64) return U64 is (Nf.Almost_Prime_Count (K, X));
      procedure Place (X, Rx : U64);
      procedure Place (X, Rx : U64) is
      begin
         if Rx >= N then
            Hi := X;
            Rhi := Rx;
         else
            Lo := X;
            Rlo := Rx;
         end if;
      end Place;
   begin
      if not Lower.Defined or else Lower.Value < 2 then
         return Nf.Nth_Almost_Prime (K, N);
      end if;
      Lo := Lower.Value;
      Rlo := Count (Lo);
      while Rlo >= N and then Lo > 1 loop
         Lo := Lo / 2;
         Rlo := Count (Lo);
      end loop;
      loop
         Ratio := (if Rlo = 0 then 256 else U128 (N) * 256 / U128 (Rlo) - 1);
         Ratio := U128'Min (2_048, U128'Max (257, Ratio));
         Mid := (if U128 (Lo) * Ratio / 256 > U128 (U64'Last) then U64'Last
                 else U64 (U128 (Lo) * Ratio / 256));
         if Mid = Lo then
            return (Defined => False);
         end if;
         Rmid := Count (Mid);
         Place (Mid, Rmid);
         exit when Rmid >= N;
         if Mid = U64'Last then
            return (Defined => False);
         end if;
      end loop;
      while Hi - Lo > Walk_Width loop
         Steps := Steps + 1;
         if Rhi > N and then Steps < 64 then
            Mid := Lo + U64 (U128 (N - Rlo) * U128 (Hi - Lo)
                             / U128 (Rhi - Rlo));
            if Mid <= Lo then
               Mid := Lo + U64'Max (1, (Hi - Lo) / 100);
            elsif Mid >= Hi then
               Mid := Hi - U64'Max (1, (Hi - Lo) / 100);
            end if;
            Place (Mid, Count (Mid));
         else
            Mid := Lo + (Hi - Lo) / 2;
            Place (Mid, Count (Mid));
         end if;
      end loop;
      for X in Lo + 1 .. Hi loop
         if Fa.Prime_Bigomega (To_Big (X)) = K then
            Rlo := Rlo + 1;
            if Rlo = N then
               return (True, X);
            end if;
         end if;
      end loop;
      return (Defined => False);
   end Find_Almost;
   --  The value of nth_almost_prime for K of one or more and an index
   --  that no longer reduces: native, or Constraint_Error.
   function Reduced_Almost (K : Natural; N : Big) return Big;
   function Reduced_Almost (K : Natural; N : Big) return Big is
      R : Int.Optional_U64;
   begin
      if K = 1 then
         if N > Nth_Prime_Index_Limit then
            Unsupported ("nth_almost_prime: prime index too large");
         end if;
         return Bc.Nth_Prime (N).Value;
      elsif Fits_U64 (N) and then K < 64 then
         R := (if K = 2 then Nf.Nth_Semiprime (To_U64 (N))
               else Find_Almost (K, To_U64 (N)));
         if R.Defined then
            return To_Big (R.Value);
         end if;
      end if;
      Unsupported ("nth_almost_prime: value above the native range"
                   & " after the power-of-two reduction");
   end Reduced_Almost;
   function Nth_Almost_Prime (K, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif K > K_Limit then
         Unsupported ("nth_almost_prime: K above the supported size");
      elsif N = 1 then
         return Defined_Value (Two ** Nat (K));
      elsif K = 0 then
         return Undefined;
      elsif K = 1 then
         return Defined_Value (Reduced_Almost (1, N));
      elsif N < 8 then
         declare
            I : constant Positive := Nat (N);
         begin
            return Defined_Value
              (if K = 2 then Small (Semi (I))
               else Small (Triple (I)) * Two ** (Nat (K) - 3));
         end;
      end if;
      declare
         --  The largest index Kr not above K with First_Three (Kr) <= N.
         Kr : Natural := Nat (K);
      begin
         if Fits_U64 (N) then
            if Kr > 49 and then To_U64 (N) < First_Three (49) then
               Kr := 49;
            end if;
            if Kr <= 49 then
               while To_U64 (N) < First_Three (Kr) loop
                  Kr := Kr - 1;
               end loop;
            end if;
         end if;
         if Kr = 0 then
            Kr := 1;
         end if;
         return Defined_Value
           (Reduced_Almost (Kr, N) * Two ** (Nat (K) - Kr));
      end;
   end Nth_Almost_Prime;
   --  Integers up to X with exactly K distinct prime factors, found by
   --  choosing the primes in increasing order with every exponent that
   --  leaves room for the primes still to come.
   function Omega_List (K : Natural; X : Big) return Vc.Int_Vector;
   function Omega_List (K : Natural; X : Big) return Vc.Int_Vector is
      Result : Vc.Int_Vector;
      Primes : Vc.Int_Vector;
      Nodes : Natural := 0;
      --  The I-th prime, found when first needed.
      function Prime (I : Positive) return Big;
      function Prime (I : Positive) return Big is
      begin
         while Primes.Length < Ada.Containers.Count_Type (I) loop
            Primes.Append
              (Pr.Next_Prime
                 (if Primes.Is_Empty then Small (1) else Primes.Last_Element));
         end loop;
         return Primes.Element (I);
      end Prime;
      --  The product of R consecutive primes, from the I-th on.
      function Run (I : Positive; R : Natural) return Big;
      function Run (I : Positive; R : Natural) return Big is
         Total : Big := 1;
      begin
         for J in I .. I + R - 1 loop
            Total := Total * Prime (J);
         end loop;
         return Total;
      end Run;
      procedure Walk (M : Big; From : Positive; R : Natural);
      procedure Walk (M : Big; From : Positive; R : Natural) is
         I : Positive := From;
         Q : Big;
      begin
         Nodes := Nodes + 1;
         if Nodes > Omega_Node_Limit then
            Unsupported ("nth_omega_prime: walk above the node limit");
         end if;
         if R = 0 then
            Result.Append (M);
            return;
         end if;
         while M * Run (I, R) <= X loop
            Q := M * Prime (I);
            while Q * Run (I + 1, R - 1) <= X loop
               Walk (Q, I + 1, R - 1);
               Q := Q * Prime (I);
            end loop;
            I := I + 1;
         end loop;
      end Walk;
   begin
      Walk (1, 1, K);
      return Result;
   end Omega_List;
   function Nth_Omega_Prime (K, N : BI.Big_Integer) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif K > K_Limit / 10 then
         Unsupported ("nth_omega_prime: K above the supported size");
      elsif N = 1 then
         return Defined_Value (Primorial (Nat (K)));
      elsif K = 0 then
         return Undefined;
      elsif K = 1 then
         if Fits_U64 (N) then
            declare
               R : constant Int.Optional_U64 :=
                 Np.Nth_Prime_Power (To_U64 (N));
            begin
               if R.Defined then
                  return Defined_Value (To_Big (R.Value));
               end if;
            end;
         end if;
         Unsupported ("nth_omega_prime: prime power above the native range");
      end if;
      declare
         Kn : constant Natural := Nat (K);
         Least : constant Big := Primorial (Kn);
         Hi : Big := Larger (Least * 2, Two_64);
      begin
         --  A value in U64 needs a primorial in U64.
         if Least <= To_Big (U64'Last) and then Fits_U64 (N) then
            declare
               R : constant Int.Optional_U64 :=
                 Nf.Nth_Omega_Prime (Kn, To_U64 (N));
            begin
               if R.Defined then
                  return Defined_Value (To_Big (R.Value));
               end if;
            end;
         else
            Hi := Least * 2;
         end if;
         if N > Omega_Index_Limit then
            Unsupported ("nth_omega_prime: index above the search limit");
         end if;
         loop
            declare
               List : Vc.Int_Vector := Omega_List (Kn, Hi);
            begin
               if Length_Of (List) >= N then
                  Sorting.Sort (List);
                  return Defined_Value (List.Element (Nat (N)));
               end if;
            end;
            Hi := Hi * 2;
         end loop;
      end;
   end Nth_Omega_Prime;
   function Powerful_Range_Supported (Low, High, K : BI.Big_Integer)
      return Boolean
   is
      Lo : constant Big := Larger (Low, 1);
   begin
      if High < Lo then
         return True;
      elsif K <= 1 then
         return High - Lo < Powerful_List_Limit;
      elsif K > Small (Ar.Logint (High, Two)) or else Fits_U64 (High) then
         return True;
      end if;
      return Ar.Rootint (High, K + 1) <= Powerful_Root_Limit;
   end Powerful_Range_Supported;
   subtype Real is Long_Long_Float;
   --  The nearest Real of X, through chunks of thirty bits.
   function To_Real (X : Big) return Real;
   function To_Real (X : Big) return Real is
      Chunk : constant Big := Two ** 30;
   begin
      if X < Chunk then
         return Real (BI.To_Integer (X));
      end if;
      return To_Real (X / Chunk) * 1_073_741_824.0
        + Real (BI.To_Integer (X mod Chunk));
   end To_Real;
   --  powerful.c and PP.pm: _pcg. Every K-powerful integer in Lo .. Hi
   --  as M * V**R, with R from 2K-1 down to K, V squarefree and prime to M
   --  above K. Hi is above U64, and the roots are within the limits.
   --  The integer roots come from Real estimates (Mf is M as a Real); the
   --  exact integer root decides wherever an estimate is within rounding
   --  error of an integer, so the Real values only skip and never choose.
   function Powerful_Walk (Lo, Hi : Big; K : Natural) return Vc.Int_Vector;
   function Powerful_Walk (Lo, Hi : Big; K : Natural) return Vc.Int_Vector is
      Result : Vc.Int_Vector;
      Lo_F : constant Real := To_Real (Lo);
      Hi_F : constant Real := To_Real (Hi);
      Table_Size : constant Natural :=
        Nat (Ar.Rootint (Hi, Small (K + 1)));
      --  Free (V) is true for the squarefree V in 1 .. Table_Size.
      Free : Mark_Array (1 .. Table_Size) := [others => True];
      --  Rounding allowance for an estimate of size E.
      function Slack (E : Real) return Real is (1.0E-3 + E * 1.0E-12);
      --  Floor of the R-th root of Hi / M.
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big;
      function Root_Of (M : Big; Mf : Real; R : Natural) return Big is
         Est : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
      begin
         if abs (Est - Real'Rounding (Est)) < Slack (Est) then
            return Ar.Rootint (Hi / M, Small (R));
         end if;
         return Small (Natural (Real'Floor (Est)));
      end Root_Of;
      --  False when no V gives a value in Lo .. Hi at M * V**R.
      function Possible (Mf : Real; R : Natural) return Boolean;
      function Possible (Mf : Real; R : Natural) return Boolean is
         A_Hi : constant Real := (Hi_F / Mf) ** (1.0 / Real (R));
         A_Lo : constant Real :=
           (if Lo_F <= Mf then 0.0 else (Lo_F / Mf) ** (1.0 / Real (R)));
      begin
         return Real'Floor (A_Hi + Slack (A_Hi))
           >= Real'Ceiling (A_Lo - Slack (A_Hi));
      end Possible;
      procedure Walk (M : Big; Mf : Real; R : Natural);
      procedure Walk (M : Big; Mf : Real; R : Natural) is
         Beg : Big := 1;
         Ende : Big;
      begin
         if R <= K then
            if not Possible (Mf, R) then
               return;
            end if;
            Ende := Ar.Rootint (Hi / M, Small (R));
            if Lo > M then
               declare
                  Lom : constant Big := (Lo + M - 1) / M;
               begin
                  if Lom < Two ** R then
                     Beg := 2;
                  else
                     Beg := Ar.Rootint (Lom, Small (R));
                     if Beg ** R /= Lom then
                        Beg := Beg + 1;
                     end if;
                  end if;
               end;
            end if;
            while Beg <= Ende loop
               Result.Append (M * Beg ** R);
               Beg := Beg + 1;
            end loop;
            return;
         end if;
         Ende := Root_Of (M, Mf, R);
         for V in 1 .. Nat (Ende) loop
            if Free (V)
              and then (M = 1 or else Ar.Gcd (M, Small (V)) = 1)
            then
               Walk (M * Small (V) ** R, Mf * Real (V) ** R, R - 1);
            end if;
         end loop;
      end Walk;
   begin
      for P in 2 .. Table_Size loop
         exit when P > Table_Size / P;
         for J in 1 .. Table_Size / (P * P) loop
            Free (J * P * P) := False;
         end loop;
      end loop;
      Walk (1, 1.0, 2 * K - 1);
      Sorting.Sort (Result);
      return Result;
   end Powerful_Walk;
   function Powerful_Numbers
     (Low, High : BI.Big_Integer; K : BI.Big_Integer := 2)
      return Math_Prime_Util.Vec.Int_Vector
   is
      Lo : constant Big := Larger (Low, 1);
      Result : Vc.Int_Vector;
   begin
      if High < Lo then
         return Result;
      elsif K <= 1 then
         declare
            I : Big := Lo;
         begin
            while I <= High loop
               Result.Append (I);
               I := I + 1;
            end loop;
         end;
      elsif K > Small (Ar.Logint (High, Two)) then
         if Lo = 1 then
            Result.Append (1);
         end if;
      elsif Fits_U64 (High) then
         declare
            Native : constant Nf.Family_Vectors.Vector :=
              Nf.Powerful_Numbers (To_U64 (Lo), To_U64 (High), To_U64 (K));
         begin
            for I in 0 .. Natural (Native.Length) - 1 loop
               Result.Append (To_Big (Native.Element (I)));
            end loop;
         end;
      else
         Result := Powerful_Walk (Lo, High, Nat (K));
      end if;
      return Result;
   end Powerful_Numbers;
   function Powerful_Numbers (High : BI.Big_Integer)
      return Math_Prime_Util.Vec.Int_Vector is
     (Powerful_Numbers (1, High, 2));
   function Nth_Powerful
     (N : BI.Big_Integer; K : BI.Big_Integer := 2) return Optional_Big is
   begin
      if N = 0 then
         return Undefined;
      elsif K <= 1 or else N <= 1 then
         return Defined_Value (N);
      elsif N = 2 then
         return Defined_Value (Two ** Nat (K));
      elsif N = 3 then
         return Defined_Value (Two ** (Nat (K) + 1));
      end if;
      declare
         Kn : constant Natural := Nat (K);
         Native : Int.Optional_U64;
         Rest : Big;
         Low : Big := Two_64;
         Width : Big := Two ** 32;
      begin
         if Fits_U64 (N) then
            Native := Nf.Nth_Powerful (To_U64 (N), U64 (Kn));
            if Native.Defined then
               return Defined_Value (To_Big (Native.Value));
            end if;
         end if;
         --  The value is above U64: count past the native values, then
         --  list the powerful integers in doubling windows from 2**64.
         --  The native count includes one; no integer above one reaches
         --  U64 when K is above 63.
         Rest := N - (if Kn > 63 then 1
                      else To_Big (Nf.Powerful_Count (U64'Last, U64 (Kn))));
         if Rest > Powerful_List_Limit then
            Unsupported ("nth_powerful: index too far above U64");
         end if;
         loop
            declare
               High : constant Big := Low + Width - 1;
            begin
               if not Powerful_Range_Supported (Low, High, K) then
                  Unsupported ("nth_powerful: roots above the limit");
               end if;
               declare
                  Found : constant Vc.Int_Vector :=
                    Powerful_Numbers (Low, High, K);
               begin
                  if Length_Of (Found) >= Rest then
                     return Defined_Value (Found.Element (Nat (Rest)));
                  end if;
                  Rest := Rest - Length_Of (Found);
               end;
               Low := High + 1;
               Width := Width * 2;
            end;
         end loop;
      end;
   end Nth_Powerful;
end Math_Prime_Util.Big.Family_Nth;
