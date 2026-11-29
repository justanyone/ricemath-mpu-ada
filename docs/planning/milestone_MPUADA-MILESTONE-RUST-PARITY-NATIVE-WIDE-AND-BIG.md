# Native, wide and big-integer parity milestone audit

Audit date: 2026-11-29. Audited base: `bb6e35b093c996cb63ae9dc2aec1b631d51e16d0` (`origin/dev-mpuada-001` at session start). The local `dev-mpuada-001` ref is older; commands below use the explicit audited commit. The assigned branch is retained. Source and tests are unchanged by this documentation task.


The gate is green and all supplied dependency groups have integration evidence. The packet does not supply a recursive child tree, and the existing replay output does not report unique per-file totals for every fixture. These are limits of this audit: declaration coverage and passing suites alone do not certify complete Rust-tier behavioral parity. The count of 45 fixtures is the observed checkout count; the packet's 42 is retained only as the requested historical comparison.

## 1. Dependency integration and gate

The packet marks all 25 direct dependencies done. The following command output records matching first-parent integrations on the audited base, including numbered continuation rows where present. A merge subject is repository evidence of integration; the packet supplies no recursive child tree, so it cannot establish that an unavailable child list is exhaustive.

```text
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BENCHMARKS-AND-MUTATION-TOOL(-[0-9]+)?\)'
0b670dc084d63b3093bf740bcdd7dea005b94202 Merge task/mpuada-benchmarks-and-mutation-tool-3-20261128-xo (MPUADA-BENCHMARKS-AND-MUTATION-TOOL-3) into dev-mpuada-001
b0d8a5141366b7224118e5b44575fb242c7e7913 Merge task/mpuada-benchmarks-and-mutation-tool-1-20261128-x (MPUADA-BENCHMARKS-AND-MUTATION-TOOL-1) into dev-mpuada-001
c5ce749278b384cac202ebeacd45adc501744a44 Merge task/mpuada-benchmarks-and-mutation-tool-2-20261128-x (MPUADA-BENCHMARKS-AND-MUTATION-TOOL-2) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-COMBINAT-RATIONAL-DIGITS-AND-ONEINT(-[0-9]+)?\)'
b03a2fd9ac5939cddcefb35b7a6d53ad91bc3efb Merge task/mpuada-big-combinat-rational-digits-and-oneint-3-20261129-xo (MPUADA-BIG-COMBINAT-RATIONAL-DIGITS-AND-ONEINT-3) into dev-mpuada-001
6dc76a6662013eada42fd0d99fde545301b78d28 Merge task/mpuada-big-combinat-rational-digits-and-oneint-1-20261129-xo (MPUADA-BIG-COMBINAT-RATIONAL-DIGITS-AND-ONEINT-1) into dev-mpuada-001
7205532ca9a4b2b97dc13ad893dba5bc36a17b63 Merge task/mpuada-big-combinat-rational-digits-and-oneint-2-20261129-xo (MPUADA-BIG-COMBINAT-RATIONAL-DIGITS-AND-ONEINT-2) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-COUNTS-FAMILY-COUNTS-AND-NTH(-[0-9]+)?\)'
ef40b5db5462e169eadcd8400ca6376d490ca1f2 Merge task/mpuada-big-counts-family-counts-and-nth-3-20261129-xo (MPUADA-BIG-COUNTS-FAMILY-COUNTS-AND-NTH-3) into dev-mpuada-001
05cb95be26bf5487e015278ea3e57b003d871df9 Merge task/fx1-mpuada-big-counts-family-counts-and-nth-2-20261129-xo (MPUADA-BIG-COUNTS-FAMILY-COUNTS-AND-NTH-2) into dev-mpuada-001
36c96f1fea4c646d3b7e47e4e2ed009e44307e53 Merge task/mpuada-big-counts-family-counts-and-nth-1-20261129-xo (MPUADA-BIG-COUNTS-FAMILY-COUNTS-AND-NTH-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-FACTOR-DIVISORS-FUNCTIONS-PREDICATES(-[0-9]+)?\)'
b90f3bd284bd443a96e07cfe1ddff40037b92790 Merge task/mpuada-big-factor-divisors-functions-predicates-3-20261129-xo (MPUADA-BIG-FACTOR-DIVISORS-FUNCTIONS-PREDICATES-3) into dev-mpuada-001
e4b49c853d6ba66ea435402f7b62a9c21186551b Merge task/mpuada-big-factor-divisors-functions-predicates-2-20261129-xo (MPUADA-BIG-FACTOR-DIVISORS-FUNCTIONS-PREDICATES-2) into dev-mpuada-001
b3ae08b2995f9d96edc32e8e3edef0297dea45b3 Merge task/mpuada-big-factor-divisors-functions-predicates-1-20261129-xo (MPUADA-BIG-FACTOR-DIVISORS-FUNCTIONS-PREDICATES-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-FAMILIES-GOLDBACH-AND-SEQUENCES(-[0-9]+)?\)'
60f49332f8036e1a32a0267499c426ab6d462ce3 Merge task/mpuada-big-families-goldbach-and-sequences-3-20261129-xo (MPUADA-BIG-FAMILIES-GOLDBACH-AND-SEQUENCES-3) into dev-mpuada-001
7aa28648db552f4056881a346d7629991af0ae3c Merge task/mpuada-big-families-goldbach-and-sequences-2-20261129-xo (MPUADA-BIG-FAMILIES-GOLDBACH-AND-SEQUENCES-2) into dev-mpuada-001
7c2b47f8dec89bc162ad7ec3ce78baf362039914 Merge task/mpuada-big-families-goldbach-and-sequences-1-20261129-xo (MPUADA-BIG-FAMILIES-GOLDBACH-AND-SEQUENCES-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-FAMILY-BOUNDS(-[0-9]+)?\)'
0b543066c0c3ee233f429faa25a1bec12381ad2d Merge task/mpuada-big-family-bounds-3-20261129-xo (MPUADA-BIG-FAMILY-BOUNDS-3) into dev-mpuada-001
ea2c805325f214bdeeb974a8de75c6a2960222c0 Merge task/mpuada-big-family-bounds-2-20261129-xo (MPUADA-BIG-FAMILY-BOUNDS-2) into dev-mpuada-001
7ed02434fbf0ce29f5fece4e63af3c07a0c8f968 Merge task/mpuada-big-family-bounds-1-20261129-xo (MPUADA-BIG-FAMILY-BOUNDS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-FOUNDATION-AND-ARITH(-[0-9]+)?\)'
4762f0e17a83cda219b9132fd3fe198da989c463 Merge task/mpuada-big-foundation-and-arith-3-20261128-xo (MPUADA-BIG-FOUNDATION-AND-ARITH-3) into dev-mpuada-001
1dc60d99c4e059504321bd039c0ce0d2d516bf98 Merge task/mpuada-big-foundation-and-arith-2-20261128-x (MPUADA-BIG-FOUNDATION-AND-ARITH-2) into dev-mpuada-001
1251e9075867c7f9a5992e7dbe5b62ef464d14ee Merge task/mpuada-big-foundation-and-arith-1-20261128-x (MPUADA-BIG-FOUNDATION-AND-ARITH-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-ITER-AND-SETS(-[0-9]+)?\)'
737d630cda8f5dbc38e574d6cbea3eb9b6241aa0 Merge task/mpuada-big-iter-and-sets-3-20261129-xo (MPUADA-BIG-ITER-AND-SETS-3) into dev-mpuada-001
fb14368762719ca330b164f11a645775d777bdf7 Merge task/mpuada-big-iter-and-sets-2-20261129-xo (MPUADA-BIG-ITER-AND-SETS-2) into dev-mpuada-001
f2d28f14c12a84a8c97e798e0a6d0bcfce6f99f8 Merge task/mpuada-big-iter-and-sets-1-20261129-xo (MPUADA-BIG-ITER-AND-SETS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-MODULAR-AND-MODHELPERS(-[0-9]+)?\)'
4ca8484c0d4b0844cdb0b92595d2222043bc198b Merge task/mpuada-big-modular-and-modhelpers-3-20261129-xo (MPUADA-BIG-MODULAR-AND-MODHELPERS-3) into dev-mpuada-001
a01de3317297a51984a6e3114639cb0883b6fbb3 Merge task/mpuada-big-modular-and-modhelpers-2-20261129-xo (MPUADA-BIG-MODULAR-AND-MODHELPERS-2) into dev-mpuada-001
8a336ec2e0a2b7f70c04f5c7d9505d5a6ed72828 Merge task/mpuada-big-modular-and-modhelpers-1-20261129-xo (MPUADA-BIG-MODULAR-AND-MODHELPERS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-PRIMALITY(-[0-9]+)?\)'
ed1c6f80c594331e2a7d25b4c0c1ebd58c7f3806 Merge task/mpuada-big-primality-3-20261128-xo (MPUADA-BIG-PRIMALITY-3) into dev-mpuada-001
a22e3bbc51ce18ac70309171ef29d2ebe34180a3 Merge task/mpuada-big-primality-2-20261128-xo (MPUADA-BIG-PRIMALITY-2) into dev-mpuada-001
810d330f54a8c9c2aec7e8b62e98304e95cf13a9 Merge task/mpuada-big-primality-1-20261128-xo (MPUADA-BIG-PRIMALITY-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-BIG-PROVING-AND-RANDOM(-[0-9]+)?\)'
5d2530806d71475ec23478d0457c7199f4355fc9 Merge task/mpuada-big-proving-and-random-3-20261129-xo (MPUADA-BIG-PROVING-AND-RANDOM-3) into dev-mpuada-001
689ebf25757c27b95f3bbfb7ed1bb25f2f1f051c Merge task/mpuada-big-proving-and-random-1-20261129-xo (MPUADA-BIG-PROVING-AND-RANDOM-1) into dev-mpuada-001
cc3d0bac8a2de8910a3f71459ed434593de2be7c Merge task/mpuada-big-proving-and-random-2-20261129-xo (MPUADA-BIG-PROVING-AND-RANDOM-2) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-CI-MATRIX-AND-RELEASE-ARCHIVE(-[0-9]+)?\)'
af9c37d7a5988ca7ab5be474dfe17dc995f3b52b Merge task/mpuada-ci-matrix-and-release-archive-3-20261129-xo (MPUADA-CI-MATRIX-AND-RELEASE-ARCHIVE-3) into dev-mpuada-001
d80c6d5c0133284ec0761228076be6553e82c68f Merge task/fx1-mpuada-ci-matrix-and-release-archive-2-20261129-xo (MPUADA-CI-MATRIX-AND-RELEASE-ARCHIVE-2) into dev-mpuada-001
72c6416afac5ca262a9216cd64020d7d2a94b1d0 Merge task/mpuada-ci-matrix-and-release-archive-1-20261128-xo (MPUADA-CI-MATRIX-AND-RELEASE-ARCHIVE-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-GATE-FORMAT-GNATCHECK-AND-STATUS-CHECK(-[0-9]+)?\)'
4fd49c2daf656c0d226c746a45b4e64fe530b2f4 Merge task/fx1-mpuada-gate-format-gnatcheck-and-status-check-20261128-x (MPUADA-GATE-FORMAT-GNATCHECK-AND-STATUS-CHECK) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-GATE-GNATPROVE-AND-GNATCOV-STEPS(-[0-9]+)?\)'
b9b05bea3ead89e7f13ab5f3071f0ecb092921ee Merge task/mpuada-gate-gnatprove-and-gnatcov-steps-3-20261128-xo (MPUADA-GATE-GNATPROVE-AND-GNATCOV-STEPS-3) into dev-mpuada-001
9957dda51a3615371e1e662db8402c7437816c8d Merge task/mpuada-gate-gnatprove-and-gnatcov-steps-2-20261128-xo (MPUADA-GATE-GNATPROVE-AND-GNATCOV-STEPS-2) into dev-mpuada-001
c31b2bdaf899d53751d96ca99a634e94eb2be3f6 Merge task/mpuada-gate-gnatprove-and-gnatcov-steps-1-20261128-xo (MPUADA-GATE-GNATPROVE-AND-GNATCOV-STEPS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-GATE-RUNS-EVERY-TEST-AND-TREE-HOLDS-NO-ARTEFACTS(-[0-9]+)?\)'
1f149f86b7212c258c87d3ef350daf4be073780f Merge task/mpuada-gate-runs-every-test-and-tree-holds-no-artefacts-20261128-x (MPUADA-GATE-RUNS-EVERY-TEST-AND-TREE-HOLDS-NO-ARTEFACTS) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-GNATDOC-README-AND-CHANGELOG(-[0-9]+)?\)'
1530cb7aae1038d82755854eb44bc613974ffc46 Merge task/mpuada-gnatdoc-readme-and-changelog-20261128-xo (MPUADA-GNATDOC-README-AND-CHANGELOG) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-NATIVE-NONE-SHAPES-CHECKED-FORMS(-[0-9]+)?\)'
39c3c6efde899f4be780a5a29e18ea2aa30713d0 Merge task/mpuada-native-none-shapes-checked-forms-20261128-xo (MPUADA-NATIVE-NONE-SHAPES-CHECKED-FORMS) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED(-[0-9]+)?\)'
3933a2bd95f3f3dd897f058793485f444edc4260 Merge task/mpuada-native-ranges-wider-and-hclassno-signed-3-20261128-xo (MPUADA-NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED-3) into dev-mpuada-001
3535a1951b88f2a87c96d039b493d083308e44e4 Merge task/mpuada-native-ranges-wider-and-hclassno-signed-2-20261128-xo (MPUADA-NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED-2) into dev-mpuada-001
68985b9f1eca408415d6c6d2d78651b2d50b4bb9 Merge task/fx1-mpuada-native-ranges-wider-and-hclassno-signed-1-20261128-x (MPUADA-NATIVE-RANGES-WIDER-AND-HCLASSNO-SIGNED-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-RANGE-HELPERS-FAREY-AND-ROOT-PREDICATES(-[0-9]+)?\)'
204378c88d93e444d1bcec31c24f8d0925c81f02 Merge task/mpuada-range-helpers-farey-and-root-predicates-20261128-x (MPUADA-RANGE-HELPERS-FAREY-AND-ROOT-PREDICATES) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-REPLAY-MODULAR-CONFIG-TOP-LUCKY-ITER-RANDOM(-[0-9]+)?\)'
f963288a5056ae1e0e8224691113c5b920c167bb Merge task/mpuada-replay-modular-config-top-lucky-iter-random-20261128-x (MPUADA-REPLAY-MODULAR-CONFIG-TOP-LUCKY-ITER-RANDOM) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-REPLAY-POWER-FAMILIES-FACTOR-AND-SMALL-LEFTOVERS(-[0-9]+)?\)'
fbb538923d8011391ffee12513b63f3c970c4561 Merge task/mpuada-replay-power-families-factor-and-small-leftovers-3-20261128-x (MPUADA-REPLAY-POWER-FAMILIES-FACTOR-AND-SMALL-LEFTOVERS-3) into dev-mpuada-001
18d033b3d71bfb1d01a0b4cdb5d009b3706d01a2 Merge task/mpuada-replay-power-families-factor-and-small-leftovers-2-20261128-x (MPUADA-REPLAY-POWER-FAMILIES-FACTOR-AND-SMALL-LEFTOVERS-2) into dev-mpuada-001
94398489a4dab92ad355f19f166feb88b2b7865d Merge task/mpuada-replay-power-families-factor-and-small-leftovers-1-20261128-x (MPUADA-REPLAY-POWER-FAMILIES-FACTOR-AND-SMALL-LEFTOVERS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-SEEDED-PROPERTY-SUPPORT-AND-FIVE-SUITES(-[0-9]+)?\)'
691217b23386f359771e1bf2b82773f8862074b9 Merge task/mpuada-seeded-property-support-and-five-suites-3-20261128-xo (MPUADA-SEEDED-PROPERTY-SUPPORT-AND-FIVE-SUITES-3) into dev-mpuada-001
e0cfe6d764fcdae622853cfc0a9a74190f8c9da1 Merge task/mpuada-seeded-property-support-and-five-suites-2-20261128-x (MPUADA-SEEDED-PROPERTY-SUPPORT-AND-FIVE-SUITES-2) into dev-mpuada-001
22fec4cde9da56881b8e9545637ae50751ae0044 Merge task/mpuada-seeded-property-support-and-five-suites-1-20261128-x (MPUADA-SEEDED-PROPERTY-SUPPORT-AND-FIVE-SUITES-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH(-[0-9]+)?\)'
b177307c211ca17ca5ddb75fbdd08c4f5f3e68d4 Merge task/mpuada-u128-prime-test-factor-and-pisano-width-3-20261128-xo (MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH-3) into dev-mpuada-001
3459eeb22e5062158156f0ec469679a0ee65b7b2 Merge task/mpuada-u128-prime-test-factor-and-pisano-width-2-20261128-xo (MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH-2) into dev-mpuada-001
6d094d8f4b9451991470b55d4b581ab6181e42c9 Merge task/mpuada-u128-prime-test-factor-and-pisano-width-1-20261128-x (MPUADA-U128-PRIME-TEST-FACTOR-AND-PISANO-WIDTH-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-VERIFY-PRIME-CERTIFICATE-KINDS-AND-STATUS(-[0-9]+)?\)'
a3907a886641dc01b5e42846b8efc5d5eaf8adbf Merge task/mpuada-verify-prime-certificate-kinds-and-status-3-20261128-xo (MPUADA-VERIFY-PRIME-CERTIFICATE-KINDS-AND-STATUS-3) into dev-mpuada-001
f40c6ad7c01af0e098333010ed32110bae630b2b Merge task/mpuada-verify-prime-certificate-kinds-and-status-2-20261128-xo (MPUADA-VERIFY-PRIME-CERTIFICATE-KINDS-AND-STATUS-2) into dev-mpuada-001
a05600042f2d1bb98dc43ad8c7990d7e75cc9a6d Merge task/mpuada-verify-prime-certificate-kinds-and-status-1-20261128-x (MPUADA-VERIFY-PRIME-CERTIFICATE-KINDS-AND-STATUS-1) into dev-mpuada-001
$ git log bb6e35b093c996cb63ae9dc2aec1b631d51e16d0 --first-parent --format='%H %s' --extended-regexp --grep='\(MPUADA-WARNINGS-AS-ERRORS-ALL-PROFILES(-[0-9]+)?\)'
03dd0d89f9456f6553509d44a6fbe466e450f3e3 Merge task/mpuada-warnings-as-errors-all-profiles-3-20261128-xo (MPUADA-WARNINGS-AS-ERRORS-ALL-PROFILES-3) into dev-mpuada-001
192192be59a06480871e00f0e697f1abc6fb5e71 Merge task/mpuada-warnings-as-errors-all-profiles-2-20261128-xo (MPUADA-WARNINGS-AS-ERRORS-ALL-PROFILES-2) into dev-mpuada-001
00877f54b6aa94d7b919ba2eb0a2f605dbc27533 Merge task/mpuada-warnings-as-errors-all-profiles-1-20261128-x (MPUADA-WARNINGS-AS-ERRORS-ALL-PROFILES-1) into dev-mpuada-001
```

