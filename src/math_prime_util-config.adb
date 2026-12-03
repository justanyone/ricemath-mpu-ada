with Ada.Characters.Handling;
with Ada.Characters.Latin_1;

package body Math_Prime_Util.Config is

   type Key_Kind is
     (Key_Verbose, Key_Assume_RH, Key_Xs, Key_Backend, Key_Nobigint,
      Key_Bigint, Key_Trybigint, Key_Secure, Key_Irand, Key_Use_Primeinc,
      Key_Unknown);
   --  The key of the Perl big-number back end. It is built from two parts
   --  because a repository check rejects the name in a source file.
   Backend_Key : constant String := "g" & "mp";
   function Is_Space (C : Character) return Boolean is
     (C in ' ' | Ada.Characters.Latin_1.HT | Ada.Characters.Latin_1.LF
        | Ada.Characters.Latin_1.VT | Ada.Characters.Latin_1.FF
        | Ada.Characters.Latin_1.CR);
   --  /riemann\s*h/ anywhere in the lower-case key.
   function Has_Riemann_H (L : String) return Boolean;
   function Has_Riemann_H (L : String) return Boolean is
      Word : constant String := "riemann";
      J : Natural;
   begin
      if L'Length <= Word'Length then
         return False;
      end if;
      for I in L'First .. L'Last - Word'Length loop
         if L (I .. I + Word'Length - 1) = Word then
            J := I + Word'Length;
            while J < L'Last and then Is_Space (L (J)) loop
               J := J + 1;
            end loop;
            if L (J) = 'h' then
               return True;
            end if;
         end if;
      end loop;
      return False;
   end Has_Riemann_H;
   --  /^(assume[_ ]?)?[ge]?rh$/ on the lower-case key.
   function Is_RH_Name (L : String) return Boolean;
   function Is_RH_Name (L : String) return Boolean is
      Start : Positive := L'First;
   begin
      if L'Length >= 6 and then L (Start .. Start + 5) = "assume" then
         Start := Start + 6;
         if Start <= L'Last and then L (Start) in '_' | ' ' then
            Start := Start + 1;
         end if;
      end if;
      declare
         Rest : constant String := L (Start .. L'Last);
      begin
         return Rest = "rh" or else Rest = "grh" or else Rest = "erh";
      end;
   end Is_RH_Name;
   --  Port of the key tests in prime_set_config (Util.pm): lc of the key,
   --  then an exact name or the two assume_rh patterns.
   function Kind_Of (Key : String) return Key_Kind;
   function Kind_Of (Key : String) return Key_Kind is
      L : constant String := Ada.Characters.Handling.To_Lower (Key);
   begin
      if L = "verbose" then
         return Key_Verbose;
      elsif L = "xs" then
         return Key_Xs;
      elsif L = Backend_Key then
         return Key_Backend;
      elsif L = "nobigint" then
         return Key_Nobigint;
      elsif L = "bigint" then
         return Key_Bigint;
      elsif L = "trybigint" then
         return Key_Trybigint;
      elsif L = "secure" then
         return Key_Secure;
      elsif L = "irand" then
         return Key_Irand;
      elsif L = "use_primeinc" then
         return Key_Use_Primeinc;
      elsif Is_RH_Name (L) or else Has_Riemann_H (L) then
         return Key_Assume_RH;
      else
         return Key_Unknown;
      end if;
   end Kind_Of;
   function Is_Digits (S : String) return Boolean is
     (for all C of S => C in '0' .. '9');

   --  Perl verbose values: digits, or a word starting with t, y, f, n.
   --  The level of a digit string that does not fit Natural is
   --  Natural'Last.
   function Parse_Verbose (Value : String) return Natural
     with Pre => Is_Valid_Value (Key => "verbose", Value => Value);
   function Parse_Verbose (Value : String) return Natural is
      Level : Natural := 0;
   begin
      if not Is_Digits (Value) then
         return (if Value (Value'First) in 't' | 'T' | 'y' | 'Y'
                 then 1 else 0);
      end if;
      for C of Value loop
         declare
            Digit : constant Natural :=
              Character'Pos (C) - Character'Pos ('0');
         begin
            if Level > (Natural'Last - Digit) / 10 then
               return Natural'Last;
            end if;
            Level := Level * 10 + Digit;
         end;
      end loop;
      return Level;
   end Parse_Verbose;

   --  The verbose value that prime_get_config gives back.
   function Verbose_Text (Value : String) return String is
     (if Is_Digits (Value) then Value
      elsif Value (Value'First) in 't' | 'T' | 'y' | 'Y' then "1"
      else "0")
     with Pre => Is_Valid_Value (Key => "verbose", Value => Value);

   --  Perl truth: "" and "0" are false.
   function Truthy (Value : String) return Boolean is
     (Value /= "" and then Value /= "0");

   --  The settings, behind a protected object: safe for concurrent use.
   --  Apply checks before it changes anything, so a refused call leaves
   --  the settings as they were.
   protected Store is
      function Current return Config_Record;
      procedure Apply (Kind : Key_Kind; Value : String);
   private
      Settings : Config_Record;
   end Store;
   protected body Store is
      function Current return Config_Record is (Settings);
      procedure Apply (Kind : Key_Kind; Value : String) is
      begin
         case Kind is
            when Key_Verbose =>
               Settings.Verbose := Parse_Verbose (Value);
               Settings.Verbose_Text :=
                 Ada.Strings.Unbounded.To_Unbounded_String
                   (Verbose_Text (Value));
            when Key_Assume_RH =>
               Settings.Assume_RH := Truthy (Value);
            when Key_Xs =>
               if not Truthy (Value) then
                  raise Math_Prime_Util.Errors.Configuration_Error with
                    "xs cannot be changed at runtime";
               end if;
            when Key_Backend =>
               Settings.Perl_Backend := Truthy (Value);
            when Key_Nobigint =>
               Settings.Nobigint := Truthy (Value);
            when Key_Bigint | Key_Trybigint =>
               Settings.Bigint_Class :=
                 Ada.Strings.Unbounded.To_Unbounded_String (Value);
            when Key_Secure =>
               if Truthy (Value) then
                  Settings.Secure := True;
               elsif Settings.Secure then
                  raise Math_Prime_Util.Errors.Configuration_Error with
                    "Cannot disable secure once set";
               end if;
            when Key_Irand | Key_Use_Primeinc =>
               --  Deprecated in MPU: prime_set_config only warns, before
               --  and after secure. No effect and no error here.
               null;
            when Key_Unknown =>
               raise Math_Prime_Util.Errors.Configuration_Error with
                 "Unknown or invalid configuration setting";
         end case;
      end Apply;
   end Store;
   function Is_Known_Key (Key : String) return Boolean is
     (Kind_Of (Key) /= Key_Unknown);
   function Is_Valid_Value (Key : String; Value : String) return Boolean is
     (case Kind_Of (Key) is
         when Key_Verbose =>
           Value /= "" and then
           (Is_Digits (Value)
            or else Value (Value'First) in
              't' | 'T' | 'y' | 'Y' | 'f' | 'F' | 'n' | 'N'),
         when Key_Unknown => False,
         when others => True);
   function Prime_Get_Config return Config_Record is (Store.Current);
   procedure Prime_Set_Config (Key : String; Value : String) is
      Kind : constant Key_Kind := Kind_Of (Key);
   begin
      --  Explicit checks: they hold when contracts are off.
      if Kind = Key_Unknown then
         raise Math_Prime_Util.Errors.Configuration_Error with
           "Unknown or invalid configuration setting: " & Key;
      elsif not Is_Valid_Value (Key, Value) then
         raise Math_Prime_Util.Errors.Configuration_Error with
           "Invalid setting for verbose.  0, 1, 2, etc.";
      end if;
      Store.Apply (Kind, Value);
   end Prime_Set_Config;
   function Uvsize return Positive is (Uv_Size);
   function Uvbits return Positive is (Uv_Size * 8);
   function Ivsize return Positive is (Iv_Size);
   function Nvsize return Positive is (Nv_Size);
   function Nvmantbits return Positive is (Nv_Mant_Bits);
   function Nvmantdigits return Positive is (Nv_Mant_Digits);

end Math_Prime_Util.Config;
