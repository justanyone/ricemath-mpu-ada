with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Predicates;
with Math_Prime_Util.Big.Primality;
package body Math_Prime_Util.Big.Iter with SPARK_Mode => Off is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pd renames Math_Prime_Util.Big.Predicates;
   package Pr renames Math_Prime_Util.Big.Primality;
   subtype Big is BI.Big_Integer;
   function Active_Context return Loop_Context is
     (Active => True, Stop => False);
   function Larger (A, B : Big) return Big is (if A < B then B else A);
   procedure Lastfor (Context : in out Loop_Context) is
   begin
      if not Context.Active then
         raise Constraint_Error with "lastfor called outside a loop";
      end if;
      Context.Stop := True;
   end Lastfor;
   --  Visit each N of [Low, High] for which Test holds, in order, until a
   --  callback asks to stop. The test and the visit see the same N.
   procedure Scan
     (Low, High : Big;
      Test : not null access function (N : Big) return Boolean;
      Visit : not null access procedure
        (Value : Big; Context : in out Loop_Context));
   procedure Scan
     (Low, High : Big;
      Test : not null access function (N : Big) return Boolean;
      Visit : not null access procedure
        (Value : Big; Context : in out Loop_Context))
   is
      N : Big := Low;
      Context : Loop_Context := Active_Context;
   begin
      while N <= High loop
         if Test (N) then
            Visit (N, Context);
            exit when Context.Stop;
         end if;
         N := N + 1;
      end loop;
   end Scan;
   procedure Forprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      P : Big := (if Low <= 2 then BI.To_Big_Integer (2)
                  else Pr.Next_Prime (Low - 1));
      Context : Loop_Context := Active_Context;
   begin
      while P <= High loop
         Process (P, Context);
         exit when Context.Stop;
         P := Pr.Next_Prime (P);
      end loop;
   end Forprimes;
   procedure Forprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Forprimes (BI.To_Big_Integer (2), High, Process);
   end Forprimes;
   --  PP.pm _forcomp_sub: the composites are the gaps between the primes
   --  met on the way up, so only one next_prime call per prime is needed.
   procedure Forcomposites
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      Beg : Big := Larger (Low, BI.To_Big_Integer (4));
      P : Big := Pr.Next_Prime (Beg - 1);
      Context : Loop_Context := Active_Context;
   begin
      while Beg <= High loop
         while Beg < P and then Beg <= High loop
            Process (Beg, Context);
            exit when Context.Stop;
            Beg := Beg + 1;
         end loop;
         exit when Context.Stop;
         Beg := Beg + 1;
         P := Pr.Next_Prime (P);
      end loop;
   end Forcomposites;
   procedure Forcomposites
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Forcomposites (BI.To_Big_Integer (4), High, Process);
   end Forcomposites;
   procedure Forsemiprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      function Test (N : Big) return Boolean is (Pd.Is_Semiprime (N));
   begin
      Scan (Larger (Low, BI.To_Big_Integer (4)), High, Test'Access, Process);
   end Forsemiprimes;
   procedure Forsemiprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Forsemiprimes (BI.To_Big_Integer (4), High, Process);
   end Forsemiprimes;
   procedure Foralmostprimes
     (K : Natural; Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      Index : constant Big := BI.To_Big_Integer (K);
      function Test (N : Big) return Boolean is
        (Pd.Is_Almost_Prime (Index, N));
   begin
      if K = 0 or else High < 1 or else K > Ar.Logint (High, 2) then
         return;
      end if;
      Scan (Larger (Low, 2 ** K), High, Test'Access, Process);
   end Foralmostprimes;
   procedure Foralmostprimes
     (K : Natural; High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Foralmostprimes (K, BI.To_Big_Integer (1), High, Process);
   end Foralmostprimes;
   procedure Forsquarefree
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
   is
      function Test (N : Big) return Boolean is (Pd.Is_Powerfree (N));
      procedure Visit (Value : Big; Context : in out Loop_Context);
      procedure Visit (Value : Big; Context : in out Loop_Context) is
      begin
         Process (Value, Fa.Factor (Value), Context);
      end Visit;
   begin
      Scan (Larger (Low, BI.To_Big_Integer (1)), High, Test'Access,
            Visit'Access);
   end Forsquarefree;
   procedure Forsquarefree
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Forsquarefree (BI.To_Big_Integer (1), High, Process);
   end Forsquarefree;
   procedure Forsquarefreeint
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      function Test (N : Big) return Boolean is (Pd.Is_Powerfree (N));
   begin
      Scan (Larger (Low, BI.To_Big_Integer (1)), High, Test'Access, Process);
   end Forsquarefreeint;
   procedure Forsquarefreeint
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Forsquarefreeint (BI.To_Big_Integer (1), High, Process);
   end Forsquarefreeint;
   procedure Forfactored
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context))
   is
      function Test (N : Big) return Boolean is (N >= 1);
      procedure Visit (Value : Big; Context : in out Loop_Context);
      procedure Visit (Value : Big; Context : in out Loop_Context) is
      begin
         Process (Value, Fa.Factor (Value), Context);
      end Visit;
   begin
      Scan (Larger (Low, BI.To_Big_Integer (1)), High, Test'Access,
            Visit'Access);
   end Forfactored;
   procedure Forfactored
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Forfactored (BI.To_Big_Integer (1), High, Process);
   end Forfactored;
   procedure Fordivisors
     (N : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      Divisors : constant Int_Vector := Fa.Divisors (N);
      Context : Loop_Context := Active_Context;
   begin
      for D of Divisors loop
         Process (D, Context);
         exit when Context.Stop;
      end loop;
   end Fordivisors;
   function Prime_Iterator (Start : BI.Big_Integer := 2) return Prime_Cursor is
     (Bound => (if Start <= 2 then BI.To_Big_Integer (1) else Start - 1));
   procedure Next (Cursor : in out Prime_Cursor; Value : out BI.Big_Integer) is
   begin
      Value := Pr.Next_Prime (Cursor.Bound);
      Cursor.Bound := Value;
   end Next;
end Math_Prime_Util.Big.Iter;
