# Big integer export coverage

This file records, for each export of Math::Prime::Util (MPU), the Ada native
function, the Ada Big function or the reason that there is none, and the
fixture files that have rows of the export.

The table holds every export of the list, one line each: the exports whose
lower-case name sorts before "m" (digit or a to l) and those from "m" to "z".

Totals for the whole file, counted in the root of the repository with:

    for g in Configuration Real_Result Native_Range Collection_Index Native_Only; do echo "$g $(grep -c "| reason: $g |" docs/bigint-coverage.md)"; done; echo exports $(grep -c '^| `' docs/bigint-coverage.md); echo big $(grep '^| `' docs/bigint-coverage.md | grep -vc '| reason: ')

- Total exports: 416
- Total with a Big form: 371
- Total Configuration: 4
- Total Real_Result: 14
- Total Native_Range: 7
- Total Collection_Index: 8
- Total Native_Only: 12

Source of the list: `reference/mpu/lib/Math/Prime/Util.pm`. Read the list as
the union of two variables: the words of the `qw( ... )` block of the
statement `our @EXPORT_OK =` (line 14), and the words of the `qw/ ... /`
list of the statement `push @EXPORT_OK, (qw/ ... /);` (line 144, the
appended exports). The table has all the names of that union.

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
| `lehman_factor` | `Math_Prime_Util.Factor.Lehman_Factor` | `Math_Prime_Util.Big.Factor.Lehman_Factor` | `bigint_factor.tsv`, `bigint_moretests.tsv`, `factor.tsv` |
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
| `mertens` | `Math_Prime_Util.Arith.Mertens` | `Math_Prime_Util.Big.Family_Counts.Mertens` | `arith.tsv`, `bigint_family_counts.tsv` |
| `miller_rabin_random` | `Math_Prime_Util.Random_Primes.Miller_Rabin_Random` | `Math_Prime_Util.Big.Random.Miller_Rabin_Random` | `bigint_random.tsv` |
| `minimal_goldbach_pair` | `Math_Prime_Util.Goldbach.Minimal_Goldbach_Pair` | `Math_Prime_Util.Big.Families.Minimal_Goldbach_Pair` | `bigint_families.tsv`, `families.tsv` |
| `modint` | `Math_Prime_Util.Digit_Operations.Modint` | `Math_Prime_Util.Digit_Operations.Bigints.Modint` | `digits.tsv` |
| `moebius` | `Math_Prime_Util.Arith.Moebius` | `Math_Prime_Util.Big.Factor.Moebius` | `arith.tsv`, `bigint_factor.tsv` |
| `muladdint` | `Math_Prime_Util.Digit_Operations.Muladdint` | `Math_Prime_Util.Digit_Operations.Bigints.Muladdint` | `digits.tsv` |
| `muladdmod` | `Math_Prime_Util.Int.Muladdmod` | `Math_Prime_Util.Big.Modular.Muladdmod` | `bigint_modhelpers.tsv`, `int.tsv`, `modular.tsv` |
| `mulint` | `Math_Prime_Util.Digit_Operations.Mulint` | `Math_Prime_Util.Digit_Operations.Bigints.Mulint` | `digits.tsv` |
| `mulmod` | `Math_Prime_Util.Int.Wide.Mulmod` | `Math_Prime_Util.Big.Arith.Mulmod` | `bigint_arith.tsv`, `int.tsv`, `modular.tsv` |
| `mulsubint` | `Math_Prime_Util.Digit_Operations.Mulsubint` | `Math_Prime_Util.Digit_Operations.Bigints.Mulsubint` | `digits.tsv` |
| `mulsubmod` | `Math_Prime_Util.Int.Mulsubmod` | `Math_Prime_Util.Big.Modular.Mulsubmod` | `bigint_modhelpers.tsv`, `int.tsv`, `modular.tsv` |
| `mult_digital_root` | `Math_Prime_Util.Digit_Operations.Mult_Digital_Root` | `Math_Prime_Util.Digit_Operations.Bigints.Mult_Digital_Root` | `bigint_digits.tsv`, `digits.tsv` |
| `multifactorial` | `Math_Prime_Util.Combinat.Multifactorial` | `Math_Prime_Util.Big.Combinat.Multifactorial` | `bigint_combinat.tsv`, `combinat.tsv` |
| `negint` | `Math_Prime_Util.Digit_Operations.Negint` | `Math_Prime_Util.Digit_Operations.Bigints.Negint` | `digits.tsv` |
| `negmod` | `Math_Prime_Util.Int.Negmod` | `Math_Prime_Util.Big.Modular.Negmod` | `bigint_modhelpers.tsv`, `int.tsv`, `modular.tsv` |
| `next_calkin_wilf` | `Math_Prime_Util.Rational.Next_Calkin_Wilf` | `Math_Prime_Util.Big.Rational.Next_Calkin_Wilf` | `bigint_rational.tsv`, `rational.tsv` |
| `next_chen_prime` | `Math_Prime_Util.Families.Next_Chen_Prime` | `Math_Prime_Util.Big.Families.Next_Chen_Prime` | `bigint_families.tsv`, `families.tsv` |
| `next_farey` | `Math_Prime_Util.Rational.Next_Farey` | `Math_Prime_Util.Big.Rational.Next_Farey` | `bigint_rational.tsv`, `rational.tsv` |
| `next_perfect_power` | `Math_Prime_Util.Powers.Next_Perfect_Power` | `Math_Prime_Util.Big.Families.Next_Perfect_Power` | `bigint_families.tsv`, `families.tsv` |
| `next_prime` | `Math_Prime_Util.Sieve.Next_Prime` | `Math_Prime_Util.Big.Primality.Next_Prime` | `bigint_primality.tsv`, `sieve.tsv` |
| `next_prime_power` | `Math_Prime_Util.Powers.Next_Prime_Power` | `Math_Prime_Util.Big.Families.Next_Prime_Power` | `bigint_families.tsv`, `families.tsv` |
| `next_stern_brocot` | `Math_Prime_Util.Rational.Next_Stern_Brocot` | `Math_Prime_Util.Big.Rational.Next_Stern_Brocot` | `bigint_rational.tsv`, `rational.tsv` |
| `nth_almost_prime` | `Math_Prime_Util.Families.Nth_Almost_Prime` | `Math_Prime_Util.Big.Family_Nth.Nth_Almost_Prime` | `bigint_family_nth.tsv`, `families.tsv` |
| `nth_almost_prime_approx` | `Math_Prime_Util.Families.Nth_Almost_Prime_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Almost_Prime_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_almost_prime_lower` | `Math_Prime_Util.Families.Nth_Almost_Prime_Lower` | `Math_Prime_Util.Big.Family_Bounds.Nth_Almost_Prime_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_almost_prime_upper` | `Math_Prime_Util.Families.Nth_Almost_Prime_Upper` | `Math_Prime_Util.Big.Family_Bounds.Nth_Almost_Prime_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_calkin_wilf` | `Math_Prime_Util.Rational.Nth_Calkin_Wilf` | `Math_Prime_Util.Big.Rational.Nth_Calkin_Wilf` | `bigint_rational.tsv`, `rational.tsv` |
| `nth_lucky` | `Math_Prime_Util.Families.Nth_Lucky` | reason: Native_Only | `families.tsv` |
| `nth_lucky_approx` | `Math_Prime_Util.Families.Nth_Lucky_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Lucky_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_lucky_lower` | `Math_Prime_Util.Families.Nth_Lucky_Lower` | `Math_Prime_Util.Big.Family_Bounds.Nth_Lucky_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_lucky_upper` | `Math_Prime_Util.Families.Nth_Lucky_Upper` | `Math_Prime_Util.Big.Family_Bounds.Nth_Lucky_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_omega_prime` | `Math_Prime_Util.Families.Nth_Omega_Prime` | `Math_Prime_Util.Big.Family_Nth.Nth_Omega_Prime` | `bigint_family_nth.tsv`, `families.tsv` |
| `nth_perfect_power` | `Math_Prime_Util.Powers.Nth_Perfect_Power` | `Math_Prime_Util.Big.Family_Counts.Nth_Perfect_Power` | `bigint_family_counts.tsv`, `families.tsv` |
| `nth_perfect_power_approx` | `Math_Prime_Util.Powers.Nth_Perfect_Power_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Perfect_Power_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_perfect_power_lower` | `Math_Prime_Util.Powers.Nth_Perfect_Power_Lower` | `Math_Prime_Util.Big.Family_Bounds.Nth_Perfect_Power_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_perfect_power_upper` | `Math_Prime_Util.Powers.Nth_Perfect_Power_Upper` | `Math_Prime_Util.Big.Family_Bounds.Nth_Perfect_Power_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_powerfree` | `Math_Prime_Util.Families.Nth_Powerfree` | `Math_Prime_Util.Big.Family_Counts.Nth_Powerfree` | `bigint_family_counts.tsv`, `families.tsv` |
| `nth_powerful` | `Math_Prime_Util.Families.Nth_Powerful` | `Math_Prime_Util.Big.Family_Nth.Nth_Powerful` | `bigint_family_nth.tsv`, `families.tsv` |
| `nth_prime` | `Math_Prime_Util.Count.Nth_Prime` | `Math_Prime_Util.Big.Counts.Nth_Prime` | `bigint_counts.tsv`, `count.tsv` |
| `nth_prime_approx` | `Math_Prime_Util.Count.Nth_Prime_Approx` | `Math_Prime_Util.Big.Counts.Nth_Prime_Approx` | `bigint_counts.tsv`, `count.tsv`, `real.tsv` |
| `nth_prime_lower` | `Math_Prime_Util.Count.Nth_Prime_Lower` | `Math_Prime_Util.Big.Counts.Nth_Prime_Lower` | `bigint_counts.tsv`, `count.tsv` |
| `nth_prime_power` | `Math_Prime_Util.Powers.Nth_Prime_Power` | reason: Native_Only | `families.tsv` |
| `nth_prime_power_approx` | `Math_Prime_Util.Powers.Nth_Prime_Power_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Prime_Power_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_prime_power_lower` | `Math_Prime_Util.Powers.Nth_Prime_Power_Lower` | `Math_Prime_Util.Big.Family_Bounds.Nth_Prime_Power_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_prime_power_upper` | `Math_Prime_Util.Powers.Nth_Prime_Power_Upper` | `Math_Prime_Util.Big.Family_Bounds.Nth_Prime_Power_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_prime_upper` | `Math_Prime_Util.Count.Nth_Prime_Upper` | `Math_Prime_Util.Big.Counts.Nth_Prime_Upper` | `bigint_counts.tsv`, `count.tsv` |
| `nth_ramanujan_prime` | `Math_Prime_Util.Families.Nth_Ramanujan_Prime` | reason: Native_Only | `families.tsv`, `native_top_lucky.tsv` |
| `nth_ramanujan_prime_approx` | `Math_Prime_Util.Families.Nth_Ramanujan_Prime_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Ramanujan_Prime_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_ramanujan_prime_lower` | `Math_Prime_Util.Families.Nth_Ramanujan_Prime_Lower` | `Math_Prime_Util.Big.Family_Bounds.Nth_Ramanujan_Prime_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_ramanujan_prime_upper` | `Math_Prime_Util.Families.Nth_Ramanujan_Prime_Upper` | `Math_Prime_Util.Big.Family_Bounds.Nth_Ramanujan_Prime_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_semiprime` | `Math_Prime_Util.Families.Nth_Semiprime` | reason: Native_Only | `families.tsv` |
| `nth_semiprime_approx` | `Math_Prime_Util.Families.Nth_Semiprime_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Semiprime_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `nth_stern_brocot` | `Math_Prime_Util.Rational.Nth_Stern_Brocot` | `Math_Prime_Util.Big.Rational.Nth_Stern_Brocot` | `bigint_rational.tsv`, `rational.tsv` |
| `nth_stern_diatomic` | `Math_Prime_Util.Rational.Nth_Stern_Diatomic` | `Math_Prime_Util.Big.Rational.Nth_Stern_Diatomic` | `bigint_rational.tsv`, `rational.tsv` |
| `nth_twin_prime` | `Math_Prime_Util.Families.Nth_Twin_Prime` | reason: Native_Only | `families.tsv`, `native_top_lucky.tsv` |
| `nth_twin_prime_approx` | `Math_Prime_Util.Families.Nth_Twin_Prime_Approx` | `Math_Prime_Util.Big.Family_Bounds.Nth_Twin_Prime_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `numtoperm` | `Math_Prime_Util.Combinat.Numtoperm` | `Math_Prime_Util.Big.Combinat.Numtoperm` | `bigint_combinat.tsv`, `combinat.tsv` |
| `omega_prime_count` | `Math_Prime_Util.Families.Omega_Prime_Count` | `Math_Prime_Util.Big.Family_Counts.Omega_Prime_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `omega_primes` | `Math_Prime_Util.Families.Omega_Primes` | `Math_Prime_Util.Big.Families.Omega_Primes` | `bigint_families.tsv`, `families.tsv` |
| `partitions` | `Math_Prime_Util.Combinat.Partitions` | `Math_Prime_Util.Big.Combinat.Partitions` | `bigint_combinat.tsv`, `combinat.tsv` |
| `partitionsq` | `Math_Prime_Util.Combinat.Partitionsq` | `Math_Prime_Util.Big.Combinat.Partitionsq` | `bigint_combinat.tsv`, `combinat.tsv` |
| `pbrent_factor` | `Math_Prime_Util.Factor.Pbrent_Factor` | `Math_Prime_Util.Big.Factor.Pbrent_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `perfect_power_count` | `Math_Prime_Util.Powers.Perfect_Power_Count` | `Math_Prime_Util.Big.Family_Counts.Perfect_Power_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `perfect_power_count_approx` | `Math_Prime_Util.Powers.Perfect_Power_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Perfect_Power_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `perfect_power_count_lower` | `Math_Prime_Util.Powers.Perfect_Power_Count_Lower` | `Math_Prime_Util.Big.Family_Bounds.Perfect_Power_Count_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `perfect_power_count_upper` | `Math_Prime_Util.Powers.Perfect_Power_Count_Upper` | `Math_Prime_Util.Big.Family_Bounds.Perfect_Power_Count_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `permtonum` | `Math_Prime_Util.Combinat.Permtonum` | `Math_Prime_Util.Big.Combinat.Permtonum` | `bigint_combinat.tsv`, `combinat.tsv` |
| `Pi` | `Math_Prime_Util.Real.Pi` | reason: Real_Result | `real.tsv` |
| `pisano_period` | `Math_Prime_Util.Modular.Pisano_Period` | `Math_Prime_Util.Big.Modular.Pisano_Period` | `bigint_modhelpers.tsv`, `modular.tsv` |
| `pminus1_factor` | `Math_Prime_Util.Factor.Pminus1_Factor` | `Math_Prime_Util.Big.Factor.Pminus1_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `pn_primorial` | `Math_Prime_Util.Combinat.Pn_Primorial` | `Math_Prime_Util.Big.Sequences.Pn_Primorial` | `bigint_sequences.tsv`, `combinat.tsv` |
| `powerfree_count` | `Math_Prime_Util.Families.Powerfree_Count` | `Math_Prime_Util.Big.Family_Counts.Powerfree_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `powerfree_part` | `Math_Prime_Util.Families.Powerfree_Part` | `Math_Prime_Util.Big.Functions.Powerfree_Part` | `bigint_functions.tsv`, `factor.tsv`, `families.tsv` |
| `powerfree_part_sum` | `Math_Prime_Util.Families.Powerfree_Part_Sum` | `Math_Prime_Util.Big.Family_Counts.Powerfree_Part_Sum` | `bigint_family_counts.tsv`, `families.tsv` |
| `powerfree_sum` | `Math_Prime_Util.Families.Powerfree_Sum` | `Math_Prime_Util.Big.Family_Counts.Powerfree_Sum` | `bigint_family_counts.tsv`, `families.tsv` |
| `powerful_count` | `Math_Prime_Util.Families.Powerful_Count` | `Math_Prime_Util.Big.Family_Counts.Powerful_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `powerful_numbers` | `Math_Prime_Util.Families.Powerful_Numbers` | `Math_Prime_Util.Big.Family_Nth.Powerful_Numbers` | `bigint_family_nth.tsv`, `families.tsv` |
| `powersum` | `Math_Prime_Util.Combinat.Powersum` | `Math_Prime_Util.Big.Sequences.Powersum` | `bigint_sequences.tsv`, `combinat.tsv` |
| `powint` | `Math_Prime_Util.Int.Powint` | `Math_Prime_Util.Big.Arith.Powint` | `digits.tsv`, `int.tsv` |
| `powmod` | `Math_Prime_Util.Int.Wide.Powmod` | `Math_Prime_Util.Big.Arith.Powmod` | `bigint_arith.tsv`, `int.tsv`, `modular.tsv` |
| `pplus1_factor` | `Math_Prime_Util.Factor.Pplus1_Factor` | `Math_Prime_Util.Big.Factor.Pplus1_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `prev_perfect_power` | `Math_Prime_Util.Powers.Prev_Perfect_Power` | `Math_Prime_Util.Big.Families.Prev_Perfect_Power` | `bigint_families.tsv`, `families.tsv` |
| `prev_prime` | `Math_Prime_Util.Sieve.Prev_Prime` | `Math_Prime_Util.Big.Primality.Prev_Prime` | `bigint_primality.tsv`, `sieve.tsv` |
| `prev_prime_power` | `Math_Prime_Util.Powers.Prev_Prime_Power` | `Math_Prime_Util.Big.Families.Prev_Prime_Power` | `bigint_families.tsv`, `families.tsv` |
| `prho_factor` | `Math_Prime_Util.Factor.Prho_Factor` | `Math_Prime_Util.Big.Factor.Prho_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `prime_bigomega` | `Math_Prime_Util.Factor.Prime_Bigomega` | `Math_Prime_Util.Big.Factor.Prime_Bigomega` | `bigint_factor.tsv`, `factor.tsv` |
| `prime_certificate` | `Math_Prime_Util.Proving.Prime_Certificate` | `Math_Prime_Util.Big.Proving.Prime_Certificate` | `bigint_proving.tsv` |
| `prime_count` | `Math_Prime_Util.Count.Prime_Count` | `Math_Prime_Util.Big.Family_Counts.Prime_Count` | `bigint_family_counts.tsv`, `count.tsv` |
| `prime_count_approx` | `Math_Prime_Util.Count.Prime_Count_Approx` | `Math_Prime_Util.Big.Counts.Prime_Count_Approx` | `bigint_counts.tsv`, `count.tsv`, `real.tsv` |
| `prime_count_lower` | `Math_Prime_Util.Count.Prime_Count_Lower` | `Math_Prime_Util.Big.Counts.Prime_Count_Lower` | `bigint_counts.tsv`, `count.tsv` |
| `prime_count_upper` | `Math_Prime_Util.Count.Prime_Count_Upper` | `Math_Prime_Util.Big.Counts.Prime_Count_Upper` | `bigint_counts.tsv`, `count.tsv` |
| `prime_get_config` | `Math_Prime_Util.Config.Prime_Get_Config` | reason: Configuration | none |
| `prime_iterator` | `Math_Prime_Util.Iter.Prime_Iterator` | `Math_Prime_Util.Big.Iter.Prime_Iterator` | `iter.tsv` |
| `prime_iterator_object` | `Math_Prime_Util.Iter.Prime_Iterator_Object` | `Math_Prime_Util.Big.Iter.Prime_Iterator_Object` | `iter.tsv` |
| `prime_memfree` | `Math_Prime_Util.Sieve.Prime_Memfree` | reason: Configuration | none |
| `prime_omega` | `Math_Prime_Util.Factor.Prime_Omega` | `Math_Prime_Util.Big.Factor.Prime_Omega` | `bigint_factor.tsv`, `factor.tsv` |
| `prime_power_count` | `Math_Prime_Util.Powers.Prime_Power_Count` | `Math_Prime_Util.Big.Family_Counts.Prime_Power_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `prime_power_count_approx` | `Math_Prime_Util.Powers.Prime_Power_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Prime_Power_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `prime_power_count_lower` | `Math_Prime_Util.Powers.Prime_Power_Count_Lower` | `Math_Prime_Util.Big.Family_Bounds.Prime_Power_Count_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `prime_power_count_upper` | `Math_Prime_Util.Powers.Prime_Power_Count_Upper` | `Math_Prime_Util.Big.Family_Bounds.Prime_Power_Count_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `prime_powers` | `Math_Prime_Util.Powers.Prime_Powers` | `Math_Prime_Util.Big.Families.Prime_Powers` | `bigint_families.tsv`, `families.tsv` |
| `prime_precalc` | `Math_Prime_Util.Sieve.Prime_Precalc` | reason: Configuration | none |
| `prime_set_config` | `Math_Prime_Util.Config.Prime_Set_Config` | reason: Configuration | none |
| `prime_signature` | `Math_Prime_Util.Factor.Prime_Signature` | `Math_Prime_Util.Big.Functions.Prime_Signature` | `bigint_functions.tsv`, `factor.tsv` |
| `primes` | `Math_Prime_Util.Sieve.Primes` | `Math_Prime_Util.Big.Families.Primes` | `bigint_families.tsv`, `sieve.tsv` |
| `primorial` | `Math_Prime_Util.Combinat.Primorial` | `Math_Prime_Util.Big.Sequences.Primorial` | `bigint_sequences.tsv`, `combinat.tsv` |
| `print_primes` | `Math_Prime_Util.Iter.Print_Primes` | `Math_Prime_Util.Big.Families.Print_Primes` | `bigint_families.tsv` |
| `qnr` | `Math_Prime_Util.Modular.Qnr` | `Math_Prime_Util.Big.Modular.Qnr` | `arith.tsv`, `bigint_modhelpers.tsv` |
| `ramanujan_prime_count` | `Math_Prime_Util.Families.Ramanujan_Prime_Count` | reason: Native_Only | `families.tsv` |
| `ramanujan_prime_count_approx` | `Math_Prime_Util.Families.Ramanujan_Prime_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Ramanujan_Prime_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `ramanujan_prime_count_lower` | `Math_Prime_Util.Families.Ramanujan_Prime_Count_Lower` | `Math_Prime_Util.Big.Family_Bounds.Ramanujan_Prime_Count_Lower` | `bigint_family_bounds.tsv`, `families.tsv` |
| `ramanujan_prime_count_upper` | `Math_Prime_Util.Families.Ramanujan_Prime_Count_Upper` | `Math_Prime_Util.Big.Family_Bounds.Ramanujan_Prime_Count_Upper` | `bigint_family_bounds.tsv`, `families.tsv` |
| `ramanujan_primes` | `Math_Prime_Util.Families.Ramanujan_Primes` | reason: Native_Only | `families.tsv` |
| `ramanujan_sum` | `Math_Prime_Util.Arith.Totients.Ramanujan_Sum` | `Math_Prime_Util.Big.Functions.Ramanujan_Sum` | `arith.tsv`, `bigint_functions.tsv` |
| `ramanujan_tau` | `Math_Prime_Util.Arith.Totients.Ramanujan_Tau` | `Math_Prime_Util.Big.Combinat.Ramanujan_Tau` | `arith.tsv`, `bigint_combinat.tsv` |
| `rand` | `Math_Prime_Util.Random.Rand` | reason: Real_Result | `random.tsv` |
| `random_bytes` | `Math_Prime_Util.Random.Random_Bytes` | reason: Native_Range | `random.tsv` |
| `random_factored_integer` | `Math_Prime_Util.Random_Primes.Random_Factored_Integer` | `Math_Prime_Util.Big.Random.Random_Factored_Integer` | `bigint_random.tsv`, `random.tsv` |
| `random_maurer_prime` | `Math_Prime_Util.Random_Primes.Random_Maurer_Prime` | `Math_Prime_Util.Big.Random.Random_Maurer_Prime` | `bigint_random_proven.tsv` |
| `random_maurer_prime_with_cert` | `Math_Prime_Util.Random_Primes.Random_Maurer_Prime_With_Cert` | `Math_Prime_Util.Big.Random.Random_Maurer_Prime_With_Cert` | `bigint_random_proven.tsv` |
| `random_nbit_prime` | `Math_Prime_Util.Random_Primes.Random_Nbit_Prime` | `Math_Prime_Util.Big.Random.Random_Nbit_Prime` | `bigint_random.tsv`, `random.tsv` |
| `random_ndigit_prime` | `Math_Prime_Util.Random_Primes.Random_Ndigit_Prime` | `Math_Prime_Util.Big.Random.Random_Ndigit_Prime` | `bigint_random.tsv`, `random.tsv` |
| `random_prime` | `Math_Prime_Util.Random_Primes.Random_Prime` | `Math_Prime_Util.Big.Random.Random_Prime` | `bigint_random.tsv`, `random.tsv` |
| `random_proven_prime` | `Math_Prime_Util.Random_Primes.Random_Proven_Prime` | `Math_Prime_Util.Big.Random.Random_Proven_Prime` | `bigint_random_proven.tsv` |
| `random_proven_prime_with_cert` | `Math_Prime_Util.Random_Primes.Random_Proven_Prime_With_Cert` | `Math_Prime_Util.Big.Random.Random_Proven_Prime_With_Cert` | `bigint_random_proven.tsv` |
| `random_safe_prime` | `Math_Prime_Util.Random_Primes.Random_Safe_Prime` | `Math_Prime_Util.Big.Random.Random_Safe_Prime` | `bigint_random.tsv`, `random.tsv` |
| `random_semiprime` | `Math_Prime_Util.Random_Primes.Random_Semiprime` | `Math_Prime_Util.Big.Random.Random_Semiprime` | `bigint_random.tsv`, `random.tsv` |
| `random_shawe_taylor_prime` | `Math_Prime_Util.Random_Primes.Random_Shawe_Taylor_Prime` | `Math_Prime_Util.Big.Random.Random_Shawe_Taylor_Prime` | `bigint_random_proven.tsv` |
| `random_shawe_taylor_prime_with_cert` | `Math_Prime_Util.Random_Primes.Random_Shawe_Taylor_Prime_With_Cert` | `Math_Prime_Util.Big.Random.Random_Shawe_Taylor_Prime_With_Cert` | `bigint_random_proven.tsv` |
| `random_strong_prime` | `Math_Prime_Util.Random_Primes.Random_Strong_Prime` | `Math_Prime_Util.Big.Random.Random_Strong_Prime` | `bigint_random.tsv`, `random.tsv` |
| `random_unrestricted_semiprime` | `Math_Prime_Util.Random_Primes.Random_Unrestricted_Semiprime` | `Math_Prime_Util.Big.Random.Random_Unrestricted_Semiprime` | `bigint_random.tsv`, `random.tsv` |
| `randperm` | `Math_Prime_Util.Random_Primes.Randperm` | reason: Collection_Index | `random.tsv` |
| `rashiftint` | `Math_Prime_Util.Digit_Operations.Rashiftint` | `Math_Prime_Util.Digit_Operations.Bigints.Rashiftint` | `digits.tsv` |
| `remove_factors` | `Math_Prime_Util.Int.Remove_Factors` | `Math_Prime_Util.Big.Functions.Remove_Factors` | `arith.tsv`, `bigint_functions.tsv` |
| `remove_factors_exp` | `Math_Prime_Util.Int.Remove_Factors_Exp` | `Math_Prime_Util.Big.Functions.Remove_Factors_Exp` | `arith.tsv`, `bigint_functions.tsv` |
| `reverse_digits` | `Math_Prime_Util.Digit_Operations.Reverse_Digits` | `Math_Prime_Util.Digit_Operations.Bigints.Reverse_Digits` | `bigint_digits.tsv`, `digits.tsv` |
| `RiemannR` | `Math_Prime_Util.Real.Riemannr` | reason: Real_Result | `real.tsv` |
| `RiemannZeta` | `Math_Prime_Util.Real.Riemannzeta` | reason: Real_Result | `real.tsv` |
| `rising_factorial` | `Math_Prime_Util.Combinat.Rising_Factorial` | `Math_Prime_Util.Big.Combinat.Rising_Factorial` | `bigint_combinat.tsv`, `combinat.tsv` |
| `rootint` | `Math_Prime_Util.Int.Rootint` | `Math_Prime_Util.Big.Arith.Rootint` | `bigint_arith.tsv`, `int.tsv` |
| `rootmod` | `Math_Prime_Util.Modular.Rootmod` | `Math_Prime_Util.Big.Modular.Rootmod` | `bigint_modular.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `rough_count` | `Math_Prime_Util.Factor.Classes.Rough_Count` | `Math_Prime_Util.Big.Family_Counts.Rough_Count` | `bigint_family_counts.tsv`, `factor.tsv` |
| `rshiftint` | `Math_Prime_Util.Digit_Operations.Rshiftint` | `Math_Prime_Util.Digit_Operations.Bigints.Rshiftint` | `digits.tsv` |
| `semi_primes` | `Math_Prime_Util.Families.Semi_Primes` | `Math_Prime_Util.Big.Families.Semi_Primes` | `bigint_families.tsv`, `families.tsv` |
| `semiprime_count` | `Math_Prime_Util.Families.Semiprime_Count` | `Math_Prime_Util.Big.Family_Counts.Semiprime_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `semiprime_count_approx` | `Math_Prime_Util.Families.Semiprime_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Semiprime_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `set_is_disjoint` | `Math_Prime_Util.Vec.Set_Is_Disjoint` | `Math_Prime_Util.Vec.Set_Is_Disjoint` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_equal` | `Math_Prime_Util.Vec.Set_Is_Equal` | `Math_Prime_Util.Vec.Set_Is_Equal` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_proper_intersection` | `Math_Prime_Util.Vec.Set_Is_Proper_Intersection` | `Math_Prime_Util.Vec.Set_Is_Proper_Intersection` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_proper_subset` | `Math_Prime_Util.Vec.Set_Is_Proper_Subset` | `Math_Prime_Util.Vec.Set_Is_Proper_Subset` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_proper_superset` | `Math_Prime_Util.Vec.Set_Is_Proper_Superset` | `Math_Prime_Util.Vec.Set_Is_Proper_Superset` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_subset` | `Math_Prime_Util.Vec.Set_Is_Subset` | `Math_Prime_Util.Vec.Set_Is_Subset` | `bigint_sets.tsv`, `vec.tsv` |
| `set_is_superset` | `Math_Prime_Util.Vec.Set_Is_Superset` | `Math_Prime_Util.Vec.Set_Is_Superset` | `bigint_sets.tsv`, `vec.tsv` |
| `setbinop` | `Math_Prime_Util.Vec.Folds.Setbinop` | `Math_Prime_Util.Vec.Setbinop_Big` | `bigint_sets.tsv` |
| `setcontains` | `Math_Prime_Util.Vec.Setcontains` | `Math_Prime_Util.Vec.Setcontains` | `bigint_sets.tsv`, `vec.tsv` |
| `setcontainsany` | `Math_Prime_Util.Vec.Setcontainsany` | `Math_Prime_Util.Vec.Setcontainsany` | `bigint_sets.tsv`, `vec.tsv` |
| `setdelta` | `Math_Prime_Util.Vec.Setdelta` | `Math_Prime_Util.Vec.Setdelta` | `bigint_sets.tsv`, `vec.tsv` |
| `setinsert` | `Math_Prime_Util.Vec.Setinsert` | `Math_Prime_Util.Vec.Setinsert` | `bigint_sets.tsv`, `vec.tsv` |
| `setintersect` | `Math_Prime_Util.Vec.Setintersect` | `Math_Prime_Util.Vec.Setintersect` | `bigint_sets.tsv`, `vec.tsv` |
| `setinvert` | `Math_Prime_Util.Vec.Setinvert` | `Math_Prime_Util.Vec.Setinvert` | `bigint_sets.tsv`, `vec.tsv` |
| `setminus` | `Math_Prime_Util.Vec.Setminus` | `Math_Prime_Util.Vec.Setminus` | `bigint_sets.tsv`, `vec.tsv` |
| `setremove` | `Math_Prime_Util.Vec.Setremove` | `Math_Prime_Util.Vec.Setremove` | `bigint_sets.tsv`, `vec.tsv` |
| `setunion` | `Math_Prime_Util.Vec.Setunion` | `Math_Prime_Util.Vec.Setunion` | `bigint_sets.tsv`, `vec.tsv` |
| `shuffle` | `Math_Prime_Util.Random_Primes.Shuffle` | `Math_Prime_Util.Random_Primes.Shuffle` | `random.tsv` |
| `sieve_prime_cluster` | `Math_Prime_Util.Sieve.Sieve_Prime_Cluster` | `Math_Prime_Util.Big.Families.Sieve_Prime_Cluster` | `bigint_families.tsv`, `sieve.tsv` |
| `sieve_range` | `Math_Prime_Util.Sieve.Sieve_Range` | `Math_Prime_Util.Big.Families.Sieve_Range` | `bigint_families.tsv`, `sieve.tsv` |
| `signint` | `Math_Prime_Util.Digit_Operations.Signint` | `Math_Prime_Util.Digit_Operations.Bigints.Signint` | `digits.tsv` |
| `smooth_count` | `Math_Prime_Util.Factor.Classes.Smooth_Count` | `Math_Prime_Util.Big.Family_Counts.Smooth_Count` | `bigint_family_counts.tsv`, `factor.tsv` |
| `sopf` | `Math_Prime_Util.Arith.Sopf` | `Math_Prime_Util.Big.Functions.Sopf` | `arith.tsv`, `bigint_functions.tsv` |
| `sopfr` | `Math_Prime_Util.Arith.Sopfr` | `Math_Prime_Util.Big.Functions.Sopfr` | `arith.tsv`, `bigint_functions.tsv` |
| `sqrtint` | `Math_Prime_Util.Int.Wide.Sqrtint` | `Math_Prime_Util.Big.Arith.Sqrtint` | `bigint_arith.tsv`, `int.tsv` |
| `sqrtmod` | `Math_Prime_Util.Modular.Sqrtmod` | `Math_Prime_Util.Big.Modular.Sqrtmod` | `bigint_modular.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `squarefree_kernel` | `Math_Prime_Util.Families.Squarefree_Kernel` | `Math_Prime_Util.Big.Functions.Squarefree_Kernel` | `bigint_functions.tsv`, `factor.tsv`, `families.tsv` |
| `squfof_factor` | `Math_Prime_Util.Factor.Squfof_Factor` | `Math_Prime_Util.Big.Factor.Squfof_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `srand` | `Math_Prime_Util.Random.Srand` | reason: Native_Range | none |
| `stern_brocot_n` | `Math_Prime_Util.Rational.Stern_Brocot_N` | `Math_Prime_Util.Big.Rational.Stern_Brocot_N` | `bigint_rational.tsv`, `rational.tsv` |
| `stirling` | `Math_Prime_Util.Combinat.Stirling` | `Math_Prime_Util.Big.Combinat.Stirling` | `bigint_combinat.tsv`, `combinat.tsv` |
| `sub1int` | `Math_Prime_Util.Digit_Operations.Sub1int` | `Math_Prime_Util.Digit_Operations.Bigints.Sub1int` | `digits.tsv` |
| `subfactorial` | `Math_Prime_Util.Combinat.Subfactorial` | `Math_Prime_Util.Big.Combinat.Subfactorial` | `bigint_combinat.tsv`, `combinat.tsv` |
| `subint` | `Math_Prime_Util.Digit_Operations.Subint` | `Math_Prime_Util.Digit_Operations.Bigints.Subint` | `digits.tsv` |
| `submod` | `Math_Prime_Util.Int.Wide.Submod` | `Math_Prime_Util.Big.Modular.Submod` | `bigint_modhelpers.tsv`, `int.tsv`, `modular.tsv` |
| `sum_primes` | `Math_Prime_Util.Count.Sum_Primes` | `Math_Prime_Util.Big.Family_Counts.Sum_Primes` | `bigint_family_counts.tsv`, `count.tsv`, `sieve.tsv` |
| `sumdigits` | `Math_Prime_Util.Digit_Operations.Sumdigits` | `Math_Prime_Util.Digit_Operations.Bigints.Sumdigits` | `digits.tsv` |
| `sumliouville` | `Math_Prime_Util.Arith.Totients.Sumliouville` | `Math_Prime_Util.Big.Family_Counts.Sumliouville` | `arith.tsv`, `bigint_family_counts.tsv` |
| `sumpowerful` | `Math_Prime_Util.Families.Sumpowerful` | `Math_Prime_Util.Big.Family_Counts.Sumpowerful` | `bigint_family_counts.tsv`, `families.tsv` |
| `sumset` | `Math_Prime_Util.Vec.Sumset` | `Math_Prime_Util.Vec.Sumset` | `bigint_sets.tsv`, `vec.tsv` |
| `sumtotient` | `Math_Prime_Util.Arith.Totients.Sumtotient` | `Math_Prime_Util.Big.Family_Counts.Sumtotient` | `arith.tsv`, `bigint_family_counts.tsv` |
| `tdivrem` | `Math_Prime_Util.Digit_Operations.Tdivrem` | `Math_Prime_Util.Digit_Operations.Bigints.Tdivrem` | `digits.tsv` |
| `todigits` | `Math_Prime_Util.Digit_Operations.Todigits` | `Math_Prime_Util.Digit_Operations.Bigints.Todigits` | `bigint_digits.tsv`, `digits.tsv` |
| `todigitstring` | `Math_Prime_Util.Digit_Operations.Todigitstring` | `Math_Prime_Util.Digit_Operations.Bigints.Todigitstring` | `bigint_digits.tsv`, `digits.tsv` |
| `toint` | `Math_Prime_Util.Digit_Operations.Toint` | `Math_Prime_Util.Digit_Operations.Bigints.Toint` | `bigint_digits.tsv`, `digits.tsv` |
| `toset` | `Math_Prime_Util.Vec.Toset` | `Math_Prime_Util.Vec.Toset` | `bigint_sets.tsv`, `vec.tsv` |
| `tozeckendorf` | `Math_Prime_Util.Digit_Operations.Tozeckendorf` | `Math_Prime_Util.Digit_Operations.Bigints.Tozeckendorf` | `bigint_digits.tsv`, `digits.tsv` |
| `trial_factor` | `Math_Prime_Util.Factor.Trial_Factor` | `Math_Prime_Util.Big.Factor.Trial_Factor` | `bigint_factor.tsv`, `factor.tsv` |
| `twin_prime_count` | `Math_Prime_Util.Families.Twin_Prime_Count` | `Math_Prime_Util.Big.Family_Counts.Twin_Prime_Count` | `bigint_family_counts.tsv`, `families.tsv` |
| `twin_prime_count_approx` | `Math_Prime_Util.Families.Twin_Prime_Count_Approx` | `Math_Prime_Util.Big.Family_Bounds.Twin_Prime_Count_Approx` | `bigint_family_bounds.tsv`, `families.tsv` |
| `twin_primes` | `Math_Prime_Util.Families.Twin_Primes` | `Math_Prime_Util.Big.Families.Twin_Primes` | `bigint_families.tsv`, `families.tsv` |
| `urandomb` | `Math_Prime_Util.Random.Urandomb` | `Math_Prime_Util.Big.Random.Urandomb` | `bigint_random.tsv`, `random.tsv` |
| `urandomm` | `Math_Prime_Util.Random.Urandomm` | `Math_Prime_Util.Big.Random.Urandomm` | `bigint_random.tsv`, `random.tsv` |
| `urandomr` | `Math_Prime_Util.Random.Urandomr` | `Math_Prime_Util.Big.Random.Urandomr` | `bigint_random.tsv`, `random.tsv` |
| `valuation` | `Math_Prime_Util.Int.Valuation` | `Math_Prime_Util.Big.Arith.Valuation` | `arith.tsv`, `bigint_arith.tsv` |
| `vecall` | `Math_Prime_Util.Vec.Vecall` | `Math_Prime_Util.Vec.Vecall` | none |
| `vecany` | `Math_Prime_Util.Vec.Vecany` | `Math_Prime_Util.Vec.Vecany` | none |
| `vecequal` | `Math_Prime_Util.Vec.Vecequal` | `Math_Prime_Util.Vec.Vecequal` | `vec.tsv` |
| `vecextract` | `Math_Prime_Util.Vec.Vecextract` | `Math_Prime_Util.Vec.Vecextract` | `vec.tsv` |
| `vecfirst` | `Math_Prime_Util.Vec.Vecfirst` | `Math_Prime_Util.Vec.Vecfirst` | none |
| `vecfirstidx` | `Math_Prime_Util.Vec.Vecfirstidx` | `Math_Prime_Util.Vec.Vecfirstidx` | none |
| `vecfreq` | `Math_Prime_Util.Vec.Vecfreq` | `Math_Prime_Util.Vec.Vecfreq` | `bigint_sets.tsv`, `vec.tsv` |
| `vecmax` | `Math_Prime_Util.Vec.Vecmax` | `Math_Prime_Util.Vec.Vecmax` | `bigint_sets.tsv`, `vec.tsv` |
| `vecmex` | `Math_Prime_Util.Vec.Vecmex` | `Math_Prime_Util.Vec.Vecmex` | `bigint_sets.tsv`, `vec.tsv` |
| `vecmin` | `Math_Prime_Util.Vec.Vecmin` | `Math_Prime_Util.Vec.Vecmin` | `bigint_sets.tsv`, `vec.tsv` |
| `vecnone` | `Math_Prime_Util.Vec.Vecnone` | `Math_Prime_Util.Vec.Vecnone` | none |
| `vecnotall` | `Math_Prime_Util.Vec.Vecnotall` | `Math_Prime_Util.Vec.Vecnotall` | none |
| `vecpairwise` | `Math_Prime_Util.Vec.Folds.Vecpairwise` | `Math_Prime_Util.Vec.Folds.Vecpairwise` | none |
| `vecpmex` | `Math_Prime_Util.Vec.Vecpmex` | `Math_Prime_Util.Vec.Vecpmex` | `bigint_sets.tsv`, `vec.tsv` |
| `vecprefixsum` | `Math_Prime_Util.Vec.Vecprefixsum` | `Math_Prime_Util.Vec.Vecprefixsum` | `bigint_sequences.tsv`, `vec.tsv` |
| `vecprod` | `Math_Prime_Util.Vec.Vecprod` | `Math_Prime_Util.Vec.Vecprod` | `bigint_sequences.tsv`, `vec.tsv` |
| `vecreduce` | `Math_Prime_Util.Vec.Folds.Vecreduce` | `Math_Prime_Util.Vec.Folds.Vecreduce` | none |
| `vecrsort` | `Math_Prime_Util.Vec.Vecrsort` | `Math_Prime_Util.Vec.Vecrsort` | `bigint_sets.tsv`, `vec.tsv` |
| `vecrsorti` | `Math_Prime_Util.Vec.Vecrsorti` | `Math_Prime_Util.Vec.Vecrsorti` | `bigint_sets.tsv`, `vec.tsv` |
| `vecsample` | `Math_Prime_Util.Random_Primes.Vecsample` | `Math_Prime_Util.Random_Primes.Vecsample` | `random.tsv` |
| `vecsingleton` | `Math_Prime_Util.Vec.Vecsingleton` | `Math_Prime_Util.Vec.Vecsingleton` | `bigint_sets.tsv`, `vec.tsv` |
| `vecslide` | `Math_Prime_Util.Vec.Folds.Vecslide` | `Math_Prime_Util.Vec.Folds.Vecslide` | none |
| `vecsort` | `Math_Prime_Util.Vec.Vecsort` | `Math_Prime_Util.Vec.Vecsort` | `bigint_sets.tsv`, `vec.tsv` |
| `vecsorti` | `Math_Prime_Util.Vec.Vecsorti` | `Math_Prime_Util.Vec.Vecsorti` | `bigint_sets.tsv`, `vec.tsv` |
| `vecsum` | `Math_Prime_Util.Vec.Vecsum` | `Math_Prime_Util.Vec.Vecsum` | `bigint_sequences.tsv`, `vec.tsv` |
| `vecuniq` | `Math_Prime_Util.Vec.Vecuniq` | `Math_Prime_Util.Vec.Vecuniq` | `bigint_sets.tsv`, `vec.tsv` |
| `vecwindow` | `Math_Prime_Util.Vec.Folds.Vecwindow` | `Math_Prime_Util.Vec.Folds.Vecwindow` | none |
| `verify_prime` | `Math_Prime_Util.Proving.Verify_Prime` | `Math_Prime_Util.Big.Proving.Verify_Prime` | `bigint_proving.tsv`, `proving_bls15_lucas.tsv`, `proving_factor_bounds.tsv` |
| `znlog` | `Math_Prime_Util.Modular.Znlog` | `Math_Prime_Util.Big.Modular.Znlog` | `bigint_modular.tsv`, `modular.tsv`, `modular_speed.tsv` |
| `znorder` | `Math_Prime_Util.Modular.Znorder` | `Math_Prime_Util.Big.Modular.Znorder` | `arith.tsv`, `bigint_modular.tsv`, `modular.tsv` |
| `znprimroot` | `Math_Prime_Util.Modular.Znprimroot` | `Math_Prime_Util.Big.Modular.Znprimroot` | `arith.tsv`, `bigint_modular.tsv` |
