# Fixture family `proving_bls15_lucas`: BLS15 and Lucas certificates for
# primes in the native U64 range, with MPU's own verify_prime verdict
# (1 accepted, 0 refused). Replayed by tests/src/compat_proving.adb.
#
# Oracle: MPU 0.75 verify_prime (PrimalityProving.pm _verify_bls15 and
# _verify_lucas). The inputs come from a fixed linear congruential generator,
# so the file is the same on every host. Every certificate is well formed and
# its N is the header N, so a 0 row is a failed proof (a bound, a Lucas
# sequence condition, a witness, or a factor).
#
# Certificates are multi-line text with spaces. In the args column a space is
# written as `~` and a newline as `|`; the replay test decodes them.
use strict; use warnings;
my $plb_lcg = 20_261_129;
sub _plb_chunk32 {
  $plb_lcg = ($plb_lcg * 1_664_525 + 1_013_904_223) % 4_294_967_296;
  return $plb_lcg;
}
# A Math::BigInt with exactly $bits bits (top bit set).
sub _plb_big {
  my $bits = shift;
  my $n = Math::BigInt->new(0);
  for (my $have = 0; $have < $bits; $have += 32) { $n = ($n << 32) + _plb_chunk32(); }
  $n = $n % (Math::BigInt->new(1) << $bits);
  return $n | (Math::BigInt->new(1) << ($bits - 1));
}
sub _plb_next_prime { return Math::BigInt->new(next_prime("" . shift)); }
sub _plb_prime { return _plb_next_prime(_plb_big(shift) | 1); }
sub _plb_enc { my $s = shift; $s =~ s/ /~/g; $s =~ s/\n/\|/g; return $s; }
my $_plb_two64 = Math::BigInt->new(1) << 64;
sub _plb_cert {
  my ($n, $type, @lines) = @_;
  return "[MPU - Primality Certificate]\nVersion 1.0\n\nProof for:\nN $n\n\nType $type\n" . join('', map { "$_\n" } @lines);
}
sub _plb_row {
  my ($fh, $cert) = @_;
  my @r = eval { verify_prime($cert) };
  my $res = $@ ? 'ERROR' : (!@r || !defined $r[0] || !$r[0]) ? 0 : 1;
  print $fh join("\t", 'verify_prime', _plb_enc($cert), $res), "\n";
}

# ---- BLS15 (n + 1 = m * q) ----
# (n, q) with n = m * q - 1 prime, n < 2^64, q a prime of about $qbits bits.
sub _plb_nq15 {
  my ($m, $qbits) = @_;
  my $q = _plb_prime($qbits);
  while (1) {
    my $n = $m * $q - 1;
    return ($n, $q) if $n < $_plb_two64 && $n > 3 && is_prime("$n");
    $q = _plb_next_prime($q);
  }
}
# Lucas parameters (P, Q) tried by the generator, as _verify_bls15 tests them.
sub _plb_conditions {
  my ($n, $m, $p, $q) = @_;
  $n = Math::BigInt->new("$n");
  $m = Math::BigInt->new("$m");
  my $d = $p * $p - 4 * $q;
  my $jac = $d == 0 ? 0 : kronecker($d, "$n");
  my $half = ($n + 1) / 2;
  my $mh = $m / 2;
  my $vh = lucasvmod($p, $q, "$half", "$n");
  my $vm = lucasvmod($p, $q, "$mh", "$n");
  return ($d, $jac, $vh, $vm);
}
# (P, Q) pairs accepted by _verify_bls15 for n, m: D != 0, jacobi(D, n) = -1,
# V_{m/2} != 0 and V_{(n+1)/2} = 0 (mod n). Up to $limit pairs, in search order.
sub _plb_good_pq {
  my ($n, $m, $limit) = @_;
  my @out;
  for my $q (1, -1, 2, -2, 3, -3, 5, -5, 4, -4, 6, 7, -7) {
    for my $p (1 .. 40) {
      my ($d, $jac, $vh, $vm) = _plb_conditions($n, $m, $p, $q);
      next unless $d != 0 && $jac == -1 && $vh == 0 && $vm != 0;
      push @out, [$p, $q];
      return @out if @out >= $limit;
    }
  }
  return @out;
}
# The first (P, Q) pair that fails one named condition and no earlier one.
sub _plb_bad_pq {
  my ($n, $m, $kind) = @_;
  for my $q (1, -1, 2, -2, 3, -3, 5, -5, 4, -4, 6, 7, -7, 0) {
    for my $p (0 .. 40) {
      my ($d, $jac, $vh, $vm) = _plb_conditions($n, $m, $p, $q);
      return [$p, $q] if $kind eq 'jacobi_plus' && $d != 0 && $jac == 1;
      return [$p, $q] if $kind eq 'jacobi_zero' && $d != 0 && $jac == 0;
      return [$p, $q] if $kind eq 'v_half_nonzero' && $d != 0 && $jac == -1 && $vh != 0;
      return [$p, $q] if $kind eq 'v_m_zero' && $d != 0 && $jac == -1 && $vh == 0 && $vm == 0;
    }
  }
  return undef;
}
sub _plb_b15 { my ($n, $q, $p, $l) = @_; return ("N $n", "Q $q", "LP $p", "LQ $l"); }

