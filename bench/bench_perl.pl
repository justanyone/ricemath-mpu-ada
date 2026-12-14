#!/usr/bin/env perl
use strict;
use warnings;
use Config ();
use Getopt::Long qw(GetOptions);
use Time::HiRes qw(clock_gettime CLOCK_MONOTONIC);
use Math::Prime::Util qw(is_prime is_bpsw_prime next_prime prime_count nth_prime factor prime_get_config);

$Math::Prime::Util::VERSION eq '0.75' or die "Math::Prime::Util 0.75 required\n";
prime_get_config()->{xs} or die "Math::Prime::Util XS required\n";
$Config::Config{uvsize} == 8 or die "64-bit Perl required\n";
my ($smoke, $inputs, $list, $selected);
GetOptions('smoke' => \$smoke, 'inputs' => \$inputs, 'list' => \$list,
           'workload=s' => \$selected) && !@ARGV or die "invalid options\n";
my @workloads = (
    ['is_prime', 1000000], ['bpsw', 100000], ['next_prime', 100000],
    ['prime_count_1e10', 1], ['prime_count_1e12', 1], ['nth_prime', 1],
    ['factor_semiprime', 20000], ['factor_small', 2000],
);
!defined($selected) || grep($_->[0] eq $selected, @workloads)
    or die "unknown workload\n";

for my $workload (@workloads) {
    my ($name, $full_count) = @$workload;
    next if defined($selected) && $selected ne $name;
    if ($list) { print "$name $full_count\n"; next; }
    my $count = $smoke && $full_count > 4 ? 4 : $full_count;
    my $state = 0x12345678;
    my $draw = sub { $state = (1664525 * $state + 1013904223) % 4294967296 };
    my $chain = 1000000000000000;
    my @values;
    # Perl's native integer operations retain exact UVs; do not use integer,
    # which interprets values above 2**63-1 as signed integers.
    for my $i (1 .. $count) {
        my $n;
        if ($name eq 'is_prime') { $n = 1000000000000 + 2*$i - 1; }
        elsif ($name eq 'bpsw') {
            my $high = $draw->(); my $low = $draw->();
            $n = 9223372036854775808 + $high * 2147483648
                + (($low % 2147483648) | 1);
        }
        elsif ($name eq 'next_prime') { $n = $chain; }
        elsif ($name eq 'prime_count_1e10') { $n = $smoke ? 10000 : 10000000000; }
        elsif ($name eq 'prime_count_1e12') { $n = $smoke ? 100000 : 1000000000000; }
        elsif ($name eq 'nth_prime') { $n = $smoke ? 1000 : 1000000000; }
        elsif ($name eq 'factor_semiprime') {
            my $p = next_prime(2147483648 + 2*($draw->() % 1000000));
            my $q = next_prime(2147483648 + 2*($draw->() % 1000000));
            $n = $p * $q;
        }
        else {
            $n = 18446744073709551615 - (18446744073709551615 % 15015)
                - 15015 * ($draw->() % 1000000);
        }
        push @values, $n;
    }
    my $checksum = 0;
    my $mix = sub {
        $checksum = ($checksum * 65599 + $_[0] % 1000000007) % 1000000007;
    };
    my $start = clock_gettime(CLOCK_MONOTONIC);
    for my $i (0 .. $#values) {
        my $n = $name eq 'next_prime' ? $chain : $values[$i];
        if ($inputs) {
            print "$name ", $i+1, " $n\n";
            $chain = next_prime($chain) if $name eq 'next_prime';
            next;
        }
        $mix->($n);
        if ($name eq 'is_prime') { $mix->(is_prime($n) ? 1 : 0); }
        elsif ($name eq 'bpsw') { $mix->(is_bpsw_prime($n) ? 1 : 0); }
        elsif ($name eq 'next_prime') { $chain = next_prime($chain); $mix->($chain); }
        elsif ($name =~ /^prime_count_/) { $mix->(prime_count($n)); }
        elsif ($name eq 'nth_prime') { $mix->(nth_prime($n)); }
        else {
            my @factors = factor($n);
            $mix->(scalar @factors);
            $mix->($_) for @factors;
        }
    }
    unless ($inputs) {
        my $elapsed = clock_gettime(CLOCK_MONOTONIC) - $start;
        $elapsed = 0.000000001 if $elapsed < 0.000000001;
        printf "%s %d %.9f %d\n", $name, $count, $elapsed, $checksum;
    }
}
