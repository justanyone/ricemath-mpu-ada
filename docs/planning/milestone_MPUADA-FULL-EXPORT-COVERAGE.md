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

| MPU name | Ada name | State |
| --- | --- | --- |
| `absint` | `Absint` | `[x]` |
| `abundance` | `Abundance` | `[x]` |
| `add1int` | `Add1int` | `[x]` |
| `addint` | `Addint` | `[x]` |
| `addmod` | `Addmod` | `[x]` |
| `aliquot_sum` | `Aliquot_Sum` | `[x]` |
| `allrootmod` | `Allrootmod` | `[x]` |
| `allsqrtmod` | `Allsqrtmod` | `[x]` |
| `almost_prime_count` | `Almost_Prime_Count` | `[x]` |
| `almost_prime_count_approx` | `Almost_Prime_Count_Approx` | `[x]` |
| `almost_prime_count_lower` | `Almost_Prime_Count_Lower` | `[x]` |
| `almost_prime_count_upper` | `Almost_Prime_Count_Upper` | `[x]` |
| `almost_primes` | `Almost_Primes` | `[x]` |
| `bell_number` | `Bell_Number` | `[x]` |
| `bernfrac` | `Bernfrac` | `[x]` |
| `bernreal` | `Bernreal` | `[x]` |
| `bestrational` | `Bestrational` | `[x]` |
| `binomial` | `Binomial` | `[x]` |
| `binomialmod` | `Binomialmod` | `[x]` |
| `bitand` | `Bitand` | `[x]` |
| `bitandnot` | `Bitandnot` | `[x]` |
| `bitclear` | `Bitclear` | `[x]` |
| `bitflip` | `Bitflip` | `[x]` |
| `bitnot` | `Bitnot` | `[x]` |
| `bitor` | `Bitor` | `[x]` |
| `bitscan0` | `Bitscan0` | `[x]` |
| `bitscan1` | `Bitscan1` | `[x]` |
| `bitset` | `Bitset` | `[x]` |
| `bittest` | `Bittest` | `[x]` |
| `bitxor` | `Bitxor` | `[x]` |
| `calkin_wilf_n` | `Calkin_Wilf_N` | `[x]` |
| `carmichael_lambda` | `Carmichael_Lambda` | `[x]` |
| `catalan_number` | `Catalan_Number` | `[x]` |
| `cdivint` | `Cdivint` | `[x]` |
| `cdivrem` | `Cdivrem` | `[x]` |
| `cheb_factor` | `Cheb_Factor` | `[x]` |
| `chebyshev_psi` | `Chebyshev_Psi` | `[x]` |
| `chebyshev_theta` | `Chebyshev_Theta` | `[x]` |
| `chinese` | `Chinese` | `[x]` |
| `chinese2` | `Chinese2` | `[x]` |
| `cmpint` | `Cmpint` | `[x]` |
| `consecutive_integer_lcm` | `Consecutive_Integer_Lcm` | `[x]` |
| `contfrac` | `Contfrac` | `[x]` |
| `convergents` | `Convergents` | `[x]` |
| `cornacchia` | `Cornacchia` | `[x]` |
| `crootint` | `Crootint` | `[x]` |
| `csrand` | `Csrand` | `[x]` |
| `dedekind_psi` | `Dedekind_Psi` | `[x]` |
| `digital_root` | `Digital_Root` | `[x]` |
| `divint` | `Divint` | `[x]` |
| `divisors` | `Divisors` | `[x]` |
| `divisor_sum` | `Divisor_Sum` | `[x]` |
| `divmod` | `Divmod` | `[x]` |
| `divrem` | `Divrem` | `[x]` |
| `drand` | `Drand` | `[x]` |
| `ecm_factor` | `Ecm_Factor` | `[x]` |
| `entropy_bytes` | `Entropy_Bytes` | `[x]` |
| `euler_phi` | `Euler_Phi` | `[x]` |
| `exp_mangoldt` | `Exp_Mangoldt` | `[x]` |
| `ExponentialIntegral` | `Exponentialintegral` | `[x]` |
| `factor` | `Factor` | `[x]` |
| `factor_exp` | `Factor_Exp` | `[x]` |
| `factorial` | `Factorial` | `[x]` |
| `factorialmod` | `Factorialmod` | `[x]` |
| `falling_factorial` | `Falling_Factorial` | `[x]` |
| `farey` | `Farey` | `[x]` |
| `farey_rank` | `Farey_Rank` | `[x]` |
| `fdivrem` | `Fdivrem` | `[x]` |
| `fermat_factor` | `Fermat_Factor` | `[x]` |
| `fibonacci` | `Fibonacci` | `[x]` |
| `floor_sum` | `Floor_Sum` | `[x]` |
| `foralmostprimes` | `Foralmostprimes` | `[x]` |
| `forcomb` | `Forcomb` | `[x]` |
| `forcomp` | `Forcomp` | `[x]` |
| `forcomposites` | `Forcomposites` | `[x]` |
| `forderange` | `Forderange` | `[x]` |
| `fordivisors` | `Fordivisors` | `[x]` |
| `forfactored` | `Forfactored` | `[x]` |
| `formultiperm` | `Formultiperm` | `[x]` |
| `foroddcomposites` | `Foroddcomposites` | `[x]` |
| `forpart` | `Forpart` | `[x]` |
| `forperm` | `Forperm` | `[x]` |
| `forprimes` | `Forprimes` | `[x]` |
| `forsemiprimes` | `Forsemiprimes` | `[x]` |
| `forsetproduct` | `Forsetproduct` | `[x]` |
| `forsquarefree` | `Forsquarefree` | `[x]` |
| `forsquarefreeint` | `Forsquarefreeint` | `[x]` |
| `frobenius_number` | `Frobenius_Number` | `[x]` |
| `from_contfrac` | `From_Contfrac` | `[x]` |
| `fromdigits` | `Fromdigits` | `[x]` |
| `fromzeckendorf` | `Fromzeckendorf` | `[x]` |
| `fubini` | `Fubini` | `[x]` |
| `gcd` | `Gcd` | `[x]` |
| `gcdext` | `Gcdext` | `[x]` |
| `goldbach_pair_count` | `Goldbach_Pair_Count` | `[x]` |
| `goldbach_pairs` | `Goldbach_Pairs` | `[x]` |
| `hammingweight` | `Hammingweight` | `[x]` |
| `harmfrac` | `Harmfrac` | `[x]` |
| `harmreal` | `Harmreal` | `[x]` |
| `hclassno` | `Hclassno` | `[x]` |
| `holf_factor` | `Holf_Factor` | `[x]` |
| `integer_complexity` | `Integer_Complexity` | `[x]` |
| `inverse_li` | `Inverse_Li` | `[x]` |
| `inverse_li_nv` | `Inverse_Li_Nv` | `[x]` |
| `inverse_sigma0` | `Inverse_Sigma0` | `[x]` |
| `inverse_sigma0_count` | `Inverse_Sigma0_Count` | `[x]` |
| `inverse_totient` | `Inverse_Totient` | `[x]` |
| `invmod` | `Invmod` | `[x]` |
| `irand` | `Irand` | `[x]` |
| `irand32` | `Irand32` | `[x]` |
| `irand64` | `Irand64` | `[x]` |
| `is_aks_prime` | `Is_Aks_Prime` | `[x]` |
| `is_almost_extra_strong_lucas_pseudoprime` | `Is_Almost_Extra_Strong_Lucas_Pseudoprime` | `[x]` |
| `is_almost_prime` | `Is_Almost_Prime` | `[x]` |
| `is_bpsw_prime` | `Is_Bpsw_Prime` | `[x]` |
| `is_carmichael` | `Is_Carmichael` | `[x]` |
| `is_catalan_pseudoprime` | `Is_Catalan_Pseudoprime` | `[x]` |
| `is_chen_prime` | `Is_Chen_Prime` | `[x]` |
| `is_congruent` | `Is_Congruent` | `[x]` |
| `is_congruent_number` | `Is_Congruent_Number` | `[x]` |
| `is_cyclic` | `Is_Cyclic` | `[x]` |
| `is_delicate_prime` | `Is_Delicate_Prime` | `[x]` |
| `is_divisible` | `Is_Divisible` | `[x]` |
| `is_euler_plumb_pseudoprime` | `Is_Euler_Plumb_Pseudoprime` | `[x]` |
| `is_euler_pseudoprime` | `Is_Euler_Pseudoprime` | `[x]` |
| `is_even` | `Is_Even` | `[x]` |
| `is_extra_strong_lucas_pseudoprime` | `Is_Extra_Strong_Lucas_Pseudoprime` | `[x]` |
| `is_frobenius_khashin_pseudoprime` | `Is_Frobenius_Khashin_Pseudoprime` | `[x]` |
| `is_frobenius_pseudoprime` | `Is_Frobenius_Pseudoprime` | `[x]` |
| `is_frobenius_underwood_pseudoprime` | `Is_Frobenius_Underwood_Pseudoprime` | `[x]` |
| `is_fundamental` | `Is_Fundamental` | `[x]` |
| `is_gaussian_prime` | `Is_Gaussian_Prime` | `[x]` |
| `is_happy` | `Is_Happy` | `[x]` |
| `is_harshad` | `Is_Harshad` | `[x]` |
| `is_lucas_pseudoprime` | `Is_Lucas_Pseudoprime` | `[x]` |
| `is_lucky` | `Is_Lucky` | `[x]` |
| `is_mersenne_prime` | `Is_Mersenne_Prime` | `[x]` |
| `is_odd` | `Is_Odd` | `[x]` |
| `is_omega_prime` | `Is_Omega_Prime` | `[x]` |
| `is_palindrome` | `Is_Palindrome` | `[x]` |
| `is_perfect_number` | `Is_Perfect_Number` | `[x]` |
| `is_perfect_power` | `Is_Perfect_Power` | `[x]` |
| `is_perrin_pseudoprime` | `Is_Perrin_Pseudoprime` | `[x]` |
| `is_pillai` | `Is_Pillai` | `[x]` |
| `is_polygonal` | `Is_Polygonal` | `[x]` |
| `is_power` | `Is_Power` | `[x]` |
| `is_powerfree` | `Is_Powerfree` | `[x]` |
| `is_powerful` | `Is_Powerful` | `[x]` |
| `is_practical` | `Is_Practical` | `[x]` |
| `is_prime` | `Is_Prime` | `[x]` |
| `is_prime_power` | `Is_Prime_Power` | `[x]` |
| `is_primitive_root` | `Is_Primitive_Root` | `[x]` |
| `is_prob_prime` | `Is_Prob_Prime` | `[x]` |
| `is_provable_prime` | `Is_Provable_Prime` | `[x]` |
| `is_provable_prime_with_cert` | `Is_Provable_Prime_With_Cert` | `[x]` |
| `is_pseudoprime` | `Is_Pseudoprime` | `[x]` |
| `is_qr` | `Is_Qr` | `[x]` |
| `is_quasi_carmichael` | `Is_Quasi_Carmichael` | `[x]` |
| `is_ramanujan_prime` | `Is_Ramanujan_Prime` | `[x]` |
| `is_rough` | `Is_Rough` | `[x]` |
| `is_safe_prime` | `Is_Safe_Prime` | `[x]` |
| `is_semiprime` | `Is_Semiprime` | `[x]` |
| `is_sidon_set` | `Is_Sidon_Set` | `[x]` |
| `is_smooth` | `Is_Smooth` | `[x]` |
| `is_square` | `Is_Square` | `[x]` |
| `is_square_free` | `Is_Square_Free` | `[x]` |
| `is_strong_lucas_pseudoprime` | `Is_Strong_Lucas_Pseudoprime` | `[x]` |
| `is_strong_pseudoprime` | `Is_Strong_Pseudoprime` | `[x]` |
| `is_sumfree_set` | `Is_Sumfree_Set` | `[x]` |
| `is_sum_of_squares` | `Is_Sum_Of_Squares` | `[x]` |
| `is_totient` | `Is_Totient` | `[x]` |
| `jordan_totient` | `Jordan_Totient` | `[x]` |
| `kronecker` | `Kronecker` | `[x]` |
| `LambertW` | `Lambertw` | `[x]` |
| `lastfor` | `Lastfor` | `[x]` |
| `lcm` | `Lcm` | `[x]` |
| `legendre_phi` | `Legendre_Phi` | `[x]` |
| `lehman_factor` | `Lehman_Factor` | `[x]` |
| `liouville` | `Liouville` | `[x]` |
| `LogarithmicIntegral` | `Logarithmicintegral` | `[x]` |
| `logint` | `Logint` | `[x]` |
| `lshiftint` | `Lshiftint` | `[x]` |
| `lucas_number` | `Lucas_Number` | `[x]` |
| `lucas_sequence` | `Lucas_Sequence` | `[x]` |
| `lucasu` | `Lucasu` | `[x]` |
| `lucasumod` | `Lucasumod` | `[x]` |
| `lucasuv` | `Lucasuv` | `[x]` |
| `lucasuvmod` | `Lucasuvmod` | `[x]` |
| `lucasv` | `Lucasv` | `[x]` |
| `lucasvmod` | `Lucasvmod` | `[x]` |
| `lucky_count` | `Lucky_Count` | `[x]` |
| `lucky_count_approx` | `Lucky_Count_Approx` | `[x]` |
| `lucky_count_lower` | `Lucky_Count_Lower` | `[x]` |
| `lucky_count_upper` | `Lucky_Count_Upper` | `[x]` |
| `lucky_numbers` | `Lucky_Numbers` | `[x]` |
| `mertens` | `Mertens` | `[x]` |
| `miller_rabin_random` | `Miller_Rabin_Random` | `[x]` |
| `minimal_goldbach_pair` | `Minimal_Goldbach_Pair` | `[x]` |
| `modint` | `Modint` | `[x]` |
| `moebius` | `Moebius` | `[x]` |
| `muladdint` | `Muladdint` | `[x]` |
| `muladdmod` | `Muladdmod` | `[x]` |
| `mulint` | `Mulint` | `[x]` |
| `mulmod` | `Mulmod` | `[x]` |
| `mulsubint` | `Mulsubint` | `[x]` |
| `mulsubmod` | `Mulsubmod` | `[x]` |
| `mult_digital_root` | `Mult_Digital_Root` | `[x]` |
| `multifactorial` | `Multifactorial` | `[x]` |
| `negint` | `Negint` | `[x]` |
| `negmod` | `Negmod` | `[x]` |
| `next_calkin_wilf` | `Next_Calkin_Wilf` | `[x]` |
| `next_chen_prime` | `Next_Chen_Prime` | `[x]` |
| `next_farey` | `Next_Farey` | `[x]` |
| `next_perfect_power` | `Next_Perfect_Power` | `[x]` |
| `next_prime` | `Next_Prime` | `[x]` |
| `next_prime_power` | `Next_Prime_Power` | `[x]` |
| `next_stern_brocot` | `Next_Stern_Brocot` | `[x]` |
| `nth_almost_prime` | `Nth_Almost_Prime` | `[x]` |
| `nth_almost_prime_approx` | `Nth_Almost_Prime_Approx` | `[x]` |
| `nth_almost_prime_lower` | `Nth_Almost_Prime_Lower` | `[x]` |
| `nth_almost_prime_upper` | `Nth_Almost_Prime_Upper` | `[x]` |
| `nth_calkin_wilf` | `Nth_Calkin_Wilf` | `[x]` |
| `nth_lucky` | `Nth_Lucky` | `[x]` |
| `nth_lucky_approx` | `Nth_Lucky_Approx` | `[x]` |
| `nth_lucky_lower` | `Nth_Lucky_Lower` | `[x]` |
| `nth_lucky_upper` | `Nth_Lucky_Upper` | `[x]` |
| `nth_omega_prime` | `Nth_Omega_Prime` | `[x]` |
| `nth_perfect_power` | `Nth_Perfect_Power` | `[x]` |
| `nth_perfect_power_approx` | `Nth_Perfect_Power_Approx` | `[x]` |
| `nth_perfect_power_lower` | `Nth_Perfect_Power_Lower` | `[x]` |
| `nth_perfect_power_upper` | `Nth_Perfect_Power_Upper` | `[x]` |
| `nth_powerfree` | `Nth_Powerfree` | `[x]` |
| `nth_powerful` | `Nth_Powerful` | `[x]` |
| `nth_prime` | `Nth_Prime` | `[x]` |
| `nth_prime_approx` | `Nth_Prime_Approx` | `[x]` |
| `nth_prime_lower` | `Nth_Prime_Lower` | `[x]` |
| `nth_prime_power` | `Nth_Prime_Power` | `[x]` |
| `nth_prime_power_approx` | `Nth_Prime_Power_Approx` | `[x]` |
| `nth_prime_power_lower` | `Nth_Prime_Power_Lower` | `[x]` |
| `nth_prime_power_upper` | `Nth_Prime_Power_Upper` | `[x]` |
| `nth_prime_upper` | `Nth_Prime_Upper` | `[x]` |
| `nth_ramanujan_prime` | `Nth_Ramanujan_Prime` | `[x]` |
| `nth_ramanujan_prime_approx` | `Nth_Ramanujan_Prime_Approx` | `[x]` |
| `nth_ramanujan_prime_lower` | `Nth_Ramanujan_Prime_Lower` | `[x]` |
| `nth_ramanujan_prime_upper` | `Nth_Ramanujan_Prime_Upper` | `[x]` |
| `nth_semiprime` | `Nth_Semiprime` | `[x]` |
| `nth_semiprime_approx` | `Nth_Semiprime_Approx` | `[x]` |
| `nth_stern_brocot` | `Nth_Stern_Brocot` | `[x]` |
| `nth_stern_diatomic` | `Nth_Stern_Diatomic` | `[x]` |
| `nth_twin_prime` | `Nth_Twin_Prime` | `[x]` |
| `nth_twin_prime_approx` | `Nth_Twin_Prime_Approx` | `[x]` |
| `numtoperm` | `Numtoperm` | `[x]` |
| `omega_prime_count` | `Omega_Prime_Count` | `[x]` |
| `omega_primes` | `Omega_Primes` | `[x]` |
| `partitions` | `Partitions` | `[x]` |
| `partitionsq` | `Partitionsq` | `[x]` |
| `pbrent_factor` | `Pbrent_Factor` | `[x]` |
| `perfect_power_count` | `Perfect_Power_Count` | `[x]` |
| `perfect_power_count_approx` | `Perfect_Power_Count_Approx` | `[x]` |
| `perfect_power_count_lower` | `Perfect_Power_Count_Lower` | `[x]` |
| `perfect_power_count_upper` | `Perfect_Power_Count_Upper` | `[x]` |
| `permtonum` | `Permtonum` | `[x]` |
| `Pi` | `Pi` | `[x]` |
| `pisano_period` | `Pisano_Period` | `[x]` |
| `pminus1_factor` | `Pminus1_Factor` | `[x]` |
| `pn_primorial` | `Pn_Primorial` | `[x]` |
| `powerfree_count` | `Powerfree_Count` | `[x]` |
| `powerfree_part` | `Powerfree_Part` | `[x]` |
| `powerfree_part_sum` | `Powerfree_Part_Sum` | `[x]` |
| `powerfree_sum` | `Powerfree_Sum` | `[x]` |
| `powerful_count` | `Powerful_Count` | `[x]` |
| `powerful_numbers` | `Powerful_Numbers` | `[x]` |
| `powersum` | `Powersum` | `[x]` |
| `powint` | `Powint` | `[x]` |
| `powmod` | `Powmod` | `[x]` |
| `pplus1_factor` | `Pplus1_Factor` | `[x]` |
| `prev_perfect_power` | `Prev_Perfect_Power` | `[x]` |
| `prev_prime` | `Prev_Prime` | `[x]` |
| `prev_prime_power` | `Prev_Prime_Power` | `[x]` |
| `prho_factor` | `Prho_Factor` | `[x]` |
| `prime_bigomega` | `Prime_Bigomega` | `[x]` |
| `prime_certificate` | `Prime_Certificate` | `[x]` |
| `prime_count` | `Prime_Count` | `[x]` |
| `prime_count_approx` | `Prime_Count_Approx` | `[x]` |
| `prime_count_lower` | `Prime_Count_Lower` | `[x]` |
| `prime_count_upper` | `Prime_Count_Upper` | `[x]` |
| `prime_get_config` | `Prime_Get_Config` | `[x]` |
| `prime_iterator` | `Prime_Iterator` | `[x]` |
| `prime_iterator_object` | `Prime_Iterator_Object` | `[x]` |
| `prime_memfree` | `Prime_Memfree` | `[x]` |
| `prime_omega` | `Prime_Omega` | `[x]` |
| `prime_power_count` | `Prime_Power_Count` | `[x]` |
| `prime_power_count_approx` | `Prime_Power_Count_Approx` | `[x]` |
| `prime_power_count_lower` | `Prime_Power_Count_Lower` | `[x]` |
| `prime_power_count_upper` | `Prime_Power_Count_Upper` | `[x]` |
| `prime_powers` | `Prime_Powers` | `[x]` |
| `prime_precalc` | `Prime_Precalc` | `[x]` |
| `primes` | `Primes` | `[x]` |
| `prime_set_config` | `Prime_Set_Config` | `[x]` |
| `prime_signature` | `Prime_Signature` | `[x]` |
| `primorial` | `Primorial` | `[x]` |
| `print_primes` | `Print_Primes` | `[x]` |
| `qnr` | `Qnr` | `[x]` |
| `ramanujan_prime_count` | `Ramanujan_Prime_Count` | `[x]` |
| `ramanujan_prime_count_approx` | `Ramanujan_Prime_Count_Approx` | `[x]` |
| `ramanujan_prime_count_lower` | `Ramanujan_Prime_Count_Lower` | `[x]` |
| `ramanujan_prime_count_upper` | `Ramanujan_Prime_Count_Upper` | `[x]` |
| `ramanujan_primes` | `Ramanujan_Primes` | `[x]` |
| `ramanujan_sum` | `Ramanujan_Sum` | `[x]` |
| `ramanujan_tau` | `Ramanujan_Tau` | `[x]` |
| `rand` | `Rand` | `[x]` |
| `random_bytes` | `Random_Bytes` | `[x]` |
| `random_factored_integer` | `Random_Factored_Integer` | `[x]` |
| `random_maurer_prime` | `Random_Maurer_Prime` | `[x]` |
| `random_maurer_prime_with_cert` | `Random_Maurer_Prime_With_Cert` | `[x]` |
| `random_nbit_prime` | `Random_Nbit_Prime` | `[x]` |
| `random_ndigit_prime` | `Random_Ndigit_Prime` | `[x]` |
| `random_prime` | `Random_Prime` | `[x]` |
| `random_proven_prime` | `Random_Proven_Prime` | `[x]` |
| `random_proven_prime_with_cert` | `Random_Proven_Prime_With_Cert` | `[x]` |
| `random_safe_prime` | `Random_Safe_Prime` | `[x]` |
| `random_semiprime` | `Random_Semiprime` | `[x]` |
| `random_shawe_taylor_prime` | `Random_Shawe_Taylor_Prime` | `[x]` |
| `random_shawe_taylor_prime_with_cert` | `Random_Shawe_Taylor_Prime_With_Cert` | `[x]` |
| `random_strong_prime` | `Random_Strong_Prime` | `[x]` |
| `random_unrestricted_semiprime` | `Random_Unrestricted_Semiprime` | `[x]` |
| `randperm` | `Randperm` | `[x]` |
| `rashiftint` | `Rashiftint` | `[x]` |
| `remove_factors` | `Remove_Factors` | `[x]` |
| `remove_factors_exp` | `Remove_Factors_Exp` | `[x]` |
| `reverse_digits` | `Reverse_Digits` | `[x]` |
| `RiemannR` | `Riemannr` | `[x]` |
| `RiemannZeta` | `Riemannzeta` | `[x]` |
| `rising_factorial` | `Rising_Factorial` | `[x]` |
| `rootint` | `Rootint` | `[x]` |
| `rootmod` | `Rootmod` | `[x]` |
| `rough_count` | `Rough_Count` | `[x]` |
| `rshiftint` | `Rshiftint` | `[x]` |
| `semiprime_count` | `Semiprime_Count` | `[x]` |
| `semiprime_count_approx` | `Semiprime_Count_Approx` | `[x]` |
| `semi_primes` | `Semi_Primes` | `[x]` |
| `setbinop` | `Setbinop` | `[x]` |
| `setcontains` | `Setcontains` | `[x]` |
| `setcontainsany` | `Setcontainsany` | `[x]` |
| `setdelta` | `Setdelta` | `[x]` |
| `setinsert` | `Setinsert` | `[x]` |
| `setintersect` | `Setintersect` | `[x]` |
| `setinvert` | `Setinvert` | `[x]` |
| `set_is_disjoint` | `Set_Is_Disjoint` | `[x]` |
| `set_is_equal` | `Set_Is_Equal` | `[x]` |
| `set_is_proper_intersection` | `Set_Is_Proper_Intersection` | `[x]` |
| `set_is_proper_subset` | `Set_Is_Proper_Subset` | `[x]` |
| `set_is_proper_superset` | `Set_Is_Proper_Superset` | `[x]` |
| `set_is_subset` | `Set_Is_Subset` | `[x]` |
| `set_is_superset` | `Set_Is_Superset` | `[x]` |
| `setminus` | `Setminus` | `[x]` |
| `setremove` | `Setremove` | `[x]` |
| `setunion` | `Setunion` | `[x]` |
| `shuffle` | `Shuffle` | `[x]` |
| `sieve_prime_cluster` | `Sieve_Prime_Cluster` | `[x]` |
| `sieve_range` | `Sieve_Range` | `[x]` |
| `signint` | `Signint` | `[x]` |
| `smooth_count` | `Smooth_Count` | `[x]` |
| `sopf` | `Sopf` | `[x]` |
| `sopfr` | `Sopfr` | `[x]` |
| `sqrtint` | `Sqrtint` | `[x]` |
| `sqrtmod` | `Sqrtmod` | `[x]` |
| `squarefree_kernel` | `Squarefree_Kernel` | `[x]` |
| `squfof_factor` | `Squfof_Factor` | `[x]` |
| `srand` | `Srand` | `[x]` |
| `stern_brocot_n` | `Stern_Brocot_N` | `[x]` |
| `stirling` | `Stirling` | `[x]` |
| `sub1int` | `Sub1int` | `[x]` |
| `subfactorial` | `Subfactorial` | `[x]` |
| `subint` | `Subint` | `[x]` |
| `submod` | `Submod` | `[x]` |
| `sumdigits` | `Sumdigits` | `[x]` |
| `sumliouville` | `Sumliouville` | `[x]` |
| `sumpowerful` | `Sumpowerful` | `[x]` |
| `sum_primes` | `Sum_Primes` | `[x]` |
| `sumset` | `Sumset` | `[x]` |
| `sumtotient` | `Sumtotient` | `[x]` |
| `tdivrem` | `Tdivrem` | `[x]` |
| `todigits` | `Todigits` | `[x]` |
| `todigitstring` | `Todigitstring` | `[x]` |
| `toint` | `Toint` | `[x]` |
| `toset` | `Toset` | `[x]` |
| `tozeckendorf` | `Tozeckendorf` | `[x]` |
| `trial_factor` | `Trial_Factor` | `[x]` |
| `twin_prime_count` | `Twin_Prime_Count` | `[x]` |
| `twin_prime_count_approx` | `Twin_Prime_Count_Approx` | `[x]` |
| `twin_primes` | `Twin_Primes` | `[x]` |
| `urandomb` | `Urandomb` | `[x]` |
| `urandomm` | `Urandomm` | `[x]` |
| `urandomr` | `Urandomr` | `[x]` |
| `valuation` | `Valuation` | `[x]` |
| `vecall` | `Vecall` | `[x]` |
| `vecany` | `Vecany` | `[x]` |
| `vecequal` | `Vecequal` | `[x]` |
| `vecextract` | `Vecextract` | `[x]` |
| `vecfirst` | `Vecfirst` | `[x]` |
| `vecfirstidx` | `Vecfirstidx` | `[x]` |
| `vecfreq` | `Vecfreq` | `[x]` |
| `vecmax` | `Vecmax` | `[x]` |
| `vecmex` | `Vecmex` | `[x]` |
| `vecmin` | `Vecmin` | `[x]` |
| `vecnone` | `Vecnone` | `[x]` |
| `vecnotall` | `Vecnotall` | `[x]` |
| `vecpairwise` | `Vecpairwise` | `[x]` |
| `vecpmex` | `Vecpmex` | `[x]` |
| `vecprefixsum` | `Vecprefixsum` | `[x]` |
| `vecprod` | `Vecprod` | `[x]` |
| `vecreduce` | `Vecreduce` | `[x]` |
| `vecrsort` | `Vecrsort` | `[x]` |
| `vecrsorti` | `Vecrsorti` | `[x]` |
| `vecsample` | `Vecsample` | `[x]` |
| `vecsingleton` | `Vecsingleton` | `[x]` |
| `vecslide` | `Vecslide` | `[x]` |
| `vecsort` | `Vecsort` | `[x]` |
| `vecsorti` | `Vecsorti` | `[x]` |
| `vecsum` | `Vecsum` | `[x]` |
| `vecuniq` | `Vecuniq` | `[x]` |
| `vecwindow` | `Vecwindow` | `[x]` |
| `verify_prime` | `Verify_Prime` | `[x]` |
| `znlog` | `Znlog` | `[x]` |
| `znorder` | `Znorder` | `[x]` |
| `znprimroot` | `Znprimroot` | `[x]` |

## Not applicable: `[-]` (1)

| MPU name | Ada name | State | Reason |
| --- | --- | --- | --- |
| `is_higgs_prime` | `Is_Higgs_Prime` | `[-]` | Not in Math::Prime::Util 0.75 `@EXPORT_OK`. |

## Open function rows: `[ ]` (0)

None.
