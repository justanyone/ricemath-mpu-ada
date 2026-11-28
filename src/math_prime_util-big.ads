with Ada.Numerics.Big_Numbers.Big_Integers;
with Math_Prime_Util.Int;
with Math_Prime_Util.Vec;

--  Unbounded integer tier: Ada 2022 Big_Integers, SPARK_Mode Off.
--  Big is the parent for shared parsing, conversion, and optional results.
--  Child packages follow native package boundaries, not fixture filenames.
--  bigint_arith maps to Big.Arith; bigint_combinat to Big.Combinat.
--  bigint_counts maps to Big.Count; bigint_factor to Big.Factor.
--  bigint_families maps to Big.Families, including family_bounds,
--  family_counts, and family_nth fixture families.
--  bigint_functions maps to the child that owns each native function.
--  bigint_goldbach maps to Big.Families; bigint_iter to Big.Iter.
--  bigint_modular maps to Big.Modular; bigint_predicates and
--  bigint_primality map to Big.Primality or their native owner.
--  bigint_proving maps to Big.Proving; bigint_random to Big.Random.
--  bigint_rational maps to Big.Rational; bigint_sequences to Big.Lucas
--  or Big.Combinat according to the native sequence owner.
--  bigint_sets maps to Vec, whose integer elements are already unbounded.
--  bigint_digits remains in Digit_Operations.Bigints (no Big.Digits).
--  The modhelpers exception replays through Big.Modular, not a new child.
--  The random_proven exception belongs to Big.Random and Big.Proving.
--  The moretests exception groups cross-family checks by native owner.
--  The oneint exception groups unary checks by native owner as well.
--  Fixtures describe coverage; they do not require duplicate public APIs.
--  Public function names match native names without Big or width suffixes.
--  Scalar results use BI.Big_Integer, Boolean, or bounded counts/signs.
--  Lists reuse Math_Prime_Util.Vec.Int_Vector; no second vector type.
--  Multiple results use named records such as quotient/remainder pairs.
--  Optional_Big represents MPU undef; Undefined has no numeric payload.
--  Decimal Value accepts digits and an optional initial minus only.
--  Image emits canonical decimal text without a leading blank.
--  Malformed decimal input raises Constraint_Error.
--  Narrowing requires the matching Fits predicate; contract failures raise
--  Assertion_Error with assertions enabled, otherwise range errors apply.
--  MPU croak cases use Math_Prime_Util.Errors as documented by each child.
package Math_Prime_Util.Big with SPARK_Mode => Off is
   package BI renames Ada.Numerics.Big_Numbers.Big_Integers;
   subtype I128 is Math_Prime_Util.Int.I128;
   subtype Int_Vector is Math_Prime_Util.Vec.Int_Vector;
   use type BI.Big_Integer;

   --  Parse decimal digits with optional minus; invalid text raises CE.
   function Value (Text : String) return BI.Big_Integer
     with Post => BI.Is_Valid (Value'Result);
   --  Canonical decimal spelling, without a leading blank; no errors.
   function Image (N : BI.Big_Integer) return String
     with Post => Image'Result'Length > 0
       and then Image'Result (Image'Result'First) /= ' ';

   --  Exact unsigned 64-bit widening; no errors.
   function To_Big (N : U64) return BI.Big_Integer
     with Post => To_Big'Result >= 0;
   --  Exact unsigned 128-bit widening; no errors.
   function To_Big (N : U128) return BI.Big_Integer
     with Post => To_Big'Result >= 0;
   --  Exact signed 128-bit widening; no errors.
   function To_Big (N : I128) return BI.Big_Integer
     with Post => BI.Is_Valid (To_Big'Result);

   --  True exactly for the unsigned 64-bit range; no errors.
   function Fits_U64 (N : BI.Big_Integer) return Boolean
     with Post => Fits_U64'Result = (N >= 0 and then N <= To_Big (U64'Last));
   --  True exactly for the unsigned 128-bit range; no errors.
   function Fits_U128 (N : BI.Big_Integer) return Boolean
     with Post => Fits_U128'Result = (N >= 0 and then N <= To_Big (U128'Last));
   --  True exactly for the signed 128-bit range; no errors.
   function Fits_I128 (N : BI.Big_Integer) return Boolean
     with Post => Fits_I128'Result =
       (N >= To_Big (I128'First) and then N <= To_Big (I128'Last));

   --  Exact narrowing; an unrepresentable input violates the precondition.
   function To_U64 (N : BI.Big_Integer) return U64
     with Pre => Fits_U64 (N), Post => To_Big (To_U64'Result) = N;
   --  Exact narrowing; an unrepresentable input violates the precondition.
   function To_U128 (N : BI.Big_Integer) return U128
     with Pre => Fits_U128 (N), Post => To_Big (To_U128'Result) = N;
   --  Exact narrowing; an unrepresentable input violates the precondition.
   function To_I128 (N : BI.Big_Integer) return I128
     with Pre => Fits_I128 (N), Post => To_Big (To_I128'Result) = N;

   type Optional_Big (Defined : Boolean := False) is record
      case Defined is
         when True => Value : BI.Big_Integer;
         when False => null;
      end case;
   end record;
   Undefined : constant Optional_Big := (Defined => False);
end Math_Prime_Util.Big;
