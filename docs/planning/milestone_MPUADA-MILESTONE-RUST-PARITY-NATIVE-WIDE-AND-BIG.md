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

Independent replay command (fresh run after the green gate; output filtered in memory, never read from a logfile):

```sh
cd tests && nice -n 10 ./bin/test_runner
```

Output (all replay counter lines, row summaries and AUnit verdict; non-counter progress lines omitted):

```text
replay compat_ranges replayed=2506 skipped=9
replay compat_range_helpers replayed=31 skipped=0
replay big-foundation replayed=2 skipped=1
replay big-foundation-empty replayed=0 skipped=0
replay big-foundation-invalid replayed=1 skipped=1
replay big-foundation-invalid replayed=4 skipped=0
replay big-foundation-invalid replayed=2147483647 skipped=1
replay big-modular replayed=130 skipped=0
replay big-euclidean replayed=105 skipped=0
replay big-symbols replayed=94 skipped=0
replay big-arith replayed=329 skipped=0
replay big-arith-all replayed=769 skipped=0
replay compat_big_primality replayed=2545 skipped=5
replay compat_big_factor replayed=1132 skipped=0
replay compat_big_iter replayed=43 skipped=0
replay compat_big_functions replayed=197 skipped=0
replay compat_big_predicates replayed=2679 skipped=0
replay compat_big_goldbach replayed=78 skipped=0
replay compat_big_sets replayed=1530 skipped=52
replay compat_big_counts replayed=227 skipped=0
replay compat_big_family_counts replayed=139 skipped=0
replay compat_big_family_nth replayed=70 skipped=0
replay compat_big_family_bounds replayed=659 skipped=59
replay compat_big_rational replayed=44 skipped=0
replay compat_big_families replayed=30 skipped=0
replay compat_big_combinat replayed=221 skipped=0
replay compat_big_digits replayed=885 skipped=92
replay compat_big_sequences replayed=275 skipped=0
rows foundation bigint_modular=589 bigint_modhelpers=18
rows wide Big.Arith=3568 Big.Modular=2667 excluded_u64=371
rows roots bigint_modular=556 bigint_modhelpers=30 wide_modular=22 excluded_u64=1100
rows composite40 sqrtmod=36 rootmod=46 skipped=0
rows groups bigint_modular=422 bigint_modhelpers=3 wide_modular=7
rows wide modular.tsv total=1290 replayed=1290 skipped=0
rows composite40 znlog=0 znorder=16 skipped=0
rows composite20 znlog=9 znorder=64 skipped=0
replay compat_big_modular replayed=7882 skipped=38
replay compat_big_native_wide replayed=558 skipped=2
replay compat_big_random replayed=66 skipped=1
skip classes Bignum_Limit=0
replay compat_big_proving replayed=273 skipped=0
replay compat_random replayed=737 skipped=798
replay compat_top_lucky replayed=10 skipped=0
replay compat_iter replayed=50 skipped=22
replay compat_config replayed=23 skipped=0
replay compat_config_memfree config_assertions_ignored replayed=23 skipped=0
replay compat_arith euler_phi replayed=24 skipped=0
replay compat_arith moebius replayed=23 skipped=0
replay compat_arith replayed=189 skipped=68
replay compat_modular replayed=5155 skipped=550
replay compat_combinat replayed=401 skipped=2
replay compat_sieve replayed=2095 skipped=22
replay compat_digits replayed=571 skipped=95
replay compat_rational replayed=24 skipped=2
replay compat_modular replayed=5155 skipped=550
replay compat_real replayed=255 skipped=17
replay compat_factor replayed=445 skipped=3
replay compat_random replayed=737 skipped=798
replay compat_factor_classes replayed=2265 skipped=9
replay compat_arith euler_phi replayed=24 skipped=0
replay compat_arith moebius replayed=23 skipped=0
replay compat_arith replayed=189 skipped=68
replay Compat_Powers replayed=5258 skipped=18
replay Compat_Proving replayed=14 skipped=130
replay bigint_primality replayed= 198 skipped= 186
replay factor replayed= 33 skipped= 19
replay pisano_period replayed= 194 skipped= 0
replay compat_none_shapes replayed=1237 skipped=76
Total Tests Run:   649
Successful Tests:  649
Failed Assertions: 0
Unexpected Errors: 0
exit 0
```

