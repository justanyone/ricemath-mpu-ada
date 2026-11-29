with Math_Prime_Util.Big.Arith;
with Math_Prime_Util.Big.Factor;
with Math_Prime_Util.Big.Primality;
package body Math_Prime_Util.Big.Iter is
   package Ar renames Math_Prime_Util.Big.Arith;
   package Fa renames Math_Prime_Util.Big.Factor;
   package Pr renames Math_Prime_Util.Big.Primality;
   subtype Big is BI.Big_Integer;
   procedure Lastfor (Context : in out Loop_Context) is
   begin
      if not Context.Active then
         raise Constraint_Error with "Lastfor outside an active loop";
      end if;
      Context.Stop := True;
   end Lastfor;
   --  Visit each integer N of [Low, High] for which Want is true.
   procedure Walk
     (Low, High : Big;
      Want : not null access function (N : Big) return Boolean;
      Visit : not null access procedure
        (N : Big; Context : in out Loop_Context));
   procedure Walk
     (Low, High : Big;
      Want : not null access function (N : Big) return Boolean;
      Visit : not null access procedure
        (N : Big; Context : in out Loop_Context))
   is
      Context : Loop_Context := (Active => True, Stop => False);
      N : Big := Low;
   begin
      while N <= High loop
         if Want (N) then
            Visit (N, Context);
            exit when Context.Stop;
         end if;
         N := N + 1;
      end loop;
   end Walk;
   function Any (N : Big) return Boolean is (N >= 0);
   function Is_Squarefree (N : Big) return Boolean is
     (Fa.Is_Square_Free (N));
   --  PP.pm _foralmostprimes: K of zero or above log2 (High) visits none,
   --  and the lower bound is raised to 2 ** K.
   procedure Almost
     (K, Low, High : Big;
      Process : not null access procedure
        (Value : Big; Context : in out Loop_Context));
   procedure Almost
     (K, Low, High : Big;
      Process : not null access procedure
        (Value : Big; Context : in out Loop_Context))
   is
      Count : Natural;
      Start : Big;
      Context : Loop_Context := (Active => True, Stop => False);
      function Has_K (N : Big) return Boolean is
        (Fa.Prime_Bigomega (N) = Count);
      procedure Visit (N : Big; C : in out Loop_Context);
      procedure Visit (N : Big; C : in out Loop_Context) is
      begin
         Process (N, C);
      end Visit;
   begin
      if K = 0 or else High < 1
        or else K > BI.To_Big_Integer (Ar.Logint (High, 2))
      then
         return;
      end if;
      Count := Natural (BI.To_Integer (K));
      Start := (if Low > 2 ** Count then Low else 2 ** Count);
      if K = 1 then
         --  Primes: step with Next_Prime instead of testing every integer.
         declare
            P : Big := Pr.Next_Prime (Start - 1);
         begin
            while P <= High loop
               Process (P, Context);
               exit when Context.Stop;
               P := Pr.Next_Prime (P);
            end loop;
         end;
      else
         Walk (Start, High, Has_K'Access, Visit'Access);
      end if;
   end Almost;
   procedure Forsemiprimes
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Almost (2, Low, High, Process);
   end Forsemiprimes;
   procedure Forsemiprimes
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Almost (2, 4, High, Process);
   end Forsemiprimes;
   procedure Foralmostprimes
     (K, Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Almost (K, Low, High, Process);
   end Foralmostprimes;
   procedure Foralmostprimes
     (K, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Almost (K, 1, High, Process);
   end Foralmostprimes;
   --  Shared walk for the two loops that pass the factor list.
   procedure Factored_Walk
     (Low, High : Big; Squarefree_Only : Boolean;
      Process : not null access procedure
        (Value : Big; Factors : Int_Vector;
         Context : in out Loop_Context));
   procedure Factored_Walk
     (Low, High : Big; Squarefree_Only : Boolean;
      Process : not null access procedure
        (Value : Big; Factors : Int_Vector;
         Context : in out Loop_Context))
   is
      procedure Visit (N : Big; C : in out Loop_Context);
      procedure Visit (N : Big; C : in out Loop_Context) is
      begin
         Process (N, Fa.Factor (N), C);
      end Visit;
   begin
      Walk ((if Low > 1 then Low else 1), High,
            (if Squarefree_Only then Is_Squarefree'Access else Any'Access),
            Visit'Access);
   end Factored_Walk;
   procedure Forfactored
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Factored_Walk (Low, High, False, Process);
   end Forfactored;
   procedure Forfactored
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Factored_Walk (1, High, False, Process);
   end Forfactored;
   procedure Forsquarefree
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Factored_Walk (Low, High, True, Process);
   end Forsquarefree;
   procedure Forsquarefree
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Factors : Int_Vector;
         Context : in out Loop_Context)) is
   begin
      Factored_Walk (1, High, True, Process);
   end Forsquarefree;
   procedure Forsquarefreeint
     (Low, High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Walk ((if Low > 1 then Low else 1), High, Is_Squarefree'Access, Process);
   end Forsquarefreeint;
   procedure Forsquarefreeint
     (High : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context)) is
   begin
      Walk (1, High, Is_Squarefree'Access, Process);
   end Forsquarefreeint;
   procedure Fordivisors
     (N : BI.Big_Integer;
      Process : not null access procedure
        (Value : BI.Big_Integer; Context : in out Loop_Context))
   is
      List : constant Int_Vector := Fa.Divisors (N);
      Context : Loop_Context := (Active => True, Stop => False);
   begin
      for I in List.First_Index .. List.Last_Index loop
         Process (List.Element (I), Context);
         exit when Context.Stop;
      end loop;
   end Fordivisors;
end Math_Prime_Util.Big.Iter;
