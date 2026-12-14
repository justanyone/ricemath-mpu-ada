--  Real functions from Math::Prime::Util 0.75.
package Math_Prime_Util.Real is
   subtype F64 is Long_Float;
   --  real.c: Ei, _Ei. Exponential integral; zero returns -Inf (Util.pm).
   function Exponentialintegral (X : F64) return F64
     with Pre => True, Post => True;
   --  real.c: Li, _Li. Logarithmic integral; negative is invalid.
   function Logarithmicintegral (X : F64) return F64
     with Pre => X >= 0.0 or else X /= X, Post => True;
   --  real.c: ld_riemann_zeta. Returns zeta(X) minus one.
   function Riemannzeta (X : F64) return F64
     with Pre => X >= 0.0 or else X /= X, Post => True;
   --  real.c: RiemannR. Prime counting estimate; X must be positive.
   function Riemannr
     (X : F64; Epsilon : F64 := 1.0E-16) return F64
     with Pre => X > 0.0 or else X /= X, Post => True;
   --  real.c: lambertw. Principal real branch; X must be >= -1/e.
   function Lambertw (X : F64) return F64
     with Pre => X >= -0.36787944117145 or else X /= X,
          Post => True;
   --  real.c: inverse_li. Integral ceiling of the inverse li: the smallest
   --  integer R with Li (R) >= X, and zero for X = 0 (above 2**63 the
   --  ceiling of the real inverse). MPU takes only non-negative integers;
   --  this port also accepts a non-integral X and gives its ceiling.
   function Inverse_Li (X : F64) return F64
     with Pre => X >= 0.0 and then X <= F64'Last / 1024.0,
          Post => Inverse_Li'Result >= 0.0
            and then Inverse_Li'Result = F64'Floor (Inverse_Li'Result);
   --  real.c: ld_inverse_li; XS.xs: inverse_li_nv. Real inverse li.
   function Inverse_Li_Nv (X : F64) return F64
     with Pre => X >= 0.0 and then X <= F64'Last / 1024.0,
          Post => Inverse_Li_Nv'Result > 1.0;
   --  util.c: pidigits; XS.xs: Pi. Rounded significant decimal digits.
   --  The spigot workspace (about 29 bytes per digit) comes from the heap
   --  and is released before return, so the stack size of the calling task
   --  does not limit Digit_Count; the time grows with its square.
   function Pi (Digit_Count : Natural := 0) return String
     with Pre => Digit_Count <= 306_783_370, Post => Pi'Result'Length > 0;
   --  Util.pm: bernreal. Bernoulli B_n with positive B_1.
   function Bernreal (N : Natural) return F64
     with Pre => True, Post => True;
   --  PP.pm: harmreal. Harmonic sum of reciprocals from 1 through N.
   function Harmreal (N : Natural) return F64
     with Pre => True, Post => Harmreal'Result >= 0.0;
end Math_Prime_Util.Real;
