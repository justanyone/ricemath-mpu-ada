# MPUADA-FULL-EXPORT-COVERAGE milestone audit

Audited on 2026-11-28 against base commit `1f149f86b7212c258c87d3ef350daf4be073780f`
(the checkout base before this documentation task).

The regenerated inventory contains **427 `[x]` rows, one `[-]` row, and zero open rows**.
No function remains open in this inventory. `is_higgs_prime` is not applicable
because it is absent from the Math::Prime::Util 0.75 exports.

The inventory matches all 403 names in the main `@EXPORT_OK` list and the 13 names
appended for explicit requests in `reference/mpu/lib/Math/Prime/Util.pm`. Its other
12 names are the 11 bit operations proposed in `reference/mpu/TODO` and
`is_higgs_prime`. There are 428 distinct names, without omissions or duplicates.

`python3 -I tools/status.py` produced these states; a second regeneration made no
change. The initial checkout checklist has 371 completed rows, 56 stale unticked
rows and one not-applicable row. Its original bytes were restored after verification:
the factory regenerates STATUS.md after merge, and this task must not commit it.

## Member merge evidence

Every supplied dependency head below is a verified ancestor of the audited base.
The packet labels these as merged heads; some are task commits and others are
merges within task branches. Where present, the separate first-parent integration
commit is recorded too. For two heads without a named first-parent integration,
ancestry proves inclusion; no separate integration commit is inferred.

| Member task | Packet merged head | Named base integration commit | Existing test unit |
| --- | --- | --- | --- |
| `MPUADA-BIT-POSITION-OPERATIONS` | `0a30c82efdd70a2cab054a1fefde559ab9d99700` | Included through ancestry | [compat_bit_positions.adb](../../tests/src/compat_bit_positions.adb) |
| `MPUADA-BITWISE-LOGIC-OPERATIONS` | `c6b8902fb29560b5bbed403377b47d79134ee974` | `0213e3896048f83661993278c169e56e5f719c88` | [compat_bits.adb](../../tests/src/compat_bits.adb) |
| `MPUADA-FACTOR-CLASS-PREDICATES-AND-SMOOTH-COUNTS` | `e285001aa87bd04de92cbc1984272cf2d81fac90` | `2df02f99cfe6d03ef0175c72c11e638df28466e6` | [compat_factor_classes.adb](../../tests/src/compat_factor_classes.adb) |
| `MPUADA-FACTOR-COUNTS-AND-PREDICATES` | `175a79c4715a02ec0fcb6e89b7aeb80226313a76` | Included through ancestry | [compat_factor.adb](../../tests/src/compat_factor.adb) |
| `MPUADA-INT-VALUATION-AND-FAMILY-PREDICATES` | `3120b211b645487ddd4a6099c261af0fe952469b` | `c356f7ccd21b350f24ce412a998d615924fcebe5` | [compat_int.adb](../../tests/src/compat_int.adb) |
| `MPUADA-ITER-COMBINATORIAL-AND-ITERATOR-OBJECT` | `895c1c0c4334c085563dfdd7076a47804ae7de83` | `35d85289f220852530312abbdb60d6f58aee4be3` | [compat_iter.adb](../../tests/src/compat_iter.adb) |
| `MPUADA-ITER-FILTERED-RANGES` | `db5574a5defd584715d0a7147cfcae6a09efca9e` | `da3227338959258094e89874dd068da86fa0f05e` | [compat_iter_ranges.adb](../../tests/src/compat_iter_ranges.adb) |
| `MPUADA-RANDOM-SELECTIONS-STRONG-PRIMES-AND-CERTS` | `b52ed033fbc178aa798607fd0eb13751bc69cfcd` | `75612bd0bfe8c9b08e49d391cf3631a436d2d115` | [compat_random_select.adb](../../tests/src/compat_random_select.adb) |
| `MPUADA-RAND-SRAND-AND-GENERATOR-OUTPUTS` | `6bcbad2a142a117bf4d0ee26105093e7881fde95` | `036a6756b6df1e23112f8a004cfd67bef9f36743` | [random_suite.adb](../../tests/src/random_suite.adb) |
| `MPUADA-RESIDUES-ORDERS-AND-CRT` | `c9367ccaaa5770b132e83aebf7d23859c334453b` | `27a5fd9201d16cf3deb8454da4f22372dc4fd70d` | [compat_modular.adb](../../tests/src/compat_modular.adb) |
| `MPUADA-STATUS-MD-RESTORE-FULL-FUNCTION-LIST` | `b9e3f53e9901b979dc77f6dc3d5c1436970a2d19` | `bfa9dc1e6eac939c864f2f733b2b3efc78d4a6ea` | [test_status.py](../../tools/test_status.py) |
| `MPUADA-TOTIENT-SUMS-AND-INVERSES` | `9e6de9914e189fcb400943511393a2d4267d50f8` | `9d443ef2fc14f7c7d87251235e662cb50e1eee4b` | [compat_totients.adb](../../tests/src/compat_totients.adb) |
| `MPUADA-VEC-BLOCK-PREDICATES` | `b35a57ec14bd1ccd4f733ae5474f6a47392edbb2` | `d5dd87639b96ba52b26825097758243021061c69` | [compat_vec.adb](../../tests/src/compat_vec.adb) |
| `MPUADA-VEC-FOLDS-WINDOWS-AND-SETBINOP` | `63538534dec4f118bbcd707049cb8a1593fa9bf8` | `5d421dc158fe4b2805d97448e977879fe077d419` | [compat_vec.adb](../../tests/src/compat_vec.adb) |

