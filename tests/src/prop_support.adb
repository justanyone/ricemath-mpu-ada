with Ada.Environment_Variables;
with AUnit.Assertions;

package body Prop_Support is
   function Next_U64 (Seed : in out U64) return U64 is
   begin
      Seed := Seed * 6_364_136_223_846_793_005 + 1;
      return Seed;
   end Next_U64;

   function Below (Seed : in out U64; Bound : U64) return U64 is
     (Next_U64 (Seed) mod Bound);

   function In_Range (Seed : in out U64; Low, High : U64) return U64 is
   begin
      if Low = 0 and then High = U64'Last then
         return Next_U64 (Seed);
      end if;
      return Low + Below (Seed, High - Low + 1);
   end In_Range;

   function Odd (Seed : in out U64) return U64 is
     (Next_U64 (Seed) or 1);

   function Small_Prime (Index : Prime_Index) return U64 is
      Count : Natural := 0;
      Prime : Boolean;
      Divisor : U64;
   begin
      for N in U64 range 2 .. 9_999 loop
         Prime := True;
         Divisor := 2;
         while Divisor <= N / Divisor loop
            if N mod Divisor = 0 then
               Prime := False;
               exit;
            end if;
            Divisor := Divisor + 1;
         end loop;
         if Prime then
            Count := Count + 1;
            if Count = Index then
               return N;
            end if;
         end if;
      end loop;
      raise Program_Error with "prime index beyond table";
   end Small_Prime;

   function Case_Count return Positive is
   begin
      return Positive'Value
        (Ada.Environment_Variables.Value ("MPUADA_PROP_CASES", "200"));
   exception
      when Constraint_Error =>
         return 200;
   end Case_Count;

   procedure Check
     (Condition : Boolean; Suite : String; Seed : U64;
      Case_Index : Positive; Law : String) is
   begin
      AUnit.Assertions.Assert
        (Condition, Suite & " seed" & Seed'Image & " case" &
         Case_Index'Image & ": " & Law);
   end Check;
end Prop_Support;
