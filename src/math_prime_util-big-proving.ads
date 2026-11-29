with Math_Prime_Util.Primality;
with Math_Prime_Util.Proving;

--  Unbounded primality proving after PrimalityProving.pm and PP.pm: the
--  BLS75 n-1 proof, the AKS test and the verification of MPU 1.0
--  certificates. The native counterparts live in Math_Prime_Util.Proving;
--  the factoring comes from Math_Prime_Util.Big.Factor and the modular and
--  primality helpers from Big.Modular, Big.Arith and Big.Primality.
--  Big_Integers only, no external library. A value or an intermediate result
--  above the limit of the standard big integer package raises Storage_Error
--  (it is not caught here). Proving with ECPP is not part of this unit: a
--  number whose n-1 cannot be factored far enough gives result 1 (as MPU
--  does when it cannot prove) with an empty certificate. Certificates of
--  the kinds ECPP, ECPP3 and ECPP4 are verified as the pure-Perl path of
--  PrimalityProving.pm does. Certificate text uses LF line ends.
package Math_Prime_Util.Big.Proving with SPARK_Mode => Off is
   --  0 composite, 1 probable prime (not proven), 2 proven prime.
   subtype Prime_Result is Math_Prime_Util.Primality.Prime_Result;
   --  The outcomes of the native tier: a valid proof, a failed proof,
   --  invalid syntax, or a proof kind outside this implementation.
   subtype Verify_Status is Math_Prime_Util.Proving.Verify_Status;
   use type Prime_Result;
   use type Verify_Status;
   --  The result and the certificate text of a proof attempt.
   type Certified_Result (Certificate_Length : Natural) is record
      Result : Prime_Result;
      Certificate : String (1 .. Certificate_Length);
   end record;
   --  PP.pm: is_aks_prime. Negative N, N below two and perfect powers give
   --  False; two gives True; an N above 11 divisible by 2, 3, 5, 7 or 11
   --  gives False. Any other N up to 2**32 uses the native AKS test; up to
   --  2**64 - 1 that test would need minutes, so the BPSW answer (exact in
   --  that range, like any deterministic test) is returned. A larger N raises
   --  Constraint_Error: the reference fails there (fixture ERROR rows).
   function Is_Aks_Prime (N : BI.Big_Integer) return Boolean;
   --  PP.pm: is_provable_prime. 0 for a composite, 2 for a proven prime,
   --  1 when n-1 cannot be factored far enough (the proof needs ECPP).
   --  Up to 2**64 - 1 the proof is BPSW as in the native tier. Negative N
   --  and N below two give 0.
   function Is_Provable_Prime (N : BI.Big_Integer) return Prime_Result
     with Post => (if N < 2 then Is_Provable_Prime'Result = 0);
   --  PP.pm: is_provable_prime_with_cert; PrimalityProving.pm:
   --  primality_proof_bls75. The result and an MPU 1.0 certificate: Type
   --  Small up to 2**64 - 1, Type BLS5 above it with the proofs of the
   --  factors above 2**64 - 1 appended. Composites and unproven numbers give
   --  an empty certificate.
   function Is_Provable_Prime_With_Cert
     (N : BI.Big_Integer) return Certified_Result
     with Post => Is_Provable_Prime_With_Cert'Result.Result in 0 | 1 | 2
       and then (if Is_Provable_Prime_With_Cert'Result.Result /= 2 then
                   Is_Provable_Prime_With_Cert'Result.Certificate_Length = 0);
   --  PP.pm: prime_certificate. The certificate text alone; empty for a
   --  composite and for a number that is not proven.
   function Prime_Certificate (N : BI.Big_Integer) return String
     with Post => (if N < 2 then Prime_Certificate'Result'Length = 0);
   --  PrimalityProving.pm: verify_cert. Types Small, BLS5, BLS3, Pocklington,
   --  BLS15, Lucas, ECPP, ECPP3 (Primo type 3) and ECPP4 (Primo type 4), the
   --  type name in any case; blank lines, comment lines and unknown lines
   --  outside a proof are ignored and the Version line is not read.
   --  Malformed is invalid syntax (also a missing proof target, a base other
   --  than 10, a BLS5 proof without its ---- line, a missing or repeated
   --  field of a proof), Unsupported is a proof kind that this unit does not
   --  know, Not_Proven is a proof that fails a condition (for ECPP also a
   --  curve denominator that shares a proper factor with N), a target that
   --  is not a probable prime, or a prime of the chain above 2**64 - 1
   --  without a proof of its own. No parsing errors escape.
   function Verify_Prime_Status (Certificate : String) return Verify_Status
     with Post => (if Certificate'Length = 0 then
                     Verify_Prime_Status'Result =
                       Math_Prime_Util.Proving.Malformed);
   --  PrimalityProving.pm: verify_cert as the 0 or 1 of MPU: True exactly
   --  when Verify_Prime_Status gives Proven.
   function Verify_Prime (Certificate : String) return Boolean
     with Post => (if Certificate'Length = 0 then not Verify_Prime'Result);
end Math_Prime_Util.Big.Proving;
