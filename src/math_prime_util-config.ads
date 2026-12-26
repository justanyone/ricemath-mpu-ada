--  Configuration of Math::Prime::Util 0.75.
--  Prime_Get_Config and Prime_Set_Config port lib/Math/Prime/Util.pm
--  (prime_get_config, prime_set_config). The platform constants port
--  the newCONSTSUB block in reference/mpu/XS.xs (_uvsize .. _nvmantdigits).
with Ada.Strings.Unbounded;
with Math_Prime_Util.Errors;
package Math_Prime_Util.Config is

   --  XS.xs: BITS_PER_WORD, the largest prime size in bits.
   Max_Bits : constant := 64;

   --  XS.xs: UVSIZE and IVSIZE, in bytes.
   Uv_Size : constant := 8;
   Iv_Size : constant := 8;

   --  XS.xs: NVSIZE, in bytes (IEEE double).
   Nv_Size : constant := 8;

   --  XS.xs: NVMANTBITS, the mantissa bits of a double.
   Nv_Mant_Bits : constant := 53;

   --  XS.xs: (NVMANTBITS+1) / 3.322, as an integer (54 / 3.322 = 16.2).
   Nv_Mant_Digits : constant := 16;

   --  Settings of MPU's %_Config hash that the Ada port keeps.
   type Config_Record is record
      Maxbits   : Positive := Max_Bits;
      --  verbose: the level, saturated at Natural'Last for a digit
      --  string that does not fit Natural.
      Verbose   : Natural := 0;
      --  verbose as prime_get_config gives it: the digit string as it
      --  was set (any length), "1" for a value that starts with t or y,
      --  "0" for one that starts with f or n.
      Verbose_Text : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.To_Unbounded_String ("0");
      Assume_RH : Boolean := False;
      --  secure: once set, it cannot be cleared. It does not lock the
      --  irand key (MPU only warns about that key) and it does not lock
      --  manual seeding of Ada generators (see Prime_Set_Config).
      Secure    : Boolean := False;
      --  xs: the native code is always present in Ada, so this is True
      --  and prime_set_config accepts only a true value (the MPU rule:
      --  "xs cannot be changed at runtime").
      Xs        : Boolean := True;
      --  nobigint: stored; the Ada random_ndigit_prime has no bigint
      --  restriction switch, so it has no other effect.
      Nobigint  : Boolean := False;
      --  The key that names the Perl big-number back end (spelled in two
      --  parts in Config.adb): stored only. Ada has no such back end.
      Perl_Backend : Boolean := False;
      --  bigint and trybigint: the last class text given, stored only.
      --  Ada has no Perl bigint classes, so it selects nothing.
      Bigint_Class : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.Null_Unbounded_String;
   end record;
   --  Key names that Prime_Set_Config accepts, in lower case after lc:
   --  verbose, xs, nobigint, bigint, trybigint, secure, irand,
   --  use_primeinc, the Perl back end key, and the assume_rh names
   --  (/^(assume[_ ]?)?[ge]?rh$/ and /riemann\s*h/). Every other key,
   --  maxbits included, is unknown (MPU croaks).
   --  Port of the key tests in prime_set_config.
   function Is_Known_Key (Key : String) return Boolean;
   --  Value that Prime_Set_Config accepts for Key. A verbose value is
   --  digits (one or more, any number) or starts with t, y, f or n.
   --  Other values are accepted; flag keys read them with Perl truth
   --  ("" and "0" false).
   function Is_Valid_Value (Key : String; Value : String) return Boolean;
   --  Port of prime_get_config: a copy of the current settings.
   function Prime_Get_Config return Config_Record
     with Post => Prime_Get_Config'Result.Maxbits = Max_Bits;
   --  Port of prime_set_config for one key and value.
   --  MPU croaks on an unknown key or an invalid verbose value, on a
   --  false xs, and on clearing secure. All of these raise
   --  Math_Prime_Util.Errors.Configuration_Error and leave the settings
   --  unchanged. The precondition raises it too, so the result is the
   --  same with contracts on; the body repeats the checks for builds
   --  without contracts (alire.toml release.contracts = "No").
   --  The irand key never raises: it has no effect, before or after
   --  secure (Util.pm prime_set_config only warns that it is deprecated).
   --  Secure and manual seeding: MPU refuses srand and csrand with a
   --  seed once secure is set (Util.pm POD; XS.xs srand and csrand). The
   --  Ada port does not. Decision: Ada generators are caller-owned
   --  objects, and Srand and Csrand with a seed in
   --  Math_Prime_Util.Random are SPARK subprograms whose contracts have
   --  no exception; refusing would need a read of this global setting
   --  (a protected object, outside SPARK) or a larger change of the
   --  Random interface. So secure does not lock them, and a caller that
   --  needs the MPU rule checks Prime_Get_Config.Secure before seeding.
   procedure Prime_Set_Config (Key : String; Value : String)
     with Pre => (Is_Known_Key (Key) and then Is_Valid_Value (Key, Value))
                 or else raise Math_Prime_Util.Errors.Configuration_Error,
          Post => Prime_Get_Config.Maxbits = Max_Bits;
   --  Platform constants (XS.xs newCONSTSUB block).
   function Uvsize return Positive
     with Post => Uvsize'Result = Uv_Size;

   --  Bits in a UV: XS.xs _uvbits = UVSIZE * 8.
   function Uvbits return Positive
     with Post => Uvbits'Result = Uv_Size * 8;

   --  XS.xs: IVSIZE.
   function Ivsize return Positive
     with Post => Ivsize'Result = Iv_Size;

   --  XS.xs: NVSIZE.
   function Nvsize return Positive
     with Post => Nvsize'Result = Nv_Size;

   --  XS.xs: NVMANTBITS.
   function Nvmantbits return Positive
     with Post => Nvmantbits'Result = Nv_Mant_Bits;

   --  XS.xs: NVMANTDIGITS, (NVMANTBITS+1) / 3.322.
   function Nvmantdigits return Positive
     with Post => Nvmantdigits'Result = Nv_Mant_Digits;

end Math_Prime_Util.Config;
