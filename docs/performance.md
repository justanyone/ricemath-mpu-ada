# Performance

Static record of one manual benchmark run. Timings are single observations from a shared,
loaded host (load average 21 to 35 on 48 hardware threads, other agents building at the same time);
they are not performance guarantees. See `bench/README.md` for the workload definitions.

## Commands

```
cd bench && nice -n 10 alr -n build --release
nice -n 10 bench/bin/bench_main > ada_full.txt
nice -n 10 perl bench/bench_perl.pl > perl_full.txt
tools/bench_vs_perl.sh --compare ada_full.txt perl_full.txt
```

`tools/bench_vs_perl.sh` without arguments builds and runs both sides, but it needs the project-local
`.perl-local` tree (local::lib, Math::Prime::Util 0.75 XS). That tree is not installed on this host and
the benchmark never downloads. The Perl side was instead built offline from the vendored
`reference/mpu` sources (a scratch copy; `perl Makefile.PL`, `make config linkext pm_to_blib`, XS
enabled, version 0.75) and run with `PERL5LIB` pointing at its `blib/lib` and `blib/arch`.
The vendored copy has no `bin/*.pl` scripts, so only the library was built, which is all the benchmark loads.
`--compare` checks item counts and checksums for all eight workloads and exits non-zero on any difference;
it exited zero here (all checksums equal).

## Host

- Host class: trillian, Intel Xeon E5-2650 v4 2.20 GHz, 48 hardware threads, x86_64 Linux, shared with other builds
- Date: 2026-11-28
- GNAT version: GNAT 16.1.0 (Alire gnat_native), release profile
- Perl: system perl with Math::Prime::Util 0.75 XS built from `reference/mpu`

## Ada run

| Workload | Items | Seconds | Checksum |
| --- | ---: | ---: | ---: |
| is_prime | 1000000 | 0.541383022 | 369515857 |
| bpsw | 100000 | 0.152676330 | 311593312 |
| next_prime | 100000 | 4.512025693 | 72983857 |
| prime_count_1e10 | 1 | 0.046746757 | 450460581 |
| prime_count_1e12 | 1 | 0.526662383 | 148718759 |
| nth_prime | 1 | 0.078267417 | 801304142 |
| factor_semiprime | 20000 | 16.553533868 | 829624800 |
| factor_small | 2000 | 0.029619948 | 16763461 |

## Comparison

Ratio is Ada seconds divided by Perl XS seconds; above 1 means Ada was slower. Perl checksums equal the Ada checksums.
Ada was not within the 1.5x PLAN.md target on `next_prime`, `prime_count_*` and `nth_prime`; these
numbers are recorded as measured and no fix is attempted in this row.

| Workload | Host class | Date | GNAT | Ada seconds | Perl seconds | Ada/Perl |
| --- | --- | --- | --- | ---: | ---: | ---: |
| is_prime | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.541383022 | 0.809909280 | 0.668 |
| bpsw | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.152676330 | 0.122482685 | 1.247 |
| next_prime | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 4.512025693 | 0.343788493 | 13.124 |
| prime_count_1e10 | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.046746757 | 0.006445639 | 7.252 |
| prime_count_1e12 | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.526662383 | 0.101196995 | 5.204 |
| nth_prime | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.078267417 | 0.011462225 | 6.828 |
| factor_semiprime | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 16.553533868 | 10.978746398 | 1.508 |
| factor_small | trillian E5-2650v4 | 2026-11-28 | GNAT 16.1.0 | 0.029619948 | 0.025009623 | 1.184 |

## Gate runtime

`tools/gate.sh` does not call `bench_main`, `bench_vs_perl.sh` or `tools/mutate.py`. It was timed with
`time nice -n 10 tools/gate.sh` on the same host, same worktree, before and after this row's changes
(this row changes no library source; only `tools/mutate.py`, tests and docs). The original run
started from a cold build, the final run reused the object files, and host load was not equal
(load average 21 at the original run, 29 at the final run), so the comparison is indicative.

- Original gate seconds: 242 (4m01.6s, 474 tests, green)
- Final gate seconds: 241 (4m00.9s, 482 tests, green, on the head after merging the newer base; earlier runs on older merged heads took 211 and 229 seconds)
- Change: about 0 percent, within the +5 percent limit
