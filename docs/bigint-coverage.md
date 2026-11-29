# Big integer export coverage (part 1: exports before "m")

This file records, for each export of Math::Prime::Util (MPU), the Ada native
function, the Ada Big function or the reason that there is none, and the
fixture files that have rows of the export. Part 1 holds the exports whose
lower-case name sorts before "m": the first character is a digit or a to l.
Part 2 adds the exports from "m" to "z" and the totals.

Source of the list: `reference/mpu/lib/Math/Prime/Util.pm`. Read the list as
the union of two variables: the words of the `qw( ... )` block of the
statement `our @EXPORT_OK =` (line 14), and the words of the `qw/ ... /`
list of the statement `push @EXPORT_OK, (qw/ ... /);` (line 144, the
appended exports). Part 1 has the names of that union that sort before "m".

The table has one line for each export, in the order of the lower-case names.
The four cells are:

1. the export name;
2. the Ada native function, with its full package name;
3. the Ada Big function with its full package name, or `reason: ` and one
   reason group (the groups are below);
4. the file names in `tests/fixtures` that have rows whose first field is the
   export name, or `none` when no fixture has such a row (the direct tests
   of that export are Ada tests). No line numbers: they change when a
   fixture is made again.

A Big function that is the same package entry as the native function is a
shared entry that already accepts Big_Integer or generic elements.

Reason groups for an export without a Big form:

- **Configuration**: configuration, cache preparation or cache release; shared by both integer tiers.
- **Real_Result**: real-valued API or decimal real text; no Big_Integer result form.
- **Native_Range**: fixed-width random draw, bytes, entropy or generator seed; the range or type is part of the API.
- **Collection_Index**: combinatorial collection sizes and indices use native Natural.
- **Native_Only**: an integer function with only a native form on this branch; this is a coverage gap, not a range limit.

