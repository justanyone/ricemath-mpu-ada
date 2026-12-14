#!/bin/sh
# SPARK proof: run GNATprove at level 2 over every unit that has SPARK_Mode => On.
# Prints the proved-check count, the unproved-check count and the package count.
# Exit 0 = all checks proved; 1 = a check is unproved or GNATprove failed;
# 2 = GNATprove is not installed (prints "tool missing: gnatprove"; no download).
# Limit: 600 s per package (timeout scales with the package count).
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
if command -v gnatprove >/dev/null 2>&1; then
  run=""
elif command -v alr >/dev/null 2>&1 \
  && alr -n exec -- sh -c 'command -v gnatprove' >/dev/null 2>&1; then
  run="alr -n exec --"
else
  echo "tool missing: gnatprove"
  exit 2
fi
if command -v rg >/dev/null 2>&1; then
  files=$(rg -l 'SPARK_Mode => On' src | sort)
else
  files=$(grep -rl 'SPARK_Mode => On' src | sort)
fi
if [ -z "$files" ]; then
  echo "prove: no SPARK units under src"
  exit 1
fi
packages=$(for f in $files; do basename "$f" | sed 's/\.ad[sb]$//'; done | sort -u | wc -l)
units=$(for f in $files; do basename "$f"; done)
out=$(mktemp "${TMPDIR:-/tmp}/mpuada-prove.XXXXXX") || exit 2
rc=0
# shellcheck disable=SC2086
timeout $((600 * packages)) $run nice -n 10 gnatprove -P math_prime_util.gpr \
  --level=2 --report=all -j2 -u $units >"$out" 2>&1 || rc=$?
tail -n 40 "$out"
proved=$(grep -c ': info: .* proved' "$out" || true)
unproved=$(grep -c -E ': (low|medium|high): ' "$out" || true)
rm -f "$out"
echo "prove: proved checks: $proved"
echo "prove: unproved checks: $unproved"
echo "prove: packages: $packages"
if [ "$rc" -ne 0 ] || [ "$unproved" -ne 0 ]; then
  echo "prove: red (gnatprove exit $rc)"
  exit 1
fi
echo "prove: green"
