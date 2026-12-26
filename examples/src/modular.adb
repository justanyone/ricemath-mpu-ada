with Ada.Text_IO;
with Math_Prime_Util;
with Math_Prime_Util.Int;
with Math_Prime_Util.Modular;

procedure Modular is
   use Ada.Text_IO;
   use Math_Prime_Util;

   Order_Of_2  : constant Int.Optional_U64 := Math_Prime_Util.Modular.Znorder (2, 7);
   Order_Of_3  : constant Int.Optional_U64 := Math_Prime_Util.Modular.Znorder (3, 7);
   Quotient    : constant Int.Optional_U64 := Math_Prime_Util.Modular.Divmod (6, 2, 7);
   No_Quotient : constant Int.Optional_U64 := Math_Prime_Util.Modular.Divmod (1, 2, 4);
begin
   if Order_Of_2.Defined then
      Put_Line ("znorder(2, 7):" & U64'Image (Order_Of_2.Value));
   end if;
   if Order_Of_3.Defined then
      Put_Line ("znorder(3, 7):" & U64'Image (Order_Of_3.Value));
   end if;
   if Quotient.Defined then
      Put_Line ("6/2 mod 7:" & U64'Image (Quotient.Value));
   end if;
   Put_Line ("1/2 mod 4 defined: " & Boolean'Image (No_Quotient.Defined));
   Put_Line ("2 is a quadratic residue mod 7: "
             & Boolean'Image (Math_Prime_Util.Modular.Is_Qr (2, 7)));
end Modular;