The six non-null dependency heads in the packet are checked separately:

```text
$ git merge-base --is-ancestor c6a863a92e16fe63d2ff29f3a9eab2d89a2270b9 bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
$ git merge-base --is-ancestor 7c973d434fffebe941c10b079ec8dc292d7a9584 bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
$ git merge-base --is-ancestor e808d040a62f8abeb389711066d670f818cf3ecf bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
$ git merge-base --is-ancestor efbfef727c0a19b93c170c648d687c934b83076f bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
$ git merge-base --is-ancestor b0935d06b2abe3702f0a864693513f3d232ef7b4 bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
$ git merge-base --is-ancestor e1ddb43d7f0c5791287aa03d4364fd663f3a1c16 bb6e35b093c996cb63ae9dc2aec1b631d51e16d0
exit 0
```

The first invocation, `nice -n 10 sh tools/gate.sh`, stopped at the development build because Alire could not create a runtime temporary file under `/run/user/1000`. The successful offline invocation used writable build directories:

```sh
XDG_RUNTIME_DIR="$PWD/obj" TMPDIR="$PWD/obj" nice -n 10 sh tools/gate.sh
```

Output (step markers; exit 0):

```text
== gate: bdd-check-tests
== gate: bdd-check
== gate: wall-clock-check
== gate: build-development
== gate: build-release
== gate: tests-build
== gate: tests-run
== gate: status-tests
== gate: status-generate
== gate: status-check
== gate: prove-tests
== gate: cover-tests
== gate: green
```

