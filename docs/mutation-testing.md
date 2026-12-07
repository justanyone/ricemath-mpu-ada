# Mutation testing

Static record of one real run of `tools/mutate.py` (nightly manual tool, never part of `tools/gate.sh`).

## Package

Smallest SPARK package with an executable body: `Math_Prime_Util.Intmont` (`src/math_prime_util-intmont.ads`,
8 lines, `SPARK_Mode`; body `src/math_prime_util-intmont.adb`, 38 lines). `Math_Prime_Util.Bits` is smaller but
has no body, so it has nothing to mutate.

## Method

```
python3 -I tools/mutate.py Math_Prime_Util.Intmont
```

The tool applies five swap kinds, one token at a time, to the body: `+`/`-`, `<`/`<=`, `=`/`/=`, `and`/`or`,
and integer literals changed by plus or minus one. For each mutant it builds the library (development profile)
and the tests, runs the Compat and Prop AUnit suites chosen for the unit, and restores the original bytes
afterwards (`git diff` of `src/` was empty at the end). A failing suite or a timeout (120 seconds shared per
mutant) counts as killed; a mutant that does not compile is excluded from the score.

Date 2026-11-28, host trillian, GNAT 16.1.0, run time 444 seconds for 41 mutants.

## Results

- attempted: 41
- noncompiling: 0
- counted: 41
- killed: 39 (38 test failures and 1 timeout)
- survived: 2

Score 39/41 (95.1%).

A first run with the tool as received reported 0 of 41 killed. The cause was the suite selection:
`intmont` was mapped to the `Int` suites, which never call `Intmont.Powmod` (only `Primality` does). The
alias in `tools/mutate.py` now maps `intmont` to `primality` (`Compat_Primality`, `Prop_Primality`); the
results above are from the corrected tool.

## Survivor triage

- survivor src/math_prime_util-intmont.adb:23:16 `1 .. 4` -> `(1 - 1) .. 4`: equivalent. The loop runs five
  Newton steps instead of four; four steps already give a correct inverse modulo 2**64 from the 5-bit
  start value, and an extra step leaves it unchanged.
- survivor src/math_prime_util-intmont.adb:23:21 `1 .. 4` -> `1 .. (4 + 1)`: equivalent. Same reason: a fifth
  Newton step does not change the inverse, so no test can observe the difference.
