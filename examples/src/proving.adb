with Ada.Text_IO;
with Interfaces;
with Math_Prime_Util.Proving;

procedure Proving is
   use Ada.Text_IO;

begin
   Put_Line ("provable 97 code:"
             & Interfaces.Unsigned_8'Image (Math_Prime_Util.Proving.Is_Provable_Prime (97)));
   Put_Line ("provable 91 code:"
             & Interfaces.Unsigned_8'Image (Math_Prime_Util.Proving.Is_Provable_Prime (91)));
   Put_Line ("AKS 97: " & Boolean'Image (Math_Prime_Util.Proving.Is_Aks_Prime (97)));
   Put_Line ("AKS 1: " & Boolean'Image (Math_Prime_Util.Proving.Is_Aks_Prime (1)));
end Proving;