Both library builds and the tests build passed (136.23, 179.39 and 241.20 seconds respectively). The gate's status tests passed 8 tests, proof-script tests 4, and coverage-script tests 8; BDD checker tests passed 8 and its source check inspected 70 files. The full runner passed the gate verdict checks. Its captured output was shortened by the command transport, so the independent replay run in part 2 preserves its complete counters instead. These script tests do not constitute GNATprove or GNATcoverage measurements.

## 2. Fixture replay accounting

The checkout contains 45 TSV files, including all 24 `bigint_*.tsv` files. Excluding `modular_speed.tsv`, `proving_bls15_lucas.tsv` and `proving_factor_bounds.tsv` gives the packet's 42; all three additional files are included in this audit. Counts below distinguish fixture data rows from suite counters; suites can select subsets, overlap, or combine files. No sum of overlapping counters is claimed as unique row coverage.


Fixture inventory command and output:

```sh
python3 -I - <<'PY'
from pathlib import Path
files = sorted(Path('tests/fixtures').glob('*.tsv'))
print('TSV files:', len(files))
print('Bigint files:', sum(p.name.startswith('bigint_') for p in files))
for p in files:
    rows = sum(bool(line) and not line.startswith('#') for line in p.read_text().splitlines())
    print(p.name, rows)
PY
```