Named runtime skip reasons (line numbers normalized; count is printed occurrences, not unique fixture rows):

```text
34 x named skip bigint_modular.tsv:<row> binomialmod finding 8 of docs/upstream-findings.md: Math::BigInt bnok fails in PP.pm; the exact binomial modulo m is asserted
1 x skip Approx_Differs real.tsv:<row> nth_prime_approx got 870566678483616000000 oracle 870566678483615000000
1 x skip Approx_Differs real.tsv:<row> prime_count_approx got 2220819602556027016 oracle 2220819602556027015
45 x skip bigint_digits.tsv:<row> todigits: length above the Digit_Operations.Bigints contract limit 128
45 x skip bigint_digits.tsv:<row> todigitstring: length above the Digit_Operations.Bigints contract limit 128
2 x skip bigint_digits.tsv:<row> toint: toint with a decimal exponent of 39 or more, which Digit_Operations.Bigints.Toint does not accept
2 x skip bigint_family_bounds.tsv:<row> lucky_count_approx xs-nth_lucky-of-lucky_numbers.c-below-2**64
2 x skip bigint_family_bounds.tsv:<row> lucky_count_lower xs-nth_lucky-of-lucky_numbers.c-below-2**64
1 x skip bigint_family_bounds.tsv:<row> nth_perfect_power_approx xs-calls-perfect_powers.c-up-to-the-native-index
1 x skip bigint_family_bounds.tsv:<row> nth_perfect_power_lower xs-calls-perfect_powers.c-up-to-the-native-index
1 x skip bigint_family_bounds.tsv:<row> nth_perfect_power_upper xs-calls-perfect_powers.c-up-to-the-native-index
3 x skip bigint_family_bounds.tsv:<row> nth_twin_prime_approx xs-ei-of-real.c-not-pure-perl
15 x skip bigint_family_bounds.tsv:<row> prime_power_count_approx xs-prime_count-of-u64-roots-is-c-not-pure-perl
15 x skip bigint_family_bounds.tsv:<row> prime_power_count_lower xs-prime_count-of-u64-roots-is-c-not-pure-perl
12 x skip bigint_family_bounds.tsv:<row> prime_power_count_upper xs-prime_count-of-u64-roots-is-c-not-pure-perl
7 x skip bigint_family_bounds.tsv:<row> twin_prime_count_approx xs-ei-of-real.c-not-pure-perl
2 x skip bigint_modular.tsv:<row> allsqrtmod finding 19 of docs/upstream-findings.md: PP.pm overflow gives a wrong oracle root; the correct value is asserted
2 x skip bigint_modular.tsv:<row> rootmod finding 19 of docs/upstream-findings.md: PP.pm overflow gives a wrong oracle root; the correct value is asserted
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1094033372628072863367169 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1094033372628072863367171 is at least 2**64
4 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1117456533946135408918133 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1118915063334783464456260376518773316753859543041 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1118915063334783464456260376518773316753859543043 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 11387970034628277124243382940342691078134725451816339293720158326836031481940789502826499032825724929 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 11387970034628277124243382940342691078134725451816339293720158326836031481940789502826499032825724931 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1147678473675931507423 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1147678473675931507425 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1178824299489515577613007 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 11915184168626287094230605881963674747749013444576355512047755436911555215956767686355036928379497497488292226756120113718610259265156847297570876170436609 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 11915184168626287094230605881963674747749013444576355512047755436911555215956767686355036928379497497488292226756120113718610259265156847297570876170436611 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1327524358056047527670971759665644527204056740762740521435137 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 1327524358056047527670971759665644527204056740762740521435139 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 159311055900682916646222893 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 159311055900682916646222895 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 169689802478758651711 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 169689802478758651713 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 170141183460469231731687303715884105727 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 170141183460469231731687303715884105729 is at least 2**64
5 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 18446744073709551629 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 18446744073709551631 is at least 2**64
5 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 206331016729305354883 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 2126417457160109844271062757949474268564215280865831800923879397201216597268280829635909708033005289183716328707213754369 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 2126417457160109844271062757949474268564215280865831800923879397201216597268280829635909708033005289183716328707213754371 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 21380897465847883753 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 21380897465847883755 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 24971170458154078997 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 26535006032166934963 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 282844543932854202905312686346751087349 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 282844543932854202905312686346751087351 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 2943047254954439573089 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 2943047254954439573091 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 3058901912529524160467 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 3058901912529524160469 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 307240356553577383815956208353963103179 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 307240356553577383815956208353963103181 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 335214948858333319169644354328716115969 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 335214948858333319169644354328716115971 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 34986919591692730369 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 34986919591692730371 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 41673264439620994722558902273 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 41673264439620994722558902275 is at least 2**64
5 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 42841712290260385741 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 43294562512945083586394312447 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 43294562512945083586394312449 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 4346420315774840250138779131322167 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 4346420315774840250138779131322169 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 54996663526242602233 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 54996663526242602235 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 63663963320135025660667947780414649026293393384465376126427120113712679036142678017854292437487374344398990946901337487221616505406628201420643763611127437061232591290411908814115070428793075088228353 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 63663963320135025660667947780414649026293393384465376126427120113712679036142678017854292437487374344398990946901337487221616505406628201420643763611127437061232591290411908814115070428793075088228355 is at least 2**64
5 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 72856301509304581721 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 77736556957494052546598272094434479488025267355099241783333496852830415224833 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 77736556957494052546598272094434479488025267355099241783333496852830415224835 is at least 2**64
3 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 837999015497891066937041 is at least 2**64
1 x skip bigint_proving.tsv:<row> MPUADA-BIG-PROVING-AND-RANDOM: integer 837999015497891066937043 is at least 2**64
1 x skip bigint_random.tsv:<row> random_safe_prime MPU075_PP_SAFE_INTERNAL (finding of docs/upstream-findings.md: MPU croaks, form checked)
6 x skip bigint_sets.tsv:<row> setcontains: oracle takes its set arguments as sorted and unique
27 x skip bigint_sets.tsv:<row> setinsert: oracle takes its set arguments as sorted and unique
19 x skip bigint_sets.tsv:<row> setinvert: oracle takes its set arguments as sorted and unique
1 x skip classes Bignum_Limit=0
1 x skip combinat.tsv:<row> integer_complexity n = 0 only frees the C cache; Ada has no result
1 x skip combinat.tsv:<row> is_congruent_number C croaks on a negative argument; Ada takes U64
2 x skip count.tsv:<row> nth_prime_approx above Nth_Prime_Limit; MPU gives an estimate, Checked is undefined by design
4 x skip count.tsv:<row> nth_prime_approx estimate above 1e14 needs extended precision; Checked equals the plain form
2 x skip count.tsv:<row> nth_prime_lower above Nth_Prime_Limit; MPU gives an estimate, Checked is undefined by design
4 x skip count.tsv:<row> nth_prime_lower estimate above 1e14 needs extended precision; Checked equals the plain form
4 x skip count.tsv:<row> nth_prime_upper estimate above 1e14 needs extended precision; Checked equals the plain form
2 x skip count.tsv:<row> nth_prime_upper result is wider than U64
56 x skip random.tsv:<row> urandomr Low or High is signed or wider than U64
1 x skip rational.tsv:<row> calkin_wilf_n argument is signed or wider than U64
7 x skip rational.tsv:<row> next_farey Perl fallback accepts a fraction outside F_N; C next_farey returns false for a reduced denominator above n
1 x skip rational.tsv:<row> stern_brocot_n argument is signed or wider than U64
```