# ---- Lucas (n - 1 completely factored) ----
# n with n - 1 = 2^$e * (product of distinct odd primes of the given bit sizes),
# n prime, n < 2^64. Returns (n, [odd primes]).
sub _plb_lucas_n {
  my ($e, @bits) = @_;
  my @p = map { _plb_prime($_) } @bits;
  while (1) {
    my %seen = map { ("$_" => 1) } @p;
    if (scalar(keys %seen) == scalar(@p)) {
      my $n = Math::BigInt->new(1) << $e;
      $n *= $_ for @p;
      $n += 1;
      return ($n, [@p]) if $n < $_plb_two64 && is_prime("$n");
    }
    $p[-1] = _plb_next_prime($p[-1]);
  }
}
# The smallest witness a: a^((n-1)/q) != 1 for every prime q dividing n - 1.
sub _plb_witness {
  my ($n, @primes) = @_;
  for my $a (2 .. 5000) {
    my $t = Math::BigInt->new($a);
    next unless $t->copy->bmodpow($n - 1, $n) == 1;
    next if grep { $t->copy->bmodpow(($n - 1) / $_, $n) == 1 } @primes;
    return $a;
  }
  return 2;
}
# A quadratic residue: it fails the Lucas witness test at q = 2.
sub _plb_residue {
  my $n = shift;
  for my $a (2 .. 2000) {
    return $a if Math::BigInt->new($a)->bmodpow(($n - 1) / 2, $n) == 1;
  }
  return 4;
}
# Q lines: Q[1] = 2, then the odd primes.
sub _plb_qlines {
  my @q = (2, @_);
  return map { "Q[" . ($_ + 1) . "] $q[$_]" } 0 .. $#q;
}
sub _plb_lucas_lines {
  my ($n, $a, @odd) = @_;
  return ("N $n", _plb_qlines(@odd), "A $a");
}