```text
TSV files: 45
Bigint files: 24
arith.tsv 14894
bigint_arith.tsv 769
bigint_combinat.tsv 221
bigint_counts.tsv 227
bigint_digits.tsv 844
bigint_factor.tsv 1106
bigint_families.tsv 30
bigint_family_bounds.tsv 718
bigint_family_counts.tsv 139
bigint_family_nth.tsv 70
bigint_functions.tsv 197
bigint_goldbach.tsv 78
bigint_iter.tsv 43
bigint_modhelpers.tsv 51
bigint_modular.tsv 1605
bigint_moretests.tsv 266
bigint_oneint.tsv 133
bigint_predicates.tsv 2679
bigint_primality.tsv 2310
bigint_proving.tsv 273
bigint_random.tsv 25
bigint_random_proven.tsv 42
bigint_rational.tsv 44
bigint_sequences.tsv 275
bigint_sets.tsv 1582
combinat.tsv 18361
config.tsv 23
count.tsv 2518
digits.tsv 37828
factor.tsv 24358
families.tsv 15793
int.tsv 14560
iter.tsv 617
lucas.tsv 22140
modular.tsv 40034
modular_speed.tsv 7
native_top_lucky.tsv 10
primality.tsv 55795
proving_bls15_lucas.tsv 128
proving_factor_bounds.tsv 77
random.tsv 3309
rational.tsv 3156
real.tsv 817
sieve.tsv 9955
vec.tsv 8873
```