## Scope and validation

The function families named in the member titles are present in the generated
inventory. The Ada test units referenced above are registered in
`tests/src/all_suites.adb`; status validation has a separate Python test module.
The packet supplies member titles and heads, not their original detailed acceptance
criteria. This audit checks the supplied scopes and inventory; it does not claim
a separate review of unavailable criteria.

- Export-name comparison: 403 main plus 13 requested exports and exactly the 12 documented additions.
- All 14 supplied dependency heads are ancestors of the audited base.
- Status generator: 428 unique rows; 427 completed, one not applicable, none open; second run unchanged.
- `nice -n 10 python3 -I tools/test_status.py`: all five tests passed.
- `XDG_RUNTIME_DIR="$PWD/obj" TMPDIR="$PWD/obj" nice -n 10 tools/gate.sh`: passed
  development build, release build, test build and the complete registered Ada suite
  (`== gate: green`, exit 0). Workspace runtime and temporary directories avoid
  the sandbox restriction on Alire temporary files under `/run/user/1000`.

A generated tick proves the presence of an Ada spec declaration by name. It does
not independently establish behavioral compatibility, proof or coverage thresholds.

## Completed function rows: `[x]` (427)

All entries in both column pairs have state `[x]`.

| MPU name | Ada name | MPU name | Ada name |
| --- | --- | --- | --- |
| `absint` | `Absint` | `abundance` | `Abundance` |
| `add1int` | `Add1int` | `addint` | `Addint` |
| `addmod` | `Addmod` | `aliquot_sum` | `Aliquot_Sum` |
| `allrootmod` | `Allrootmod` | `allsqrtmod` | `Allsqrtmod` |
| `almost_prime_count` | `Almost_Prime_Count` | `almost_prime_count_approx` | `Almost_Prime_Count_Approx` |
| `almost_prime_count_lower` | `Almost_Prime_Count_Lower` | `almost_prime_count_upper` | `Almost_Prime_Count_Upper` |
| `almost_primes` | `Almost_Primes` | `bell_number` | `Bell_Number` |
| `bernfrac` | `Bernfrac` | `bernreal` | `Bernreal` |
| `bestrational` | `Bestrational` | `binomial` | `Binomial` |
| `binomialmod` | `Binomialmod` | `bitand` | `Bitand` |
| `bitandnot` | `Bitandnot` | `bitclear` | `Bitclear` |
| `bitflip` | `Bitflip` | `bitnot` | `Bitnot` |
| `bitor` | `Bitor` | `bitscan0` | `Bitscan0` |
| `bitscan1` | `Bitscan1` | `bitset` | `Bitset` |
| `bittest` | `Bittest` | `bitxor` | `Bitxor` |
| `calkin_wilf_n` | `Calkin_Wilf_N` | `carmichael_lambda` | `Carmichael_Lambda` |
| `catalan_number` | `Catalan_Number` | `cdivint` | `Cdivint` |
| `cdivrem` | `Cdivrem` | `cheb_factor` | `Cheb_Factor` |
| `chebyshev_psi` | `Chebyshev_Psi` | `chebyshev_theta` | `Chebyshev_Theta` |
| `chinese` | `Chinese` | `chinese2` | `Chinese2` |
| `cmpint` | `Cmpint` | `consecutive_integer_lcm` | `Consecutive_Integer_Lcm` |
| `contfrac` | `Contfrac` | `convergents` | `Convergents` |
| `cornacchia` | `Cornacchia` | `crootint` | `Crootint` |
| `csrand` | `Csrand` | `dedekind_psi` | `Dedekind_Psi` |
| `digital_root` | `Digital_Root` | `divint` | `Divint` |
| `divisors` | `Divisors` | `divisor_sum` | `Divisor_Sum` |
| `divmod` | `Divmod` | `divrem` | `Divrem` |
| `drand` | `Drand` | `ecm_factor` | `Ecm_Factor` |
| `entropy_bytes` | `Entropy_Bytes` | `euler_phi` | `Euler_Phi` |
| `exp_mangoldt` | `Exp_Mangoldt` | `ExponentialIntegral` | `Exponentialintegral` |
| `factor` | `Factor` | `factor_exp` | `Factor_Exp` |
| `factorial` | `Factorial` | `factorialmod` | `Factorialmod` |
| `falling_factorial` | `Falling_Factorial` | `farey` | `Farey` |
| `farey_rank` | `Farey_Rank` | `fdivrem` | `Fdivrem` |
| `fermat_factor` | `Fermat_Factor` | `fibonacci` | `Fibonacci` |
| `floor_sum` | `Floor_Sum` | `foralmostprimes` | `Foralmostprimes` |
| `forcomb` | `Forcomb` | `forcomp` | `Forcomp` |
| `forcomposites` | `Forcomposites` | `forderange` | `Forderange` |
| `fordivisors` | `Fordivisors` | `forfactored` | `Forfactored` |
| `formultiperm` | `Formultiperm` | `foroddcomposites` | `Foroddcomposites` |
| `forpart` | `Forpart` | `forperm` | `Forperm` |
| `forprimes` | `Forprimes` | `forsemiprimes` | `Forsemiprimes` |
| `forsetproduct` | `Forsetproduct` | `forsquarefree` | `Forsquarefree` |
| `forsquarefreeint` | `Forsquarefreeint` | `frobenius_number` | `Frobenius_Number` |
| `from_contfrac` | `From_Contfrac` | `fromdigits` | `Fromdigits` |
| `fromzeckendorf` | `Fromzeckendorf` | `fubini` | `Fubini` |
| `gcd` | `Gcd` | `gcdext` | `Gcdext` |
| `goldbach_pair_count` | `Goldbach_Pair_Count` | `goldbach_pairs` | `Goldbach_Pairs` |
| `hammingweight` | `Hammingweight` | `harmfrac` | `Harmfrac` |
| `harmreal` | `Harmreal` | `hclassno` | `Hclassno` |
| `holf_factor` | `Holf_Factor` | `integer_complexity` | `Integer_Complexity` |
| `inverse_li` | `Inverse_Li` | `inverse_li_nv` | `Inverse_Li_Nv` |
| `inverse_sigma0` | `Inverse_Sigma0` | `inverse_sigma0_count` | `Inverse_Sigma0_Count` |
| `inverse_totient` | `Inverse_Totient` | `invmod` | `Invmod` |
| `irand` | `Irand` | `irand32` | `Irand32` |
| `irand64` | `Irand64` | `is_aks_prime` | `Is_Aks_Prime` |
| `is_almost_extra_strong_lucas_pseudoprime` | `Is_Almost_Extra_Strong_Lucas_Pseudoprime` | `is_almost_prime` | `Is_Almost_Prime` |
| `is_bpsw_prime` | `Is_Bpsw_Prime` | `is_carmichael` | `Is_Carmichael` |
| `is_catalan_pseudoprime` | `Is_Catalan_Pseudoprime` | `is_chen_prime` | `Is_Chen_Prime` |
| `is_congruent` | `Is_Congruent` | `is_congruent_number` | `Is_Congruent_Number` |
| `is_cyclic` | `Is_Cyclic` | `is_delicate_prime` | `Is_Delicate_Prime` |
| `is_divisible` | `Is_Divisible` | `is_euler_plumb_pseudoprime` | `Is_Euler_Plumb_Pseudoprime` |
| `is_euler_pseudoprime` | `Is_Euler_Pseudoprime` | `is_even` | `Is_Even` |
| `is_extra_strong_lucas_pseudoprime` | `Is_Extra_Strong_Lucas_Pseudoprime` | `is_frobenius_khashin_pseudoprime` | `Is_Frobenius_Khashin_Pseudoprime` |
| `is_frobenius_pseudoprime` | `Is_Frobenius_Pseudoprime` | `is_frobenius_underwood_pseudoprime` | `Is_Frobenius_Underwood_Pseudoprime` |
| `is_fundamental` | `Is_Fundamental` | `is_gaussian_prime` | `Is_Gaussian_Prime` |
| `is_happy` | `Is_Happy` | `is_harshad` | `Is_Harshad` |
| `is_lucas_pseudoprime` | `Is_Lucas_Pseudoprime` | `is_lucky` | `Is_Lucky` |
| `is_mersenne_prime` | `Is_Mersenne_Prime` | `is_odd` | `Is_Odd` |
| `is_omega_prime` | `Is_Omega_Prime` | `is_palindrome` | `Is_Palindrome` |
| `is_perfect_number` | `Is_Perfect_Number` | `is_perfect_power` | `Is_Perfect_Power` |
| `is_perrin_pseudoprime` | `Is_Perrin_Pseudoprime` | `is_pillai` | `Is_Pillai` |
| `is_polygonal` | `Is_Polygonal` | `is_power` | `Is_Power` |
| `is_powerfree` | `Is_Powerfree` | `is_powerful` | `Is_Powerful` |
| `is_practical` | `Is_Practical` | `is_prime` | `Is_Prime` |
| `is_prime_power` | `Is_Prime_Power` | `is_primitive_root` | `Is_Primitive_Root` |
| `is_prob_prime` | `Is_Prob_Prime` | `is_provable_prime` | `Is_Provable_Prime` |
| `is_provable_prime_with_cert` | `Is_Provable_Prime_With_Cert` | `is_pseudoprime` | `Is_Pseudoprime` |
| `is_qr` | `Is_Qr` | `is_quasi_carmichael` | `Is_Quasi_Carmichael` |
| `is_ramanujan_prime` | `Is_Ramanujan_Prime` | `is_rough` | `Is_Rough` |
| `is_safe_prime` | `Is_Safe_Prime` | `is_semiprime` | `Is_Semiprime` |
| `is_sidon_set` | `Is_Sidon_Set` | `is_smooth` | `Is_Smooth` |
| `is_square` | `Is_Square` | `is_square_free` | `Is_Square_Free` |
| `is_strong_lucas_pseudoprime` | `Is_Strong_Lucas_Pseudoprime` | `is_strong_pseudoprime` | `Is_Strong_Pseudoprime` |
| `is_sumfree_set` | `Is_Sumfree_Set` | `is_sum_of_squares` | `Is_Sum_Of_Squares` |
| `is_totient` | `Is_Totient` | `jordan_totient` | `Jordan_Totient` |
| `kronecker` | `Kronecker` | `LambertW` | `Lambertw` |
| `lastfor` | `Lastfor` | `lcm` | `Lcm` |
| `legendre_phi` | `Legendre_Phi` | `lehman_factor` | `Lehman_Factor` |
| `liouville` | `Liouville` | `LogarithmicIntegral` | `Logarithmicintegral` |
| `logint` | `Logint` | `lshiftint` | `Lshiftint` |
| `lucas_number` | `Lucas_Number` | `lucas_sequence` | `Lucas_Sequence` |
| `lucasu` | `Lucasu` | `lucasumod` | `Lucasumod` |
| `lucasuv` | `Lucasuv` | `lucasuvmod` | `Lucasuvmod` |
| `lucasv` | `Lucasv` | `lucasvmod` | `Lucasvmod` |
| `lucky_count` | `Lucky_Count` | `lucky_count_approx` | `Lucky_Count_Approx` |
| `lucky_count_lower` | `Lucky_Count_Lower` | `lucky_count_upper` | `Lucky_Count_Upper` |
| `lucky_numbers` | `Lucky_Numbers` | `mertens` | `Mertens` |
| `miller_rabin_random` | `Miller_Rabin_Random` | `minimal_goldbach_pair` | `Minimal_Goldbach_Pair` |
| `modint` | `Modint` | `moebius` | `Moebius` |
| `muladdint` | `Muladdint` | `muladdmod` | `Muladdmod` |
| `mulint` | `Mulint` | `mulmod` | `Mulmod` |
| `mulsubint` | `Mulsubint` | `mulsubmod` | `Mulsubmod` |
| `mult_digital_root` | `Mult_Digital_Root` | `multifactorial` | `Multifactorial` |
| `negint` | `Negint` | `negmod` | `Negmod` |
| `next_calkin_wilf` | `Next_Calkin_Wilf` | `next_chen_prime` | `Next_Chen_Prime` |
| `next_farey` | `Next_Farey` | `next_perfect_power` | `Next_Perfect_Power` |
| `next_prime` | `Next_Prime` | `next_prime_power` | `Next_Prime_Power` |
| `next_stern_brocot` | `Next_Stern_Brocot` | `nth_almost_prime` | `Nth_Almost_Prime` |
| `nth_almost_prime_approx` | `Nth_Almost_Prime_Approx` | `nth_almost_prime_lower` | `Nth_Almost_Prime_Lower` |
| `nth_almost_prime_upper` | `Nth_Almost_Prime_Upper` | `nth_calkin_wilf` | `Nth_Calkin_Wilf` |
| `nth_lucky` | `Nth_Lucky` | `nth_lucky_approx` | `Nth_Lucky_Approx` |
| `nth_lucky_lower` | `Nth_Lucky_Lower` | `nth_lucky_upper` | `Nth_Lucky_Upper` |
| `nth_omega_prime` | `Nth_Omega_Prime` | `nth_perfect_power` | `Nth_Perfect_Power` |
| `nth_perfect_power_approx` | `Nth_Perfect_Power_Approx` | `nth_perfect_power_lower` | `Nth_Perfect_Power_Lower` |
| `nth_perfect_power_upper` | `Nth_Perfect_Power_Upper` | `nth_powerfree` | `Nth_Powerfree` |
| `nth_powerful` | `Nth_Powerful` | `nth_prime` | `Nth_Prime` |
| `nth_prime_approx` | `Nth_Prime_Approx` | `nth_prime_lower` | `Nth_Prime_Lower` |
| `nth_prime_power` | `Nth_Prime_Power` | `nth_prime_power_approx` | `Nth_Prime_Power_Approx` |
| `nth_prime_power_lower` | `Nth_Prime_Power_Lower` | `nth_prime_power_upper` | `Nth_Prime_Power_Upper` |
| `nth_prime_upper` | `Nth_Prime_Upper` | `nth_ramanujan_prime` | `Nth_Ramanujan_Prime` |
| `nth_ramanujan_prime_approx` | `Nth_Ramanujan_Prime_Approx` | `nth_ramanujan_prime_lower` | `Nth_Ramanujan_Prime_Lower` |
| `nth_ramanujan_prime_upper` | `Nth_Ramanujan_Prime_Upper` | `nth_semiprime` | `Nth_Semiprime` |
| `nth_semiprime_approx` | `Nth_Semiprime_Approx` | `nth_stern_brocot` | `Nth_Stern_Brocot` |
| `nth_stern_diatomic` | `Nth_Stern_Diatomic` | `nth_twin_prime` | `Nth_Twin_Prime` |
| `nth_twin_prime_approx` | `Nth_Twin_Prime_Approx` | `numtoperm` | `Numtoperm` |
| `omega_prime_count` | `Omega_Prime_Count` | `omega_primes` | `Omega_Primes` |
| `partitions` | `Partitions` | `partitionsq` | `Partitionsq` |
| `pbrent_factor` | `Pbrent_Factor` | `perfect_power_count` | `Perfect_Power_Count` |
| `perfect_power_count_approx` | `Perfect_Power_Count_Approx` | `perfect_power_count_lower` | `Perfect_Power_Count_Lower` |
| `perfect_power_count_upper` | `Perfect_Power_Count_Upper` | `permtonum` | `Permtonum` |
| `Pi` | `Pi` | `pisano_period` | `Pisano_Period` |
| `pminus1_factor` | `Pminus1_Factor` | `pn_primorial` | `Pn_Primorial` |
| `powerfree_count` | `Powerfree_Count` | `powerfree_part` | `Powerfree_Part` |
| `powerfree_part_sum` | `Powerfree_Part_Sum` | `powerfree_sum` | `Powerfree_Sum` |
| `powerful_count` | `Powerful_Count` | `powerful_numbers` | `Powerful_Numbers` |
| `powersum` | `Powersum` | `powint` | `Powint` |
| `powmod` | `Powmod` | `pplus1_factor` | `Pplus1_Factor` |
| `prev_perfect_power` | `Prev_Perfect_Power` | `prev_prime` | `Prev_Prime` |
| `prev_prime_power` | `Prev_Prime_Power` | `prho_factor` | `Prho_Factor` |
| `prime_bigomega` | `Prime_Bigomega` | `prime_certificate` | `Prime_Certificate` |
| `prime_count` | `Prime_Count` | `prime_count_approx` | `Prime_Count_Approx` |
| `prime_count_lower` | `Prime_Count_Lower` | `prime_count_upper` | `Prime_Count_Upper` |
| `prime_get_config` | `Prime_Get_Config` | `prime_iterator` | `Prime_Iterator` |
| `prime_iterator_object` | `Prime_Iterator_Object` | `prime_memfree` | `Prime_Memfree` |
| `prime_omega` | `Prime_Omega` | `prime_power_count` | `Prime_Power_Count` |
| `prime_power_count_approx` | `Prime_Power_Count_Approx` | `prime_power_count_lower` | `Prime_Power_Count_Lower` |
| `prime_power_count_upper` | `Prime_Power_Count_Upper` | `prime_powers` | `Prime_Powers` |
| `prime_precalc` | `Prime_Precalc` | `primes` | `Primes` |
| `prime_set_config` | `Prime_Set_Config` | `prime_signature` | `Prime_Signature` |
| `primorial` | `Primorial` | `print_primes` | `Print_Primes` |
| `qnr` | `Qnr` | `ramanujan_prime_count` | `Ramanujan_Prime_Count` |
| `ramanujan_prime_count_approx` | `Ramanujan_Prime_Count_Approx` | `ramanujan_prime_count_lower` | `Ramanujan_Prime_Count_Lower` |
| `ramanujan_prime_count_upper` | `Ramanujan_Prime_Count_Upper` | `ramanujan_primes` | `Ramanujan_Primes` |
| `ramanujan_sum` | `Ramanujan_Sum` | `ramanujan_tau` | `Ramanujan_Tau` |
| `rand` | `Rand` | `random_bytes` | `Random_Bytes` |
| `random_factored_integer` | `Random_Factored_Integer` | `random_maurer_prime` | `Random_Maurer_Prime` |
| `random_maurer_prime_with_cert` | `Random_Maurer_Prime_With_Cert` | `random_nbit_prime` | `Random_Nbit_Prime` |
| `random_ndigit_prime` | `Random_Ndigit_Prime` | `random_prime` | `Random_Prime` |
| `random_proven_prime` | `Random_Proven_Prime` | `random_proven_prime_with_cert` | `Random_Proven_Prime_With_Cert` |
| `random_safe_prime` | `Random_Safe_Prime` | `random_semiprime` | `Random_Semiprime` |
| `random_shawe_taylor_prime` | `Random_Shawe_Taylor_Prime` | `random_shawe_taylor_prime_with_cert` | `Random_Shawe_Taylor_Prime_With_Cert` |
| `random_strong_prime` | `Random_Strong_Prime` | `random_unrestricted_semiprime` | `Random_Unrestricted_Semiprime` |
| `randperm` | `Randperm` | `rashiftint` | `Rashiftint` |
| `remove_factors` | `Remove_Factors` | `remove_factors_exp` | `Remove_Factors_Exp` |
| `reverse_digits` | `Reverse_Digits` | `RiemannR` | `Riemannr` |
| `RiemannZeta` | `Riemannzeta` | `rising_factorial` | `Rising_Factorial` |
| `rootint` | `Rootint` | `rootmod` | `Rootmod` |
| `rough_count` | `Rough_Count` | `rshiftint` | `Rshiftint` |
| `semiprime_count` | `Semiprime_Count` | `semiprime_count_approx` | `Semiprime_Count_Approx` |
| `semi_primes` | `Semi_Primes` | `setbinop` | `Setbinop` |
| `setcontains` | `Setcontains` | `setcontainsany` | `Setcontainsany` |
| `setdelta` | `Setdelta` | `setinsert` | `Setinsert` |
| `setintersect` | `Setintersect` | `setinvert` | `Setinvert` |
| `set_is_disjoint` | `Set_Is_Disjoint` | `set_is_equal` | `Set_Is_Equal` |
| `set_is_proper_intersection` | `Set_Is_Proper_Intersection` | `set_is_proper_subset` | `Set_Is_Proper_Subset` |
| `set_is_proper_superset` | `Set_Is_Proper_Superset` | `set_is_subset` | `Set_Is_Subset` |
| `set_is_superset` | `Set_Is_Superset` | `setminus` | `Setminus` |
| `setremove` | `Setremove` | `setunion` | `Setunion` |
| `shuffle` | `Shuffle` | `sieve_prime_cluster` | `Sieve_Prime_Cluster` |
| `sieve_range` | `Sieve_Range` | `signint` | `Signint` |
| `smooth_count` | `Smooth_Count` | `sopf` | `Sopf` |
| `sopfr` | `Sopfr` | `sqrtint` | `Sqrtint` |
| `sqrtmod` | `Sqrtmod` | `squarefree_kernel` | `Squarefree_Kernel` |
| `squfof_factor` | `Squfof_Factor` | `srand` | `Srand` |
| `stern_brocot_n` | `Stern_Brocot_N` | `stirling` | `Stirling` |
| `sub1int` | `Sub1int` | `subfactorial` | `Subfactorial` |
| `subint` | `Subint` | `submod` | `Submod` |
| `sumdigits` | `Sumdigits` | `sumliouville` | `Sumliouville` |
| `sumpowerful` | `Sumpowerful` | `sum_primes` | `Sum_Primes` |
| `sumset` | `Sumset` | `sumtotient` | `Sumtotient` |
| `tdivrem` | `Tdivrem` | `todigits` | `Todigits` |
| `todigitstring` | `Todigitstring` | `toint` | `Toint` |
| `toset` | `Toset` | `tozeckendorf` | `Tozeckendorf` |
| `trial_factor` | `Trial_Factor` | `twin_prime_count` | `Twin_Prime_Count` |
| `twin_prime_count_approx` | `Twin_Prime_Count_Approx` | `twin_primes` | `Twin_Primes` |
| `urandomb` | `Urandomb` | `urandomm` | `Urandomm` |
| `urandomr` | `Urandomr` | `valuation` | `Valuation` |
| `vecall` | `Vecall` | `vecany` | `Vecany` |
| `vecequal` | `Vecequal` | `vecextract` | `Vecextract` |
| `vecfirst` | `Vecfirst` | `vecfirstidx` | `Vecfirstidx` |
| `vecfreq` | `Vecfreq` | `vecmax` | `Vecmax` |
| `vecmex` | `Vecmex` | `vecmin` | `Vecmin` |
| `vecnone` | `Vecnone` | `vecnotall` | `Vecnotall` |
| `vecpairwise` | `Vecpairwise` | `vecpmex` | `Vecpmex` |
| `vecprefixsum` | `Vecprefixsum` | `vecprod` | `Vecprod` |
| `vecreduce` | `Vecreduce` | `vecrsort` | `Vecrsort` |
| `vecrsorti` | `Vecrsorti` | `vecsample` | `Vecsample` |
| `vecsingleton` | `Vecsingleton` | `vecslide` | `Vecslide` |
| `vecsort` | `Vecsort` | `vecsorti` | `Vecsorti` |
| `vecsum` | `Vecsum` | `vecuniq` | `Vecuniq` |
| `vecwindow` | `Vecwindow` | `verify_prime` | `Verify_Prime` |
| `znlog` | `Znlog` | `znorder` | `Znorder` |
| `znprimroot` | `Znprimroot` |  |  |

## Not applicable: `[-]` (1)

| MPU name | Ada name | State | Reason |
| --- | --- | --- | --- |
| `is_higgs_prime` | `Is_Higgs_Prime` | `[-]` | Not in Math::Prime::Util 0.75 `@EXPORT_OK`. |

## Open function rows: `[ ]` (0)

None.
