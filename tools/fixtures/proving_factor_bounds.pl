# Fixture family `proving_factor_bounds`: BLS3 and Pocklington certificates for
# primes in the native U64 range, with MPU's own verify_prime verdict
# (1 accepted, 0 refused). Replayed by tests/src/compat_proving.adb.
#
# Oracle: MPU 0.75 verify_prime (PrimalityProving.pm _verify_bls3 and
# _verify_pock). The inputs come from a fixed linear congruential generator,
# so the file is the same on every host. Every certificate is well formed, so
# a 0 row is a failed proof (a factored-part bound, a witness, or Q).
#
# Certificates are multi-line text with spaces. In the args column a space is
# written as `~` and a newline as `|`; the replay test decodes them.
use strict; use warnings;

my $pfb_lcg = 20_261_128;
sub _pfb_chunk32 {
  $pfb_lcg = ($pfb_lcg * 1_664_525 + 1_013_904_223) % 4_294_967_296;
  return $pfb_lcg;
}

# A Math::BigInt with exactly $bits bits (top bit set).
sub _pfb_big {
  my $bits = shift;
  my $n = Math::BigInt->new(0);
  for (my $have = 0; $have < $bits; $have += 32) { $n = ($n << 32) + _pfb_chunk32(); }
  $n = $n % (Math::BigInt->new(1) << $bits);
  return $n | (Math::BigInt->new(1) << ($bits - 1));
}

sub _pfb_next_prime { return Math::BigInt->new(next_prime("" . shift)); }
sub _pfb_prime { return _pfb_next_prime(_pfb_big(shift) | 1); }
sub _pfb_enc { my $s = shift; $s =~ s/ /~/g; $s =~ s/\n/\|/g; return $s; }

my $_pfb_two64 = Math::BigInt->new(1) << 64;

# (n, q) with n = m * q + 1 prime, n < 2^64, q a prime of about $qbits bits.
sub _pfb_nq {
  my ($m, $qbits) = @_;
  my $q = _pfb_prime($qbits);
  while (1) {
    my $n = $m * $q + 1;
    return ($n, $q) if $n < $_pfb_two64 && is_prime("$n");
    $q = _pfb_next_prime($q);
  }
}

# A witness for BLS3 as _verify_bls3 tests it, or 2 when none is found.
sub _pfb_a3 {
  my ($n, $m) = @_;
  for my $a (2 .. 2000) {
    my $t = Math::BigInt->new($a);
    next unless $t->copy->bmodpow(($n - 1) / 2, $n) == $n - 1;
    next unless $t->copy->bmodpow($m / 2, $n) != $n - 1;
    return $a;
  }
  return 2;
}

# A witness for Pocklington as _verify_pock tests it, or 2 when none is found.
sub _pfb_ap {
  my ($n, $m) = @_;
  for my $a (2 .. 2000) {
    my $t = Math::BigInt->new($a);
    next unless $t->copy->bmodpow($n - 1, $n) == 1;
    next unless Math::BigInt::bgcd($t->copy->bmodpow($m, $n) - 1, $n) == 1;
    return $a;
  }
  return 2;
}

# A quadratic residue: a^((n-1)/2) = 1 mod n.
sub _pfb_residue {
  my $n = shift;
  for my $a (2 .. 2000) {
    return $a if Math::BigInt->new($a)->bmodpow(($n - 1) / 2, $n) == 1;
  }
  return 4;
}

sub _pfb_cert {
  my ($n, $type, @lines) = @_;
  return "[MPU - Primality Certificate]\nVersion 1.0\n\nProof for:\nN $n\n\nType $type\n" . join('', map { "$_\n" } @lines);
}

sub _pfb_row {
  my ($fh, $cert) = @_;
  my @r = eval { verify_prime($cert) };
  my $res = $@ ? 'ERROR' : (!@r || !defined $r[0] || !$r[0]) ? 0 : 1;
  print $fh join("\t", 'verify_prime', _pfb_enc($cert), $res), "\n";
}

# The three standard lines of a proof block.
sub _pfb_nqa { my ($n, $q, $a) = @_; return ("N $n", "Q $q", "A $a"); }