Fixture owners (literal `Load ("stem")` or fixture filename references; registered by `All_Suites`, including `Random_Suite` for `Compat_Random`):

| Fixture | Replay units |
| --- | --- |
| `arith.tsv` | `compat_arith`, `compat_int`, `compat_modular`, `compat_ranges`, `compat_totients` |
| `bigint_arith.tsv` | `compat_big_arith` |
| `bigint_combinat.tsv` | `compat_big_combinat` |
| `bigint_counts.tsv` | `compat_big_counts` |
| `bigint_digits.tsv` | `compat_big_digits` |
| `bigint_factor.tsv` | `compat_big_factor` |
| `bigint_families.tsv` | `compat_big_families` |
| `bigint_family_bounds.tsv` | `compat_big_family_bounds` |
| `bigint_family_counts.tsv` | `compat_big_family_counts` |
| `bigint_family_nth.tsv` | `compat_big_family_nth` |
| `bigint_functions.tsv` | `compat_big_functions` |
| `bigint_goldbach.tsv` | `compat_big_goldbach` |
| `bigint_iter.tsv` | `compat_big_iter` |
| `bigint_modhelpers.tsv` | `compat_big_modular` |
| `bigint_modular.tsv` | `compat_big_modular` |
| `bigint_moretests.tsv` | `compat_big_factor`, `compat_big_primality` |
| `bigint_oneint.tsv` | `compat_big_digits`, `compat_big_rational` |
| `bigint_predicates.tsv` | `compat_big_predicates` |
| `bigint_primality.tsv` | `compat_big_primality`, `compat_wide` |
| `bigint_proving.tsv` | `compat_big_proving`, `compat_proving`, `compat_random_select` |
| `bigint_random.tsv` | `compat_big_random`, `compat_random_select` |
| `bigint_random_proven.tsv` | `compat_big_random` |
| `bigint_rational.tsv` | `compat_big_rational` |
| `bigint_sequences.tsv` | `compat_big_sequences`, `compat_int` |
| `bigint_sets.tsv` | `compat_big_sets`, `compat_vec` |
| `combinat.tsv` | `compat_big_native_wide`, `compat_combinat`, `compat_digits`, `compat_none_shapes`, `compat_ranges` |
| `config.tsv` | `compat_config_memfree`, `compat_int` |
| `count.tsv` | `compat_count`, `compat_none_shapes` |
| `digits.tsv` | `compat_big_native_wide`, `compat_digits` |
| `factor.tsv` | `compat_big_factor`, `compat_factor`, `compat_factor_classes`, `compat_wide` |
| `families.tsv` | `compat_families`, `compat_powers`, `compat_ranges` |
| `int.tsv` | `compat_int` |
| `iter.tsv` | `compat_iter`, `compat_iter_ranges` |
| `lucas.tsv` | `compat_lucas` |
| `modular.tsv` | `compat_big_modular`, `compat_modular`, `compat_wide` |
| `modular_speed.tsv` | `compat_modular_speed` |
| `native_top_lucky.tsv` | `compat_top_lucky` |
| `primality.tsv` | `compat_primality` |
| `proving_bls15_lucas.tsv` | `compat_proving` |
| `proving_factor_bounds.tsv` | `compat_proving` |
| `random.tsv` | `compat_none_shapes`, `compat_random`, `compat_random_select` |
| `rational.tsv` | `compat_big_native_wide`, `compat_none_shapes`, `compat_range_helpers`, `compat_ranges`, `compat_rational` |
| `real.tsv` | `compat_big_native_wide`, `compat_real` |
| `sieve.tsv` | `compat_big_native_wide`, `compat_sieve` |
| `vec.tsv` | `compat_vec` |