| MPU export | Ada native function | Ada Big function / reason group | Fixture files |
| --- | --- | --- | --- |
| `absint` | `Math_Prime_Util.Digit_Operations.Absint` | `Math_Prime_Util.Digit_Operations.Bigints.Absint` | `digits.tsv` |
| `abundance` | `Math_Prime_Util.Arith.Abundance` | `Math_Prime_Util.Big.Functions.Abundance` | `arith.tsv`, `bigint_functions.tsv` |
| `add1int` | `Math_Prime_Util.Digit_Operations.Add1int` | `Math_Prime_Util.Digit_Operations.Bigints.Add1int` | `digits.tsv` |
| `addint` | `Math_Prime_Util.Digit_Operations.Addint` | `Math_Prime_Util.Digit_Operations.Bigints.Addint` | `digits.tsv` |
| `addmod` | `Math_Prime_Util.Int.Wide.Addmod` | `Math_Prime_Util.Big.Arith.Addmod` | `bigint_arith.tsv`, `int.tsv`, `modular.tsv` |
| `aliquot_sum` | `Math_Prime_Util.Arith.Aliquot_Sum` | `Math_Prime_Util.Big.Functions.Aliquot_Sum` | `arith.tsv`, `bigint_functions.tsv` |
| `allrootmod` | `Math_Prime_Util.Modular.Allrootmod` | `Math_Prime_Util.Big.Modular.Allrootmod` | `bigint_modhelpers.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `allsqrtmod` | `Math_Prime_Util.Modular.Allsqrtmod` | `Math_Prime_Util.Big.Modular.Allsqrtmod` | `bigint_modular.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `almost_prime_count` | `Math_Prime_Util.Families.Almost_Prime_Count` | `Math_Prime_Util.Big.Family_Counts.Almost_Prime_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `almost_prime_count_approx` | `Math_Prime_Util.Families.Almost_Prime_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Almost_Prime_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `almost_prime_count_lower` | `Math_Prime_Util.Families.Almost_Prime_Count_Lower` | `Math_Prime_Util.Big.Family_Bounds.Almost_Prime_Count_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `almost_prime_count_upper` | `Math_Prime_Util.Families.Almost_Prime_Count_Upper` | `Math_Prime_Util.Big.Family_Bounds.Almost_Prime_Count_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `almost_primes` | `Math_Prime_Util.Families.Almost_Primes` | `Math_Prime_Util.Big.Families.Almost_Primes` | `bigint_families.tsv`, `families.tsv` |
| `bell_number` | `Math_Prime_Util.Combinat.Bell_Number` | `Math_Prime_Util.Big.Combinat.Bell_Number` | `bigint_combinat.tsv`, `combinat.tsv` |
| `bernfrac` | `Math_Prime_Util.Combinat.Bernfrac` | `Math_Prime_Util.Big.Combinat.Bernfrac` | `bigint_combinat.tsv`, `combinat.tsv` |
| `bernreal` | `Math_Prime_Util.Real.Bernreal` | reason: Real_Result | `real.tsv` |
| `bestrational` | `Math_Prime_Util.Rational.Bestrational` | reason: Real_Result | `rational.tsv` |
| `binomial` | `Math_Prime_Util.Combinat.Binomial` | `Math_Prime_Util.Big.Arith.Binomial` | `bigint_arith.tsv`, `combinat.tsv` |
| `binomialmod` | `Math_Prime_Util.Modular.Binomialmod` | `Math_Prime_Util.Big.Modular.Binomialmod` | `bigint_modular.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `calkin_wilf_n` | `Math_Prime_Util.Rational.Calkin_Wilf_N` | `Math_Prime_Util.Big.Rational.Calkin_Wilf_N` | `bigint_rational.tsv`, `rational.tsv` |
| `carmichael_lambda` | `Math_Prime_Util.Arith.Totients.Carmichael_Lambda` | `Math_Prime_Util.Big.Factor.Carmichael_Lambda` | `arith.tsv`, `bigint_factor.tsv` |
| `catalan_number` | `Math_Prime_Util.Combinat.Catalan_Number` | `Math_Prime_Util.Big.Combinat.Catalan_Number` | `bigint_combinat.tsv`, `combinat.tsv` |
| `cdivint` | `Math_Prime_Util.Digit_Operations.Cdivint` | `Math_Prime_Util.Digit_Operations.Bigints.Cdivint` | `digits.tsv` |
| `cdivrem` | `Math_Prime_Util.Digit_Operations.Cdivrem` | `Math_Prime_Util.Digit_Operations.Bigints.Cdivrem` | `digits.tsv` |
| `cheb_factor` | `Math_Prime_Util.Factor.Cheb_Factor` | `Math_Prime_Util.Big.Factor.Cheb_Factor` | `bigint_moretests.tsv`, `factor.tsv` |
| `chebyshev_psi` | `Math_Prime_Util.Count.Chebyshev_Psi` | reason: Real_Result | `count.tsv`, `real.tsv` |
| `chebyshev_theta` | `Math_Prime_Util.Count.Chebyshev_Theta` | reason: Real_Result | `count.tsv`, `real.tsv` |
| `chinese` | `Math_Prime_Util.Modular.Chinese` | `Math_Prime_Util.Big.Modular.Chinese` | `arith.tsv`, `bigint_modular.tsv` |
| `chinese2` | `Math_Prime_Util.Modular.Chinese2` | `Math_Prime_Util.Big.Modular.Chinese2` | `arith.tsv`, `bigint_modhelpers.tsv` |
| `cmpint` | `Math_Prime_Util.Digit_Operations.Cmpint` | `Math_Prime_Util.Digit_Operations.Bigints.Cmpint` | `digits.tsv` |
| `consecutive_integer_lcm` | `Math_Prime_Util.Combinat.Consecutive_Integer_Lcm` | `Math_Prime_Util.Big.Sequences.Consecutive_Integer_Lcm` | `bigint_sequences.tsv`, `combinat.tsv` |
| `contfrac` | `Math_Prime_Util.Rational.Contfrac` | `Math_Prime_Util.Big.Rational.Contfrac` | `bigint_rational.tsv`, `rational.tsv` |
| `convergents` | `Math_Prime_Util.Rational.Convergents` | `Math_Prime_Util.Big.Rational.Convergents` | `bigint_rational.tsv`, `rational.tsv` |
| `cornacchia` | `Math_Prime_Util.Modular.Cornacchia` | `Math_Prime_Util.Big.Modular.Cornacchia` | `bigint_modhelpers.tsv`, `modular.tsv` |
| `crootint` | `Math_Prime_Util.Int.Crootint` | `Math_Prime_Util.Big.Functions.Crootint` | `bigint_functions.tsv`, `int.tsv` |
| `csrand` | `Math_Prime_Util.Random.Csrand` | reason: Native_Range | none |
| `dedekind_psi` | `Math_Prime_Util.Arith.Totients.Dedekind_Psi` | `Math_Prime_Util.Big.Functions.Dedekind_Psi` | `arith.tsv`, `bigint_functions.tsv` |
| `digital_root` | `Math_Prime_Util.Digit_Operations.Digital_Root` | `Math_Prime_Util.Digit_Operations.Bigints.Digital_Root` | `bigint_digits.tsv`, `digits.tsv` |
| `divint` | `Math_Prime_Util.Digit_Operations.Divint` | `Math_Prime_Util.Digit_Operations.Bigints.Divint` | `digits.tsv` |
| `divisor_sum` | `Math_Prime_Util.Arith.Divisor_Sum` | `Math_Prime_Util.Big.Factor.Divisor_Sum` | `arith.tsv`, `bigint_factor.tsv`, `factor.tsv` |
| `divisors` | `Math_Prime_Util.Factor.Divisors` | `Math_Prime_Util.Big.Factor.Divisors` | `bigint_factor.tsv`, `factor.tsv` |
| `divmod` | `Math_Prime_Util.Modular.Divmod` | `Math_Prime_Util.Big.Arith.Divmod` | `bigint_arith.tsv`, `modular.tsv` |
| `divrem` | `Math_Prime_Util.Digit_Operations.Divrem` | `Math_Prime_Util.Digit_Operations.Bigints.Divrem` | `digits.tsv` |
| `drand` | `Math_Prime_Util.Random.Drand` | reason: Real_Result | `random.tsv` |
| `ecm_factor` | `Math_Prime_Util.Factor.Ecm_Factor` | `Math_Prime_Util.Big.Factor.Ecm_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `entropy_bytes` | `Math_Prime_Util.Random.Entropy_Bytes` | reason: Native_Range | none |
| `euler_phi` | `Math_Prime_Util.Arith.Euler_Phi` | `Math_Prime_Util.Big.Factor.Euler_Phi` | `arith.tsv`, `bigint_factor.tsv` |
| `exp_mangoldt` | `Math_Prime_Util.Arith.Exp_Mangoldt` | `Math_Prime_Util.Big.Functions.Exp_Mangoldt` | `arith.tsv`, `bigint_functions.tsv` |
| `ExponentialIntegral` | `Math_Prime_Util.Real.Exponentialintegral` | reason: Real_Result | `real.tsv` |
| `factor` | `Math_Prime_Util.Factor.Wide.Factor` | `Math_Prime_Util.Big.Factor.Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `factor_exp` | `Math_Prime_Util.Factor.Factor_Exp` | `Math_Prime_Util.Big.Factor.Factor_Exp` | `bigint_factor.tsv`, `factor.tsv` |
| `factorial` | `Math_Prime_Util.Combinat.Factorial` | `Math_Prime_Util.Big.Arith.Factorial` | `bigint_arith.tsv`, `combinat.tsv` |
| `factorialmod` | `Math_Prime_Util.Modular.Factorialmod` | `Math_Prime_Util.Big.Modular.Factorialmod` | `bigint_modular.tsv`, `modular.tsv` |
| `falling_factorial` | `Math_Prime_Util.Combinat.Falling_Factorial` | `Math_Prime_Util.Big.Combinat.Falling_Factorial` | `bigint_combinat.tsv`, `combinat.tsv` |
| `farey` | `Math_Prime_Util.Rational.Farey` | reason: Native_Only | `rational.tsv` |
| `farey_rank` | `Math_Prime_Util.Rational.Farey_Rank` | `Math_Prime_Util.Big.Rational.Farey_Rank` | `bigint_oneint.tsv`, `rational.tsv` |
| `fdivrem` | `Math_Prime_Util.Digit_Operations.Fdivrem` | `Math_Prime_Util.Digit_Operations.Bigints.Fdivrem` | `digits.tsv` |
| `fermat_factor` | `Math_Prime_Util.Factor.Fermat_Factor` | `Math_Prime_Util.Big.Factor.Fermat_Factor` | `bigint_moretests.tsv`, `factor.tsv` |
| `fibonacci` | `Math_Prime_Util.Lucas.Fibonacci` | `Math_Prime_Util.Big.Sequences.Fibonacci` | `bigint_sequences.tsv`, `lucas.tsv` |
| `floor_sum` | `Math_Prime_Util.Int.Floor_Sum` | `Math_Prime_Util.Big.Sequences.Floor_Sum` | `bigint_sequences.tsv` |
| `foralmostprimes` | `Math_Prime_Util.Iter.Ranges.Foralmostprimes` | `Math_Prime_Util.Big.Iter.Foralmostprimes` | `bigint_iter.tsv`, `iter.tsv` |
| `forcomb` | `Math_Prime_Util.Iter.Forcomb` | reason: Collection_Index | `iter.tsv` |
| `forcomp` | `Math_Prime_Util.Iter.Forcomp` | reason: Collection_Index | `iter.tsv` |
| `forcomposites` | `Math_Prime_Util.Iter.Forcomposites` | `Math_Prime_Util.Big.Iter.Forcomposites` | `iter.tsv` |
| `forderange` | `Math_Prime_Util.Iter.Forderange` | reason: Collection_Index | `iter.tsv` |
| `fordivisors` | `Math_Prime_Util.Iter.Ranges.Fordivisors` | `Math_Prime_Util.Big.Iter.Fordivisors` | `bigint_iter.tsv`, `iter.tsv` |
| `forfactored` | `Math_Prime_Util.Iter.Forfactored` | `Math_Prime_Util.Big.Iter.Forfactored` | `bigint_iter.tsv`, `iter.tsv` |
| `formultiperm` | `Math_Prime_Util.Iter.Formultiperm` | reason: Collection_Index | `iter.tsv` |
| `foroddcomposites` | `Math_Prime_Util.Iter.Ranges.Foroddcomposites` | `Math_Prime_Util.Big.Iter.Foroddcomposites` | `iter.tsv` |
| `forpart` | `Math_Prime_Util.Iter.Forpart` | reason: Collection_Index | `iter.tsv` |
| `forperm` | `Math_Prime_Util.Iter.Forperm` | reason: Collection_Index | `iter.tsv` |
| `forprimes` | `Math_Prime_Util.Iter.Forprimes` | `Math_Prime_Util.Big.Iter.Forprimes` | `iter.tsv` |
| `forsemiprimes` | `Math_Prime_Util.Iter.Ranges.Forsemiprimes` | `Math_Prime_Util.Big.Iter.Forsemiprimes` | `bigint_iter.tsv`, `iter.tsv` |
| `forsetproduct` | `Math_Prime_Util.Iter.Forsetproduct` | reason: Collection_Index | `iter.tsv` |
| `forsquarefree` | `Math_Prime_Util.Iter.Ranges.Forsquarefree` | `Math_Prime_Util.Big.Iter.Forsquarefree` | `bigint_iter.tsv`, `iter.tsv` |
| `forsquarefreeint` | `Math_Prime_Util.Iter.Ranges.Forsquarefreeint` | `Math_Prime_Util.Big.Iter.Forsquarefreeint` | `bigint_iter.tsv`, `iter.tsv` |
| `frobenius_number` | `Math_Prime_Util.Combinat.Frobenius_Number` | `Math_Prime_Util.Big.Sequences.Frobenius_Number` | `bigint_sequences.tsv`, `combinat.tsv` |
| `from_contfrac` | `Math_Prime_Util.Rational.From_Contfrac` | `Math_Prime_Util.Big.Rational.From_Contfrac` | `bigint_rational.tsv`, `rational.tsv` |
| `fromdigits` | `Math_Prime_Util.Digit_Operations.Fromdigits` | `Math_Prime_Util.Digit_Operations.Bigints.Fromdigits` | `bigint_digits.tsv`, `digits.tsv` |
| `fromzeckendorf` | `Math_Prime_Util.Digit_Operations.Fromzeckendorf` | `Math_Prime_Util.Digit_Operations.Bigints.Fromzeckendorf` | `bigint_digits.tsv`, `digits.tsv` |
| `fubini` | `Math_Prime_Util.Combinat.Fubini` | `Math_Prime_Util.Big.Combinat.Fubini` | `bigint_combinat.tsv`, `combinat.tsv` |
| `gcd` | `Math_Prime_Util.Int.Wide.Gcd` | `Math_Prime_Util.Big.Arith.Gcd` | `bigint_arith.tsv`, `int.tsv` |
| `gcdext` | `Math_Prime_Util.Int.Gcdext` | `Math_Prime_Util.Big.Arith.Gcdext` | `bigint_arith.tsv`, `int.tsv` |
| `goldbach_pair_count` | `Math_Prime_Util.Goldbach.Goldbach_Pair_Count` | `Math_Prime_Util.Big.Goldbach.Goldbach_Pair_Count` | `bigint_goldbach.tsv`, `families.tsv` |
| `goldbach_pairs` | `Math_Prime_Util.Goldbach.Goldbach_Pairs` | `Math_Prime_Util.Big.Goldbach.Goldbach_Pairs` | `bigint_goldbach.tsv`, `families.tsv` |
| `hammingweight` | `Math_Prime_Util.Digit_Operations.Hammingweight` | `Math_Prime_Util.Digit_Operations.Bigints.Hammingweight` | `digits.tsv` |
| `harmfrac` | `Math_Prime_Util.Combinat.Harmfrac` | `Math_Prime_Util.Big.Combinat.Harmfrac` | `bigint_combinat.tsv`, `combinat.tsv` |
| `harmreal` | `Math_Prime_Util.Real.Harmreal` | reason: Real_Result | `real.tsv` |
| `hclassno` | `Math_Prime_Util.Combinat.Hclassno` | `Math_Prime_Util.Big.Combinat.Hclassno` | `arith.tsv`, `bigint_oneint.tsv`, `combinat.tsv` |
| `holf_factor` | `Math_Prime_Util.Factor.Holf_Factor` | `Math_Prime_Util.Big.Factor.Holf_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `integer_complexity` | `Math_Prime_Util.Combinat.Integer_Complexity` | `Math_Prime_Util.Big.Combinat.Integer_Complexity` | `bigint_oneint.tsv`, `combinat.tsv` |
| `inverse_li` | `Math_Prime_Util.Real.Inverse_Li` | `Math_Prime_Util.Big.Family_Bounds.Inverse_Li` | `bigint_family_bounds.tsv`, `real.tsv` |
| `inverse_li_nv` | `Math_Prime_Util.Real.Inverse_Li_Nv` | reason: Real_Result | `real.tsv` |
| `inverse_sigma0` | `Math_Prime_Util.Arith.Inverse_Sigma0` | `Math_Prime_Util.Big.Combinat.Inverse_Sigma0` | `arith.tsv`, `bigint_oneint.tsv` |
| `inverse_sigma0_count` | `Math_Prime_Util.Arith.Inverse_Sigma0_Count` | `Math_Prime_Util.Big.Combinat.Inverse_Sigma0_Count` | `arith.tsv`, `bigint_oneint.tsv` |
| `inverse_totient` | `Math_Prime_Util.Arith.Totients.Inverse_Totient` | `Math_Prime_Util.Big.Functions.Inverse_Totient` | `arith.tsv`, `bigint_functions.tsv` |
| `invmod` | `Math_Prime_Util.Int.Invmod` | `Math_Prime_Util.Big.Arith.Invmod` | `bigint_arith.tsv`, `int.tsv`, `modular.tsv` |
| `irand` | `Math_Prime_Util.Random.Irand` | reason: Native_Range | `random.tsv` |
| `irand32` | `Math_Prime_Util.Random.Irand32` | reason: Native_Range | `random.tsv` |
| `irand64` | `Math_Prime_Util.Random.Irand64` | reason: Native_Range | `random.tsv` |
| `is_aks_prime` | `Math_Prime_Util.Proving.Is_Aks_Prime` | `Math_Prime_Util.Big.Proving.Is_Aks_Prime` | `bigint_proving.tsv`, `primality.tsv` |
| `is_almost_extra_strong_lucas_pseudoprime` | `Math_Prime_Util.Primality.Is_Almost_Extra_Strong_Lucas_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Almost_Extra_Strong_Lucas_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_almost_prime` | `Math_Prime_Util.Factor.Is_Almost_Prime` | `Math_Prime_Util.Big.Predicates.Is_Almost_Prime` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_bpsw_prime` | `Math_Prime_Util.Primality.Is_Bpsw_Prime` | `Math_Prime_Util.Big.Primality.Is_BPSW_Prime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_carmichael` | `Math_Prime_Util.Factor.Classes.Is_Carmichael` | `Math_Prime_Util.Big.Modular.Is_Carmichael` | `bigint_modular.tsv`, `factor.tsv` |
| `is_catalan_pseudoprime` | `Math_Prime_Util.Primality.Is_Catalan_Pseudoprime` | `Math_Prime_Util.Big.Combinat.Is_Catalan_Pseudoprime` | `bigint_oneint.tsv`, `primality.tsv` |
| `is_chen_prime` | `Math_Prime_Util.Primality.Is_Chen_Prime` | `Math_Prime_Util.Big.Primality.Is_Chen_Prime` | `bigint_moretests.tsv`, `families.tsv`, `primality.tsv` |
| `is_congruent` | `Math_Prime_Util.Digit_Operations.Is_Congruent` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Congruent` | `combinat.tsv` |
| `is_congruent_number` | `Math_Prime_Util.Combinat.Is_Congruent_Number` | `Math_Prime_Util.Big.Combinat.Is_Congruent_Number` | `bigint_oneint.tsv`, `combinat.tsv` |
| `is_cyclic` | `Math_Prime_Util.Factor.Classes.Is_Cyclic` | `Math_Prime_Util.Big.Predicates.Is_Cyclic` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_delicate_prime` | `Math_Prime_Util.Primality.Is_Delicate_Prime` | `Math_Prime_Util.Big.Primality.Is_Delicate_Prime` | `bigint_moretests.tsv`, `primality.tsv` |
| `is_divisible` | `Math_Prime_Util.Digit_Operations.Is_Divisible` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Divisible` | `combinat.tsv` |
| `is_euler_plumb_pseudoprime` | `Math_Prime_Util.Primality.Is_Euler_Plumb_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Euler_Plumb_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_euler_pseudoprime` | `Math_Prime_Util.Primality.Is_Euler_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Euler_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_even` | `Math_Prime_Util.Digit_Operations.Is_Even` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Even` | `combinat.tsv` |
| `is_extra_strong_lucas_pseudoprime` | `Math_Prime_Util.Primality.Is_Extra_Strong_Lucas_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Extra_Strong_Lucas_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_frobenius_khashin_pseudoprime` | `Math_Prime_Util.Primality.Is_Frobenius_Khashin_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Frobenius_Khashin_Pseudoprime` | `bigint_moretests.tsv`, `primality.tsv` |
| `is_frobenius_pseudoprime` | `Math_Prime_Util.Primality.Is_Frobenius_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Frobenius_Pseudoprime` | `bigint_moretests.tsv`, `primality.tsv` |
| `is_frobenius_underwood_pseudoprime` | `Math_Prime_Util.Primality.Is_Frobenius_Underwood_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Frobenius_Underwood_Pseudoprime` | `bigint_moretests.tsv`, `primality.tsv` |
| `is_fundamental` | `Math_Prime_Util.Modular.Is_Fundamental` | `Math_Prime_Util.Big.Predicates.Is_Fundamental` | `arith.tsv`, `bigint_predicates.tsv`, `combinat.tsv` |
| `is_gaussian_prime` | `Math_Prime_Util.Families.Is_Gaussian_Prime` | `Math_Prime_Util.Big.Primality.Is_Gaussian_Prime` | `bigint_moretests.tsv`, `families.tsv` |
| `is_happy` | `Math_Prime_Util.Combinat.Is_Happy` | `Math_Prime_Util.Big.Combinat.Is_Happy` | `bigint_digits.tsv`, `combinat.tsv` |
| `is_harshad` | `Math_Prime_Util.Digit_Operations.Is_Harshad` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Harshad` | `bigint_digits.tsv`, `digits.tsv` |
| `is_lucas_pseudoprime` | `Math_Prime_Util.Primality.Is_Lucas_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Lucas_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_lucky` | `Math_Prime_Util.Families.Is_Lucky` | reason: Native_Only | `families.tsv`, `native_top_lucky.tsv` |
| `is_mersenne_prime` | `Math_Prime_Util.Primality.Is_Mersenne_Prime` | `Math_Prime_Util.Big.Primality.Is_Mersenne_Prime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_odd` | `Math_Prime_Util.Digit_Operations.Is_Odd` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Odd` | `combinat.tsv` |
| `is_omega_prime` | `Math_Prime_Util.Factor.Is_Omega_Prime` | `Math_Prime_Util.Big.Predicates.Is_Omega_Prime` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_palindrome` | `Math_Prime_Util.Digit_Operations.Is_Palindrome` | `Math_Prime_Util.Digit_Operations.Bigints.Is_Palindrome` | `bigint_digits.tsv`, `digits.tsv` |
| `is_perfect_number` | `Math_Prime_Util.Factor.Classes.Is_Perfect_Number` | `Math_Prime_Util.Big.Predicates.Is_Perfect_Number` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_perfect_power` | `Math_Prime_Util.Powers.Is_Perfect_Power` | `Math_Prime_Util.Big.Predicates.Is_Perfect_Power` | `bigint_predicates.tsv`, `families.tsv` |
| `is_perrin_pseudoprime` | `Math_Prime_Util.Primality.Is_Perrin_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Perrin_Pseudoprime` | `bigint_moretests.tsv`, `primality.tsv` |
| `is_pillai` | `Math_Prime_Util.Combinat.Is_Pillai` | `Math_Prime_Util.Big.Combinat.Is_Pillai` | `bigint_oneint.tsv`, `combinat.tsv` |
| `is_polygonal` | `Math_Prime_Util.Combinat.Is_Polygonal` | `Math_Prime_Util.Big.Counts.Is_Polygonal` | `bigint_counts.tsv`, `combinat.tsv` |
| `is_power` | `Math_Prime_Util.Int.Is_Power` | `Math_Prime_Util.Big.Arith.Is_Power` | `bigint_arith.tsv`, `int.tsv` |
| `is_powerfree` | `Math_Prime_Util.Families.Is_Powerfree` | `Math_Prime_Util.Big.Predicates.Is_Powerfree` | `bigint_predicates.tsv`, `families.tsv` |
| `is_powerful` | `Math_Prime_Util.Families.Is_Powerful` | `Math_Prime_Util.Big.Predicates.Is_Powerful` | `bigint_predicates.tsv`, `families.tsv` |
| `is_practical` | `Math_Prime_Util.Factor.Classes.Is_Practical` | `Math_Prime_Util.Big.Predicates.Is_Practical` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_prime` | `Math_Prime_Util.Primality.Is_Prime` | `Math_Prime_Util.Big.Primality.Is_Prime` | `bigint_primality.tsv`, `primality.tsv`, `sieve.tsv` |
| `is_prime_power` | `Math_Prime_Util.Powers.Is_Prime_Power` | `Math_Prime_Util.Big.Predicates.Is_Prime_Power` | `bigint_predicates.tsv`, `families.tsv` |
| `is_primitive_root` | `Math_Prime_Util.Modular.Is_Primitive_Root` | `Math_Prime_Util.Big.Modular.Is_Primitive_Root` | `arith.tsv`, `bigint_modular.tsv` |
| `is_prob_prime` | `Math_Prime_Util.Primality.Is_Prob_Prime` | `Math_Prime_Util.Big.Primality.Is_Prob_Prime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_provable_prime` | `Math_Prime_Util.Proving.Is_Provable_Prime` | `Math_Prime_Util.Big.Proving.Is_Provable_Prime` | `bigint_proving.tsv`, `primality.tsv` |
| `is_provable_prime_with_cert` | `Math_Prime_Util.Proving.Is_Provable_Prime_With_Cert` | `Math_Prime_Util.Big.Proving.Is_Provable_Prime_With_Cert` | `bigint_proving.tsv` |
| `is_pseudoprime` | `Math_Prime_Util.Primality.Is_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_qr` | `Math_Prime_Util.Modular.Is_Qr` | `Math_Prime_Util.Big.Modular.Is_Qr` | `arith.tsv`, `bigint_modhelpers.tsv` |
| `is_quasi_carmichael` | `Math_Prime_Util.Factor.Classes.Is_Quasi_Carmichael` | `Math_Prime_Util.Big.Modular.Is_Quasi_Carmichael` | `bigint_modular.tsv`, `factor.tsv` |
| `is_ramanujan_prime` | `Math_Prime_Util.Families.Is_Ramanujan_Prime` | reason: Native_Only | `families.tsv`, `native_top_lucky.tsv` |
| `is_rough` | `Math_Prime_Util.Factor.Classes.Is_Rough` | `Math_Prime_Util.Big.Predicates.Is_Rough` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_safe_prime` | `Math_Prime_Util.Primality.Is_Safe_Prime` | `Math_Prime_Util.Big.Primality.Is_Safe_Prime` | `bigint_moretests.tsv`, `families.tsv`, `primality.tsv` |
| `is_semiprime` | `Math_Prime_Util.Factor.Is_Semiprime` | `Math_Prime_Util.Big.Predicates.Is_Semiprime` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_sidon_set` | `Math_Prime_Util.Vec.Is_Sidon_Set` | `Math_Prime_Util.Vec.Is_Sidon_Set` | `bigint_sets.tsv`, `vec.tsv` |
| `is_smooth` | `Math_Prime_Util.Factor.Classes.Is_Smooth` | `Math_Prime_Util.Big.Predicates.Is_Smooth` | `bigint_predicates.tsv`, `factor.tsv` |
| `is_square` | `Math_Prime_Util.Int.Wide.Is_Square` | `Math_Prime_Util.Big.Arith.Is_Square` | `bigint_arith.tsv`, `int.tsv` |
| `is_square_free` | `Math_Prime_Util.Factor.Is_Square_Free` | `Math_Prime_Util.Big.Factor.Is_Square_Free` | `bigint_factor.tsv`, `factor.tsv` |
| `is_strong_lucas_pseudoprime` | `Math_Prime_Util.Primality.Is_Strong_Lucas_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Strong_Lucas_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_strong_pseudoprime` | `Math_Prime_Util.Primality.Is_Strong_Pseudoprime` | `Math_Prime_Util.Big.Primality.Is_Strong_Pseudoprime` | `bigint_primality.tsv`, `primality.tsv` |
| `is_sum_of_squares` | `Math_Prime_Util.Families.Is_Sum_Of_Squares` | `Math_Prime_Util.Big.Predicates.Is_Sum_Of_Squares` | `bigint_predicates.tsv`, `families.tsv` |
| `is_sumfree_set` | `Math_Prime_Util.Vec.Is_Sumfree_Set` | `Math_Prime_Util.Vec.Is_Sumfree_Set` | `bigint_sets.tsv`, `vec.tsv` |
| `is_totient` | `Math_Prime_Util.Arith.Totients.Is_Totient` | `Math_Prime_Util.Big.Predicates.Is_Totient` | `arith.tsv`, `bigint_predicates.tsv` |
| `jordan_totient` | `Math_Prime_Util.Arith.Jordan_Totient` | `Math_Prime_Util.Big.Functions.Jordan_Totient` | `arith.tsv`, `bigint_functions.tsv` |
| `kronecker` | `Math_Prime_Util.Modular.Kronecker` | `Math_Prime_Util.Big.Arith.Kronecker` | `arith.tsv`, `bigint_arith.tsv` |
| `LambertW` | `Math_Prime_Util.Real.Lambertw` | reason: Real_Result | `real.tsv` |
| `lastfor` | `Math_Prime_Util.Iter.Lastfor` | `Math_Prime_Util.Big.Iter.Lastfor` | none |
| `lcm` | `Math_Prime_Util.Int.Lcm` | `Math_Prime_Util.Big.Arith.Lcm` | `bigint_arith.tsv`, `int.tsv` |
| `legendre_phi` | `Math_Prime_Util.Count.Legendre_Phi` | `Math_Prime_Util.Big.Family_Counts.Legendre_Phi` | `bigint_family_counts.tsv`, `count.tsv` |
| `lehman_factor` | `Math_Prime_Util.Factor.Lehman_Factor` | `Math_Prime_Util.Big.Factor.Lehman_Factor` | `bigint_moretests.tsv`, `factor.tsv` |
| `liouville` | `Math_Prime_Util.Arith.Liouville` | `Math_Prime_Util.Big.Functions.Liouville` | `arith.tsv`, `bigint_functions.tsv` |
| `LogarithmicIntegral` | `Math_Prime_Util.Real.Logarithmicintegral` | reason: Real_Result | `real.tsv` |
| `logint` | `Math_Prime_Util.Int.Logint` | `Math_Prime_Util.Big.Arith.Logint` | `bigint_arith.tsv`, `digits.tsv`, `int.tsv` |
| `lshiftint` | `Math_Prime_Util.Digit_Operations.Lshiftint` | `Math_Prime_Util.Digit_Operations.Bigints.Lshiftint` | `digits.tsv` |
| `lucas_number` | `Math_Prime_Util.Lucas.Lucas_Number` | `Math_Prime_Util.Big.Sequences.Lucas_Number` | `bigint_sequences.tsv`, `lucas.tsv` |
| `lucas_sequence` | `Math_Prime_Util.Lucas.Lucas_Sequence` | `Math_Prime_Util.Big.Primality.Lucas_Sequence` | `bigint_primality.tsv`, `lucas.tsv` |
| `lucasu` | `Math_Prime_Util.Lucas.Lucasu` | `Math_Prime_Util.Big.Sequences.Lucasu` | `bigint_sequences.tsv`, `lucas.tsv` |
| `lucasumod` | `Math_Prime_Util.Lucas.Lucasumod` | `Math_Prime_Util.Big.Modular.Lucasumod` | `bigint_modular.tsv`, `lucas.tsv` |
| `lucasuv` | `Math_Prime_Util.Lucas.Lucasuv` | `Math_Prime_Util.Big.Sequences.Lucasuv` | `bigint_sequences.tsv`, `lucas.tsv` |
| `lucasuvmod` | `Math_Prime_Util.Lucas.Lucasuvmod` | `Math_Prime_Util.Big.Modular.Lucasuvmod` | `bigint_modhelpers.tsv`, `lucas.tsv` |
| `lucasv` | `Math_Prime_Util.Lucas.Lucasv` | `Math_Prime_Util.Big.Sequences.Lucasv` | `bigint_sequences.tsv`, `lucas.tsv` |
| `lucasvmod` | `Math_Prime_Util.Lucas.Lucasvmod` | `Math_Prime_Util.Big.Modular.Lucasvmod` | `bigint_modular.tsv`, `lucas.tsv` |
| `lucky_count` | `Math_Prime_Util.Families.Lucky_Count` | reason: Native_Only | `families.tsv` |
| `lucky_count_approx` | `Math_Prime_Util.Families.Lucky_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Lucky_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `lucky_count_lower` | `Math_Prime_Util.Families.Lucky_Count_Lower` | `Math_Prime_Util.Big.Family_Bounds.Lucky_Count_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `lucky_count_upper` | `Math_Prime_Util.Families.Lucky_Count_Upper` | `Math_Prime_Util.Big.Family_Bounds.Lucky_Count_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `lucky_numbers` | `Math_Prime_Util.Families.Lucky_Numbers` | reason: Native_Only | `families.tsv` |
