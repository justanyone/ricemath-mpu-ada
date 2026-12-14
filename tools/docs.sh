#!/bin/sh
# API docs: run GNATdoc over the library and report the public subprograms without a comment.
# GNATdoc writes its HTML under the project object directory (obj/, git-ignored; obj/gnatdoc by
# the GNATdoc default). Prints the number of undocumented public subprograms
# (a subprogram in a public package spec whose declaration has no comment line directly above it).
# Exit 0 = GNATdoc ran without a warning; 1 = GNATdoc failed or printed a warning;
# 2 = GNATdoc is not installed (prints "tool missing: gnatdoc"; no download).
# Prefer the Alire environment so a GNATdoc on PATH can find the pinned compiler.
# tools/gate.sh does not call this script; documentation is checked separately.
export PATH="$HOME/.local/bin:$PATH"
cd "$(dirname "$0")/.." || exit 2
if command -v alr >/dev/null 2>&1 \
  && alr -n exec -- sh -c 'command -v gnatdoc' >/dev/null 2>&1; then
  run="alr -n exec --"
elif command -v gnatdoc >/dev/null 2>&1; then
  run=""
else
  echo "tool missing: gnatdoc"
  exit 2
fi
log=$(mktemp "${TMPDIR:-/tmp}/mpuada-docs.XXXXXX") || exit 2
rc=0
# shellcheck disable=SC2086
$run nice -n 10 gnatdoc -P math_prime_util.gpr -w --output=html >"$log" 2>&1 || rc=$?
tail -n 40 "$log"
warnings=$(grep -c -i 'warning' "$log" || true)
rm -f "$log"
# Public package specs only: a file that starts a private package is left out.
undocumented=0
for f in src/*.ads; do
  if grep -q '^private package ' "$f"; then
    continue
  fi
  n=$(awk '
    /^ *(function|procedure) / && prev !~ /^ *--/ { c++ }
    { if ($0 !~ /^ *$/) prev = $0 }
    END { print c + 0 }' "$f")
  undocumented=$((undocumented + n))
done
echo "docs: undocumented public subprograms: $undocumented"
echo "docs: gnatdoc warnings: $warnings"
if [ "$rc" -ne 0 ] || [ "$warnings" -ne 0 ]; then
  echo "docs: red (gnatdoc exit $rc, $warnings warnings)"
  exit 1
fi
echo "docs: green"
