#!/bin/sh
# Release archive check (offline): `tools/check_archive.sh [rev]` (default HEAD).
# Archives the committed tree with `git archive --format=tar.gz` (the .gitattributes rules apply),
# lists it with `tar -t`, prints the archive size in bytes, and fails when the archive holds a path under
# reference/, holds no tests/fixtures path (the crate tests need them), or is larger than the limit.
# Limit: MPUADA_ARCHIVE_LIMIT bytes (default 5000000). MPUADA_REPO selects another repository (tests use it).
# Exit 0 = pass, 1 = check failed, 2 = the archive could not be made.
limit=${MPUADA_ARCHIVE_LIMIT:-5000000}
rev=${1:-HEAD}
cd "${MPUADA_REPO:-$(dirname "$0")/..}" || exit 2
tmp=$(mktemp "${TMPDIR:-/tmp}/mpuada-archive.XXXXXX") || exit 2
trap 'rm -f "$tmp"' EXIT
git archive --format=tar.gz "$rev" >"$tmp" || { echo "archive: git archive failed for $rev"; exit 2; }
size=$(wc -c <"$tmp" | tr -d ' ')
listing=$(tar -tzf "$tmp") || { echo "archive: tar -t failed"; exit 2; }
refs=$(printf '%s\n' "$listing" | grep -c '^reference/')
fixtures=$(printf '%s\n' "$listing" | grep -c '^tests/fixtures/.')
echo "archive: size $size bytes (limit $limit)"
echo "archive: reference/ paths: $refs"
echo "archive: tests/fixtures paths: $fixtures"
rc=0
if [ "$refs" -ne 0 ]; then echo "archive: red: reference/ is in the archive"; rc=1; fi
if [ "$fixtures" -eq 0 ]; then echo "archive: red: tests/fixtures is not in the archive"; rc=1; fi
if [ "$size" -gt "$limit" ]; then echo "archive: red: size above the limit"; rc=1; fi
[ "$rc" -eq 0 ] && echo "archive: green"
exit $rc
