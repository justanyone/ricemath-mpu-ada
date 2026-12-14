#!/bin/sh
# Manual comparison only; --compare accepts benchmark result records offline.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
if [ "${1:-}" = "--compare" ]; then
  exec python3 "$root/tools/bench_compare.py" "$@"
fi
case "${1:-}" in
  ""|--smoke) ;;
  *) echo "usage: $0 [--smoke | --compare ADA_RESULTS PERL_RESULTS]" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || exit 2
cd "$root"
# Fail before sourcing if bootstrap would be needed: benchmarks never download.
perl -I"$root/.perl-local/lib/perl5" -Mlocal::lib="$root/.perl-local" \
  -MMath::Prime::Util -e '
    $Math::Prime::Util::VERSION eq "0.75" &&
    Math::Prime::Util::prime_get_config()->{xs} or die "MPU 0.75 XS required\n";
  ' || { echo "Install project-local MPU 0.75 XS before benchmarking" >&2; exit 2; }
. "$root/tools/perl-env.sh"
exec python3 "$root/tools/bench_compare.py" "$@"
