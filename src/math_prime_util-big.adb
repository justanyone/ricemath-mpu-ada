with Ada.Strings;
with Ada.Strings.Fixed;

package body Math_Prime_Util.Big is
   function Value (Text : String) return BI.Big_Integer is
      First : Integer := Text'First;
   begin
      if Text'Length = 0 then
         raise Constraint_Error with "empty decimal integer";
      end if;
      if Text (First) = '-' then
         if Text'Length = 1 then
            raise Constraint_Error with "decimal digits required";
         end if;
         First := First + 1;
      end if;
      for C of Text (First .. Text'Last) loop
         if C not in '0' .. '9' then
            raise Constraint_Error with "invalid decimal digit";
         end if;
      end loop;
      return BI.From_String (Text);
   end Value;

   function Image (N : BI.Big_Integer) return String is
     (Ada.Strings.Fixed.Trim (BI.To_String (N), Ada.Strings.Both));

   function To_Big (N : U64) return BI.Big_Integer is
     (Value (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both)));
   function To_Big (N : U128) return BI.Big_Integer is
     (Value (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both)));
   function To_Big (N : I128) return BI.Big_Integer is
     (Value (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both)));

   function Fits_U64 (N : BI.Big_Integer) return Boolean is
     (N >= 0 and then N <= To_Big (U64'Last));
   function Fits_U128 (N : BI.Big_Integer) return Boolean is
     (N >= 0 and then N <= To_Big (U128'Last));
   function Fits_I128 (N : BI.Big_Integer) return Boolean is
     (N >= To_Big (I128'First) and then N <= To_Big (I128'Last));

   function To_U64 (N : BI.Big_Integer) return U64 is
     (U64'Value (Image (N)));
   function To_U128 (N : BI.Big_Integer) return U128 is
     (U128'Value (Image (N)));
   function To_I128 (N : BI.Big_Integer) return I128 is
     (I128'Value (Image (N)));
end Math_Prime_Util.Big;
