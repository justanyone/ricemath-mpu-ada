--  Memory guard of Math::Prime::Util 0.75: Util.pm prime_memfree and
--  lib/Math/Prime/Util/MemFree.pm. It releases the data that the library
--  keeps between calls: the sieve (cache.c prime_memfree) and the
--  integer complexity table (intcomplexity.c). Every function gives the
--  same result after a release; it only rebuilds what it needs.
with Ada.Finalization;
package Math_Prime_Util.Memfree is
   --  Release the cached sieve and the cached tables. Safe to repeat.
   procedure Memfree;
   --  MemFree.pm: an object that frees the caches when the last live
   --  object leaves its scope (also when an exception ends the scope).
   --  A guard that lives inside another guard does not free early.
   type Guard is limited private;
   --  True while the guard counts as live.
   function Is_Live (Object : Guard) return Boolean;
   --  Number of live guards.
   function Live_Guards return Natural;
private
   type Guard is new Ada.Finalization.Limited_Controlled with record
      Live : Boolean := False;
   end record;
   overriding procedure Initialize (Object : in out Guard);
   overriding procedure Finalize (Object : in out Guard);
end Math_Prime_Util.Memfree;