Replay counters from the gate will be inserted here.

Counter interpretation: `big-foundation*` exercises synthetic accounting rather than fixture coverage; `big-arith` and its subgroup counters overlap `big-arith-all`. Duplicate `Compat_Arith` and `Compat_Modular` registrations repeat their counts. Other counters cover selected function families or combine several files. A skipped native row can be replayed by a bigint unit. Consequently the raw lines alone cannot establish unique replayed/skipped totals for every fixture. Missing per-file counters remain an audit limitation, not zero skips.


Skip classes identified in the existing replay code (native-tier exclusions can overlap rows replayed by Big units):

| Class | Files / units | Reason or replacement check |
| --- | --- | --- |
| Native range / signed input / wide result | native fixture families, `Compat_Wide`, Big replay units | U64/U128 or subtype boundary; bigint replays cover selected exclusions, native optional overflow is checked as undefined. |
| Trial-factor budget | `factor.tsv`, `Compat_Factor` | Least factor above 1,000,000 with no earlier limit stop; composite wheel walk exceeds the replay budget. |
| Exact power-count budget | `families.tsv`, `Compat_Powers` | Exact prime-power count above 10^8 or nth index above 10^6. |
| Native power domain / successor exhaustion / saturation | `families.tsv`, `Compat_Powers` | Outside Power_Domain; successor beyond U64; approximation index beyond Max_Perfect_Power_Index. |
| Floating-point bound differences | `families.tsv`, `Compat_Powers` / `Compat_Families` | Two prime-power bounds at U64'Last; Li endpoints and approximation spellings use tolerance or alternate checks. |
| Abundance XS signed wrap | `arith.tsv:8419`, `Compat_Arith` | Upstream finding 2; exact signed result asserted. |
| Tau_Above_U64 | `arith.tsv`, `Compat_Arith` | Native Ramanujan tau result width. |
| Frobenius wrapper / delicate-prime fallback | `primality.tsv`, `Compat_Primality` | Successful Perl bigint wrapper rows exceed the native API; delicate-prime sentinel -1 is undefined natively. |
| Iterator bigint successor | `iter.tsv`, `Compat_Iter` | Unrepresentable ERROR inputs, streams crossing U64, constructor rows and bigint successors; Big.Iter checks unbounded cases. |
| Combinatorial subtype / contract limits | `combinat.tsv`, `Compat_Combinat` | Signed inputs, invalid Stirling kind, permutation length/index bounds, integer-complexity and Frobenius limits; Big units cover selected signed/wide rows. |
| Rational native domain | `rational.tsv`, `Compat_Rational` | Native result overflow, bigint Stern–Brocot traversal, and next_farey denominator outside F_N. |
| Perl scalar spelling | `vec.tsv`, `Compat_Vec` | Leading-zero spelling retained by XS but canonicalized by Big_Integer; finding 5. Reference-array examples in Perl are not integer fixtures. |
| Sorted/unique set arguments | `bigint_sets.tsv`, `Compat_Big_Sets` | 52 skips: the oracle assumes sorted, unique set inputs; the Ada set interface normalizes inputs. |
| PP false as empty string | `bigint_primality.tsv`, `Compat_Big_Primality` | Empty false result differs from numeric 0; correct value asserted. |
| PP binomialmod ERROR | `bigint_modular.tsv`, `Compat_Big_Modular` | 34 rows, upstream finding 8; exact modular binomial checked independently. |
| PP root overflow | `bigint_modular.tsv:294,295,438,439`, `Compat_Big_Modular` | 4 rows, finding 19; correct roots checked for validity and completeness. |
| XS perfect-power formula | `bigint_family_bounds.tsv`, `Compat_Big_Family_Bounds` | 3 rows, xs-calls-perfect_powers.c-up-to-the-native-index; native result checked. |
| XS prime counting of U64 roots | same | 42 rows, xs-prime_count-of-u64-roots-is-c-not-pure-perl; native value / 12-digit agreement checked. |
| XS Ei implementation | same | 10 rows, xs-ei-of-real.c-not-pure-perl; 12-digit agreement checked. |
| XS lucky search | same | 4 rows, xs-nth_lucky-of-lucky_numbers.c-below-2**64; search definition checked. |
| Powerful algorithm bound | `bigint_family_nth.tsv`, `Compat_Big_Family_Nth` | Range roots above Powerful_Root_Limit or the package's reported bound; each skipped row prints its reason. |
| Digit length contract | `bigint_digits.tsv`, `Compat_Big_Digits` | Length above Digit_Operations.Bigints contract limit. |
| Decimal exponent contract | same | toint exponent >= 39 rejected by the existing Bigints implementation. |
| Bignum_Limit | `bigint_proving.tsv`, `Compat_Big_Proving` | Standard big-integer storage limit (6432 bits), printed by row. |
| Approx_Differs | `real.tsv:488,490`, `Compat_Big_Native_Wide` | Last digits differ; relative agreement within 10^-9 checked. |

