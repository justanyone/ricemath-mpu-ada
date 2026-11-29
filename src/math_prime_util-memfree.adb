with Math_Prime_Util.Combinat;
with Math_Prime_Util.Sieve;
package body Math_Prime_Util.Memfree is
   --  MemFree.pm: $memfree_instances, here behind a protected object.
   protected Instances is
      procedure Enter;
      procedure Leave (Last : out Boolean);
      function Count return Natural;
   private
      Live : Natural := 0;
   end Instances;
   protected body Instances is
      procedure Enter is
      begin
         Live := Live + 1;
      end Enter;
      procedure Leave (Last : out Boolean) is
      begin
         Live := Live - 1;
         Last := Live = 0;
      end Leave;
      function Count return Natural is (Live);
   end Instances;
   procedure Memfree is
   begin
      Math_Prime_Util.Sieve.Prime_Memfree;
      Math_Prime_Util.Combinat.Integer_Complexity_Release;
   end Memfree;
   function Live_Guards return Natural is (Instances.Count);
   function Is_Live (Object : Guard) return Boolean is (Object.Live);
   overriding procedure Initialize (Object : in out Guard) is
   begin
      Instances.Enter;
      Object.Live := True;
   end Initialize;
   overriding procedure Finalize (Object : in out Guard) is
      Last : Boolean;
   begin
      --  Finalize can run more than once for an object: count it once.
      if Object.Live then
         Object.Live := False;
         Instances.Leave (Last);
         if Last then
            Memfree;
         end if;
      end if;
   end Finalize;
end Math_Prime_Util.Memfree;