sub gen_proving_factor_bounds {
  my ($fh) = @_;

  print $fh "# BLS3, n - 1 = m * q: 2q + 1 > floor(sqrt(n)), a^((n-1)/2) = -1, a^(m/2) != -1.\n";
  for my $spec ([2, 61], [4, 60], [6, 58], [10, 56], [2, 30], [4, 20], [6, 40]) {
    my ($m, $bits) = @$spec;
    my ($n, $q) = _pfb_nq($m, $bits);
    my $a = _pfb_a3($n, $m);
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, $a)));
    # Same proof read as Pocklington; the type name is not case sensitive.
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, $a)));
    next unless $m == 4;
    _pfb_row($fh, _pfb_cert($n, 'bls3', "q $q", "a $a", "n $n"));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', "A " . ($a - $n), "Q $q", "N $n"));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', "N $n", "Q   $q", "A $a"));
  }

  print $fh "# BLS3 factored part near the bound: n = m * q + 1 with m near 4q.\n";
  {
    my $q = _pfb_prime(30);
    my $count = 0;
    for my $k (-40 .. 40) {
      my $m = 4 * $q + 2 * $k;
      my $n = $m * $q + 1;
      next unless $n < $_pfb_two64 && is_prime("$n");
      _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, _pfb_a3($n, $m))));
      last if ++$count >= 8;
    }
  }

  print $fh "# BLS3 factored part too small: 2q + 1 <= floor(sqrt(n)) with a valid witness.\n";
  for my $spec ([34, 30], [36, 26], [40, 22]) {
    my ($mbits, $qbits) = @$spec;
    my $m = (_pfb_big($mbits) >> 1) << 1;
    my ($n, $q) = _pfb_nq($m, $qbits);
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, _pfb_a3($n, $m))));
  }

  print $fh "# BLS3 witness and Q failures.\n";
  {
    my ($n, $q) = _pfb_nq(6, 58);
    my $a = _pfb_a3($n, 6);
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, 1)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, 0)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, $n - 1)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, $n + $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, _pfb_residue($n))));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q + 2, $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, 3 * $q, $a)));      # composite Q, odd, divides n - 1
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, 2 * $q, $a)));      # even Q
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, -$q, $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, 1, $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $n - 1, $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $n, $a)));
  }

  print $fh "# Pocklington, n - 1 = m * q: m even, m < q, a^(n-1) = 1, gcd(a^m - 1, n) = 1.\n";
  for my $spec ([2, 62], [4, 60], [8, 59], [100, 50], [1000, 45], [30, 20]) {
    my ($m, $bits) = @$spec;
    my ($n, $q) = _pfb_nq($m, $bits);
    my $a = _pfb_ap($n, $m);
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, $a)));
    _pfb_row($fh, _pfb_cert($n, 'BLS3', _pfb_nqa($n, $q, $a)));
    next unless $m == 100;
    _pfb_row($fh, _pfb_cert($n, 'POCKLINGTON', "A $a", "N $n", "Q $q"));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', "N $n", "Q $q", "A " . ($a + $n)));
  }

  print $fh "# Pocklington factored part at the bound: n = q * (q - 1) + 1 and q * (q + 1) + 1.\n";
  {
    my $q = _pfb_prime(31);
    my $count = 0;
    while ($count < 6) {
      for my $m (map { $q + $_ } (-1, 1)) {
        my $n = $m * $q + 1;
        next unless $n < $_pfb_two64 && is_prime("$n");
        _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, _pfb_ap($n, $m))));
        $count++;
      }
      $q = _pfb_next_prime($q);
    }
  }

  print $fh "# Pocklington factored part too small: m > q with a valid witness.\n";
  for my $spec ([40, 20], [34, 30], [30, 33]) {
    my ($mbits, $qbits) = @$spec;
    my $m = (_pfb_big($mbits) >> 1) << 1;
    my ($n, $q) = _pfb_nq($m, $qbits);
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, _pfb_ap($n, $m))));
  }

  print $fh "# Pocklington witness and Q failures.\n";
  {
    my ($n, $q) = _pfb_nq(6, 58);
    my $a = _pfb_ap($n, 6);
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, 1)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, 0)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, $n - 1)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, $n)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, $n + $a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q, -$a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $q + 2, $a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, 3 * $q, $a)));  # composite Q, M = 2
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, 2 * $q, $a)));  # M = 3 is odd
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, -$q, $a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, 1, $a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $n - 1, $a)));
    _pfb_row($fh, _pfb_cert($n, 'Pocklington', _pfb_nqa($n, $n, $a)));
    # An odd m: n - 1 = 5 * q with q prime is impossible for odd n, so use a composite n.
    my $c = 5 * $q + 1;
    _pfb_row($fh, _pfb_cert($c, 'Pocklington', _pfb_nqa($c, $q, 2)));
  }

  print $fh "# Composite N.\n";
  {
    my ($n, $q) = _pfb_nq(4, 40);
    my $c = $n + 2;
    $c += 2 while is_prime("$c");
    _pfb_row($fh, _pfb_cert($c, 'BLS3', _pfb_nqa($c, $q, 2)));
    _pfb_row($fh, _pfb_cert($c, 'Pocklington', _pfb_nqa($c, $q, 2)));
  }
}
1;