These classes describe the inspected replay exclusions; they are not a claim that every row omitted by every historical test has a runtime skip counter. The runtime skip lines below provide the available row-specific evidence.

## 3. Export inventory

```sh
python3 -I - <<'PY'
from pathlib import Path
from collections import Counter
import re, runpy
ns = runpy.run_path('tools/status.py')
generated, changed = ns['render'](Path('STATUS.md'), Path('src'))
pattern = r'^- \[([^]]+)\] `([^`]+)` -> `([^`]+)`(.*)$'
for label, text in [('tracked', Path('STATUS.md').read_text()), ('generated', generated)]:
    rows = re.findall(pattern, text, re.M)
    print(label, dict(Counter(row[0] for row in rows)))
print('newly ticked:', ', '.join(changed))
PY
```

Output:

```text
tracked {'x': 371, ' ': 56, '-': 1}
generated {'x': 427, '-': 1}
newly ticked: bitand, bitandnot, bitclear, bitflip, bitnot, bitor, bitscan0, bitscan1, bitset, bittest, bitxor, cheb_factor, drand, entropy_bytes, factor_exp, foralmostprimes, forcomp, forderange, fordivisors, formultiperm, foroddcomposites, forsemiprimes, forsetproduct, forsquarefree, forsquarefreeint, irand32, irand64, is_almost_prime, is_omega_prime, is_provable_prime_with_cert, is_semiprime, is_square_free, miller_rabin_random, prime_bigomega, prime_iterator_object, prime_omega, prime_signature, print_primes, rand, random_factored_integer, random_strong_prime, randperm, setbinop, shuffle, srand, vecall, vecany, vecfirst, vecfirstidx, vecnone, vecnotall, vecpairwise, vecreduce, vecsample, vecslide, vecwindow
```

All 56 tracked unticked names listed above are stale generated ticks: their public Ada declarations exist and the render changes them to `[x]`. This is the reason for every unticked name in tracked STATUS.md. The generated inventory has 427 ticked names, no open names, and one `[-]` row: `is_higgs_prime -> Is_Higgs_Prime`, absent from MPU 0.75 exports. Ticks establish declarations, not behavioral equivalence. The factory owns the tracked regeneration.

## 4. Big-integer packages and fixture owners

Actual declarations take precedence over the older layout comments in `math_prime_util-big.ads` (for example, `Big.Counts` exists). Digits use `Math_Prime_Util.Digit_Operations.Bigints`; sets use the existing `Math_Prime_Util.Vec`.

```sh
rg -N '^ *package Math_Prime_Util[.]Big' src/math_prime_util-big*.ads
```

Output (declaration names, paths omitted):

```text
Math_Prime_Util.Big.Arith
Math_Prime_Util.Big.Combinat
Math_Prime_Util.Big.Counts
Math_Prime_Util.Big.Factor
Math_Prime_Util.Big.Families
Math_Prime_Util.Big.Family_Bounds
Math_Prime_Util.Big.Family_Counts
Math_Prime_Util.Big.Family_Nth
Math_Prime_Util.Big.Fixed
Math_Prime_Util.Big.Functions
Math_Prime_Util.Big.Goldbach
Math_Prime_Util.Big.Iter
Math_Prime_Util.Big.Modular
Math_Prime_Util.Big.Predicates
Math_Prime_Util.Big.Primality
Math_Prime_Util.Big.Proving.EC_Affine
Math_Prime_Util.Big.Proving
Math_Prime_Util.Big.Random
Math_Prime_Util.Big.Rational
Math_Prime_Util.Big.Sequences
Math_Prime_Util.Big
```

The fixture-to-unit mapping is obtained with:

```sh
python3 -I - <<'PY'
from pathlib import Path
sources = {p.stem: p.read_text() for p in Path('tests/src').glob('compat*.adb')}
for fixture in sorted(Path('tests/fixtures').glob('bigint_*.tsv')):
    print(fixture.name, ', '.join(name for name, text in sorted(sources.items()) if fixture.name in text))
PY
```

