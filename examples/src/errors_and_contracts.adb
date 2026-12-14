with Ada.Assertions;
with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Big;
with Math_Prime_Util.Combinat;

procedure Errors_And_Contracts is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Too_Big : constant Big.BI.Big_Integer := Big.Value ("18446744073709551616");
   Value   : U64;
begin
   Put_Line ("factorial(20) defined: "
             & Boolean'Image (Combinat.Factorial (20).Defined));
   Put_Line ("factorial(21) defined: "
             & Boolean'Image (Combinat.Factorial (21).Defined));
   Put_Line ("2^64 fits U64: " & Boolean'Image (Big.Fits_U64 (Too_Big)));
   begin
      Value := Big.To_U64 (Too_Big);
      Put_Line ("unexpected value:" & U64'Image (Value));
   exception
      when Ada.Assertions.Assertion_Error =>
         Put_Line ("to_u64(2^64) raised Assertion_Error");
   end;
end Errors_And_Contracts;