Independent replay elapsed wall time: 428.23 seconds.


Per-file reconciliation of the observed counters (N / M means replayed / skipped oracle comparisons):

| Fixture | N / M | Scope / derivation |
| --- | ---: | --- |
| `arith.tsv` | 189 / 68 | **subset only**: compat_arith leftovers; phi/moebius counters separate; whole-file totals not separately reported |
| `bigint_arith.tsv` | 769 / 0 | whole file; big-arith-all (subgroups overlap) |
| `bigint_combinat.tsv` | 221 / 0 | whole file |
| `bigint_counts.tsv` | 227 / 0 | whole file |
| `bigint_digits.tsv` | 752 / 92 | whole file; combined digits/oneint counter minus 133 oneint rows; all 92 skips name bigint_digits |
| `bigint_factor.tsv` | 1106 / 0 | whole file; combined factor/moretests counter minus 26 moretests rows |
| `bigint_families.tsv` | 30 / 0 | whole file |
| `bigint_family_bounds.tsv` | 659 / 59 | whole file |
| `bigint_family_counts.tsv` | 139 / 0 | whole file |
| `bigint_family_nth.tsv` | 70 / 0 | whole file |
| `bigint_functions.tsv` | 197 / 0 | whole file |
| `bigint_goldbach.tsv` | 78 / 0 | whole file |
| `bigint_iter.tsv` | 43 / 0 | whole file |
| `bigint_modhelpers.tsv` | 51 / 0 | whole file; 18 foundation + 30 roots + 3 group rows |
| `bigint_modular.tsv` | 1567 / 38 | whole file; 589 foundation + 556 roots + 422 group comparisons; 34 binomial + 4 root skips |
| `bigint_moretests.tsv` | 266 / 0 | whole file; 240 primality + 26 factor rows, neither group skipped |
| `bigint_oneint.tsv` | 133 / 0 | whole file; 133 rows in combined digits/oneint replay (rational overlap excluded) |
| `bigint_predicates.tsv` | 2679 / 0 | whole file |
| `bigint_primality.tsv` | 2305 / 5 | whole file; combined primality/moretests counter minus 240 moretests rows; 5 empty-false skips |
| `bigint_proving.tsv` | 273 / 0 | whole file |
| `bigint_random.tsv` | 24 / 1 | whole file; combined random/proven counter minus 42 proven rows; one named PP safe-prime skip |
| `bigint_random_proven.tsv` | 42 / 0 | whole file; all 42 proven rows in combined random/proven counter |
| `bigint_rational.tsv` | 44 / 0 | whole file |
| `bigint_sequences.tsv` | 275 / 0 | whole file |
| `bigint_sets.tsv` | 1530 / 52 | whole file |
| `combinat.tsv` | 401 / 2 | **subset only**: compat_combinat selected families; whole-file totals not separately reported |
| `config.tsv` | 23 / 0 | whole file; matching counter |
| `count.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `digits.tsv` | 571 / 95 | **subset only**: compat_digits selected rows; whole-file totals not separately reported |
| `factor.tsv` | 445 / 3 | **subset only**: compat_factor selected rows; wide/factor-class counters separate; whole-file totals not separately reported |
| `families.tsv` | 5258 / 18 | **subset only**: Compat_Powers only; whole-file totals not separately reported |
| `int.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `iter.tsv` | 50 / 22 | **subset only**: compat_iter selected object rows; whole-file totals not separately reported |
| `lucas.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `modular.tsv` | 5155 / 550 | **subset only**: compat_modular basic operations; Big.Modular covers wide rows; whole-file totals not separately reported |
| `modular_speed.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `native_top_lucky.tsv` | 10 / 0 | whole file; matching counter |
| `primality.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `proving_bls15_lucas.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `proving_factor_bounds.tsv` | not reported | replay unit is listed above; no whole-file replay counter |
| `random.tsv` | 737 / 798 | **subset only**: compat_random selected families; repeated suite registration; whole-file totals not separately reported |
| `rational.tsv` | 24 / 2 | **subset only**: compat_rational leftovers; whole-file totals not separately reported |
| `real.tsv` | 255 / 17 | **subset only**: compat_real leftovers; whole-file totals not separately reported |
| `sieve.tsv` | 2095 / 22 | **subset only**: compat_sieve leftovers; whole-file totals not separately reported |
| `vec.tsv` | not reported | replay unit is listed above; no whole-file replay counter |

The bigint decompositions use the complete runtime counter lines and their source inventory assertions; all 24 N+M values equal the fixture inventory. They do not add native replays of the same rows. Whole-file N/M totals for the remaining native fixtures cannot be recovered from these reports without additional accounting instrumentation, which would change tests and is outside this documentation-only packet. Thus the stricter requested all-file accounting criterion is not established, despite the green gate and all fixture owners being present.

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
| MPU075_PP_SAFE_INTERNAL | `bigint_random.tsv`, `Compat_Big_Random` | One random_safe_prime row: PP croaks; the port checks the result form instead. |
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