Output:

```text
bigint_arith.tsv compat_big_arith
bigint_combinat.tsv compat_big_combinat
bigint_counts.tsv compat_big_counts
bigint_digits.tsv compat_big_digits
bigint_factor.tsv compat_big_factor
bigint_families.tsv compat_big_families
bigint_family_bounds.tsv compat_big_family_bounds
bigint_family_counts.tsv compat_big_family_counts
bigint_family_nth.tsv compat_big_family_nth
bigint_functions.tsv compat_big_functions
bigint_goldbach.tsv compat_big_goldbach
bigint_iter.tsv compat_big_iter
bigint_modhelpers.tsv compat_big_modular
bigint_modular.tsv compat_big_modular
bigint_moretests.tsv compat_big_factor, compat_big_primality
bigint_oneint.tsv compat_big_digits, compat_big_rational
bigint_predicates.tsv compat_big_predicates
bigint_primality.tsv compat_big_primality, compat_wide
bigint_proving.tsv compat_big_proving, compat_proving, compat_random_select
bigint_random.tsv compat_big_random, compat_random_select
bigint_random_proven.tsv compat_big_random
bigint_rational.tsv compat_big_rational
bigint_sequences.tsv compat_big_sequences, compat_int
bigint_sets.tsv compat_big_sets, compat_vec
```

These are source references; replay counters and exclusions are in part 2. A file can have more than one replay unit.

## 5. Verification, performance and mutation measurements

The following commands extract the committed measurements; these are historical records, not fresh benchmark or mutation runs:

```sh
sed -n '1,14p' docs/verification.md
sed -n '48,72p' docs/performance.md
sed -n '23,46p' docs/mutation-testing.md
```

Output (measurement lines):

```text
No real proof and no real coverage was measured.
GNATprove and GNATcoverage are not installed; proof counts and per-package coverage are not measured.
Coverage targets: statement >= 95%, decision >= 90%; achieved values unavailable.
Workload                 Ada seconds   Perl XS seconds   Ada/Perl
is_prime                 0.541383022   0.809909280       0.668
bpsw                     0.152676330   0.122482685       1.247
next_prime               4.512025693   0.343788493      13.124
prime_count_1e10          0.046746757   0.006445639       7.252
prime_count_1e12          0.526662383   0.101196995       5.204
nth_prime                0.078267417   0.011462225       6.828
factor_semiprime         16.553533868  10.978746398      1.508
factor_small             0.029619948   0.025009623       1.184
Original gate seconds: 242 (474 tests, green)
Final gate seconds: 241 (482 tests, green)
Mutation: Math_Prime_Util.Intmont, 2026-11-28, GNAT 16.1.0, 444 seconds
attempted: 41; noncompiling: 0; counted: 41
killed: 39 (38 test failures, 1 timeout); survived: 2
Score: 39/41 (95.1%)
Survivors: intmont.adb:23:16 and :23:21; both equivalent fifth Newton steps.
```

The performance host was trillian, Xeon E5-2650 v4, shared load 21–35 on 48 threads; all eight checksums matched MPU 0.75 XS. Five ratios exceed the 1.5x target, including `factor_semiprime` at 1.508. The historical gate timings used different cache/load conditions and do not prove a speed change. The proof/coverage script tests use stand-ins and do not establish proof or coverage. GNATdoc, formatter and gnatcheck also await installed tools. See the source documents for invocation details and survivor reasoning.

## 6. Owner release work

Read-only release evidence:

```sh
rg -n 'version =|licenses =' alire.toml
rg -n 'publish|token|Tag|Index CI|Crate visible' STATUS.md
sed -n '1,18p' NOTICE
```

Output (selected lines, with line numbers omitted):

```text
version = "0.1.0-dev"
licenses = "GPL-1.0-or-later OR Artistic-1.0-Perl"
[ ] GitHub personal access token (scope repo) created and ready for alr publish
[ ] Tag v0.1.0 pushed to GitHub; alire.toml version equals the tag
[ ] alr publish run; draft PR against alire-project/alire-index opened
[ ] Index CI green; PR marked ready; maintainers merge
[ ] Crate visible at Alire and alr get works from a clean directory
This work is a derivative of Math::Prime::Util (MPU) 0.75,
Copyright (c) 2011-2026 Dana Jacobsen <dana@acm.org>.
It is distributed under the same terms as MPU and Perl itself.
Statement of changes: algorithms translated into Ada, with changes to types, error handling and structure.
```

The owner supplies the publish token outside the repository, chooses the release version/tag, runs the release checks and `alr publish`, and follows the index submission through acceptance. The manifest is currently a development version, not `0.1.0`. The owner must also confirm Alire acceptance of the dual licence expression and retain the licence/permission record for derivative and third-party material listed in NOTICE. NOTICE records attribution and the statement of changes; it does not establish a separate permission grant or MPU endorsement. No token was inspected, no release tag was created, and no publish operation was run. Proof, coverage and documentation tool installation and validation remain owner/connected-host work as recorded in PLAN.md.
