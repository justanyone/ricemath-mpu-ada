# Fixture family `modular_speed`: native Modular inputs whose run time the reference algorithms bound
# (rootmod.c factors the modulus once, factmod.c splits binomialmod by Lucas, znlog.c uses Pollard rho
# for a large prime order). The rows are kept apart from modular.tsv so that its rows and line numbers
# stay as they are. An empty list result is written as "undef", as in modular.pl.
use strict; use warnings;

sub gen_modular_speed {
  my $fh = shift;

  # ---- roots modulo N = 4294966337 * 4294966657 (rootmod.c: _rootmod_composite1, allrootmod)
  my $n = "18446737210352425409";
  emit($fh, 'sqrtmod', [3, $n], sub { sqrtmod(3, $n) });
  emit($fh, 'rootmod', [3, 3, $n], sub { rootmod(3, 3, $n) });
  emit($fh, 'allsqrtmod', [3, $n], sub { allsqrtmod(3, $n) });
  emit($fh, 'allrootmod', [1, 32, $n], sub { allrootmod(1, 32, $n) });

  # ---- binomialmod (2p-1, p-1, p) for a prime p (factmod.c: _binomial_lucas_mod_prime)
  for my $p (68719476767, 1099511627791) {
    my $nn = 2 * $p - 1;
    my $k = $p - 1;
    emit($fh, 'binomialmod', [$nn, $k, $p], sub { binomialmod($nn, $k, $p) });
  }

  # ---- znlog with the large prime order (P-1)/2 (znlog.c: znlog_solve, dlp_prho)
  emit($fh, 'znlog', ["2431455548873162", 5, "4503599627372423"],
       sub { znlog("2431455548873162", 5, "4503599627372423") });
}

1;