sub gen_proving_bls15_lucas {
  my ($fh) = @_;
  print $fh "# BLS15, n + 1 = m * q: q odd, q > 2, 2q - 1 > floor(sqrt(n)), D = LP^2 - 4 LQ != 0,\n";
  print $fh "# jacobi(D, n) = -1, V_{m/2} != 0 and V_{(n+1)/2} = 0 (mod n), q prime.\n";
  for my $spec ([2, 63], [2, 62], [4, 61], [6, 59], [10, 58], [30, 40], [2, 30], [8, 20]) {
    my ($m, $bits) = @$spec;
    my ($n, $q) = _plb_nq15($m, $bits);
    my @pq = _plb_good_pq($n, $m, 3);
    next unless @pq;
    for my $pq (@pq) {
      _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, $pq->[0], $pq->[1])));
    }
    next unless $m == 4 || $m == 2 && $bits == 63;
    my ($p, $l) = @{$pq[0]};
    _plb_row($fh, _plb_cert($n, 'bls15', "lq $l", "lp $p", "q $q", "n $n"));
    _plb_row($fh, _plb_cert($n, 'BLS15', "N $n", "Q   $q", "LP $p", "LQ $l"));
    # LP and LQ are read as integers; the sequence depends on them modulo n.
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, $p + $n, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, $p - $n, $l - $n)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, $p, $l + $n)));
  }
  print $fh "# BLS15 factored part near the bound: n = m * q - 1 with m near 4q.\n";
  {
    my $q = _plb_prime(30);
    my $count = 0;
    for my $k (-60 .. 60) {
      my $m = 4 * $q + 2 * $k;
      my $n = $m * $q - 1;
      next unless $n < $_plb_two64 && is_prime("$n");
      my @pq = _plb_good_pq($n, $m, 1);
      next unless @pq;
      _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, @{$pq[0]})));
      last if ++$count >= 8;
    }
  }
  print $fh "# BLS15 factored part too small: 2q - 1 <= floor(sqrt(n)) with valid parameters.\n";
  for my $spec ([34, 30], [36, 26], [40, 22]) {
    my ($mbits, $qbits) = @$spec;
    my $m = (_plb_big($mbits) >> 1) << 1;
    my ($n, $q) = _plb_nq15($m, $qbits);
    my @pq = _plb_good_pq($n, $m, 1);
    next unless @pq;
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, @{$pq[0]})));
  }
  print $fh "# BLS15 Lucas-sequence, Q and N failures for a valid n, q.\n";
  {
    my ($n, $q) = _plb_nq15(6, 58);
    my @pq = _plb_good_pq($n, 6, 1);
    my ($p, $l) = @{$pq[0]};
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, 2, 1)));         # D = 0
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, 4, 4)));         # D = 0
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, 0, 0)));         # D = 0
    for my $kind (qw/jacobi_plus jacobi_zero v_half_nonzero v_m_zero/) {
      my $bad = _plb_bad_pq($n, 6, $kind);
      _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q, @$bad))) if $bad;
    }
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, 3 * $q, $p, $l)));    # composite odd Q, M = 2
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, 2 * $q, $p, $l)));    # even Q
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $q + 2, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, -$q, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, 1, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, 2, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, 0, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $n + 1, $p, $l)));
    _plb_row($fh, _plb_cert($n, 'BLS15', _plb_b15($n, $n, $p, $l)));
    # n + 1 = m * q with m = 3 * q' and q composite is covered above; a composite n:
    my $c = $n + 2;
    $c += 2 while is_prime("$c");
    _plb_row($fh, _plb_cert($c, 'BLS15', _plb_b15($c, $q, $p, $l)));
    # An even n.
    _plb_row($fh, _plb_cert(2 * $q, 'BLS15', _plb_b15(2 * $q, $q, $p, $l)));
    # Small n.
    for my $sn (5, 7, 11, 13, 23, 47, 59, 83, 107, 167, 179) {
      for my $d (3, 5, 7, 9, 15) {
        next unless ($sn + 1) % $d == 0;
        my $m = ($sn + 1) / $d;
        my @spq = _plb_good_pq($sn, $m, 1);
        _plb_row($fh, _plb_cert($sn, 'BLS15', _plb_b15($sn, $d, @{$spq[0]}))) if @spq;
      }
    }
  }

  print $fh "# Lucas, n - 1 = 2^e * distinct odd primes, all listed; a is a witness for each prime.\n";
  for my $spec ([1, 62], [2, 61], [3, 30, 30], [1, 20, 20, 20], [4, 15, 15, 15, 10],
                [10, 50], [5, 10, 10, 10, 8], [1, 16, 16, 16, 12], [6, 40], [20, 38]) {
    my ($e, @bits) = @$spec;
    my ($n, $odd) = _plb_lucas_n($e, @bits);
    my $a = _plb_witness($n, 2, @$odd);
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $a, @$odd)));
    next unless $e == 3 || $e == 4;
    _plb_row($fh, _plb_cert($n, 'lucas', _plb_lucas_lines($n, $a, @$odd)));
    # N may follow the Q lines; comment and blank lines may appear in the block.
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_qlines(@$odd), "N $n", "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "# a comment", "", "N   $n", "Q[1]   2",
                            (map { "Q[" . ($_ + 2) . "] $odd->[$_]" } 0 .. $#$odd), "A    $a"));
    # A repeated factor is accepted by _verify_lucas.
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@$odd), "Q[" . (@$odd + 2) . "] 2", "A $a"));
    # A different witness: the largest one found below 3000.
    my $w = $a;
    for my $t (reverse 2 .. 3000) {
      my $tt = Math::BigInt->new($t);
      next unless $tt->copy->bmodpow($n - 1, $n) == 1;
      next if grep { $tt->copy->bmodpow(($n - 1) / $_, $n) == 1 } (2, @$odd);
      $w = $t; last;
    }
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $w, @$odd)));
  }
  print $fh "# Lucas small primes.\n";
  for my $sn (5, 7, 11, 13, 17, 19, 31, 97, 101, 257, 65537, 1000003) {
    my @f = grep { $_ > 2 } map { "$_" } factor($sn - 1);
    my %u = map { ($_ => 1) } @f;
    my @odd = sort { $a <=> $b } keys %u;
    my $a = _plb_witness(Math::BigInt->new($sn), 2, @odd);
    _plb_row($fh, _plb_cert($sn, 'Lucas', _plb_lucas_lines($sn, $a, @odd)));
  }
  print $fh "# Lucas incomplete factorization, composite or wrong Q, and witness failures.\n";
  {
    my ($n, $odd) = _plb_lucas_n(3, 30, 30);
    my @o = @$odd;
    my $a = _plb_witness($n, 2, @o);
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $a, $o[0])));            # missing a prime
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $a, $o[1])));
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $a)));                    # only 2
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "Q[1] $o[0]", "Q[2] $o[1]", "A $a"));   # no 2
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "A $a"));                              # no Q at all
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "Q[1] 2", "Q[2] " . ($o[0] * $o[1]), "A $a"));   # composite Q
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "Q[1] 2", "Q[2] 4", "Q[3] " . ($o[0] * $o[1]), "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "Q[1] 2", "Q[2] 8", "Q[3] $o[0]", "Q[4] $o[1]", "A $a"));  # a power of 2 factor is composite
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@o), "Q[4] 1", "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@o), "Q[4] 0", "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@o), "Q[4] " . ($n - 1), "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@o), "Q[4] $n", "A $a"));
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", _plb_qlines(@o), "Q[4] 3", "A $a"));       # does not divide n - 1
    _plb_row($fh, _plb_cert($n, 'Lucas', "N $n", "Q[1] 2", "Q[2] " . ($o[0] + 2), "Q[3] $o[1]", "A $a"));
    for my $bad (0, 1, $n - 1, $n, $n + $a, _plb_residue($n)) {
      _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, $bad, @o)));
    }
    # A is a witness for 2 but not for one odd prime: a = g^k with order dividing (n-1)/o[0].
    my $g = $a;
    my $t = Math::BigInt->new($g)->bmodpow($o[0], $n);
    _plb_row($fh, _plb_cert($n, 'Lucas', _plb_lucas_lines($n, "$t", @o)));
    # Composite n.
    my $c = $n + 2;
    $c += 2 while is_prime("$c");
    _plb_row($fh, _plb_cert($c, 'Lucas', _plb_lucas_lines($c, $a, @o)));
    _plb_row($fh, _plb_cert($c, 'Lucas', "N $c", "Q[1] 2", "A 2"));
  }
}
1;
