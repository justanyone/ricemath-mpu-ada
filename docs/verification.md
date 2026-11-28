# Verification tools (GNATprove, GNATcoverage)

Findings for the final verification task. Checked on host trillian, 2026-11-28, offline (Alire cache only).

## Tool discovery

```
$ command -v gnatprove gnatcov
(no output; exit 1)

$ ls ~/.local/share/alire/releases
aunit_26.0.0_b882e96a

$ ls ~/.local/share/alire/toolchains
gnat_native_16.1.0_9f74f58a
gprbuild_26.0.1_e3f27f25

$ alr -n search gnatprove
NAME       STATUS  VERSION  DESCRIPTION                                                          NOTES  MATCHES
bigints            0.2.0    Experimental SPARK Constant Time Big Integer library                        Long_Description
covex              1.69.0   Ada/SPARK coverage, proof, multi-standard compliance tool                   Long_Description, Tag
gnatprove          16.1.0   Automatic formal verification of SPARK code                                 Long_Description, Name
mutant       ?     0.1.0    AdaMutant: mutation testing for Ada and SPARK (Stryker.NET-style)           Long_Description
p256_ada     ?     0.1.0    NIST P-256 / ECDSA (ES256) library for Ada with SPARK flow analysis         Long_Description
sparklib     ?     16.1.0   Companion libraries for SPARK programming                                   Long_Description
spat         ?     1.3.0    SPAT - SPARK Proof Analysis Tool                                            Long_Description
termicap     ?     1.0.0    Cross-platform terminal capability detection (color, TTY, ...)              Long_Description

$ alr -n search gnatcov
NAME         STATUS  VERSION  DESCRIPTION                              NOTES  MATCHES
gnatcov              26.2.1   Coverage Analysis Tool                          Long_Description, Name, Website
gnatcov_bin          26.2.1   Coverage Analysis Tool - Binary Release         Long_Description, Name, Website
libgpr2        ?     26.0.0   Parser for GPR Project File                     GPR Scenario
```

Result: neither `gnatprove` nor `gnatcov` is installed on this host. The Alire index lists `gnatprove` 16.1.0,
`gnatcov` 26.2.1 and `gnatcov_bin` 26.2.1, but none is in the local cache, so none can be added offline.
`alr -n exec -- sh -c 'command -v gnatprove'` also finds nothing.

## Proof script

`tools/prove.sh` lists the SPARK units with `rg -l 'SPARK_Mode => On' src` (`grep -rl` if `rg` is absent) and runs
`gnatprove -P math_prime_util.gpr --level=2 --report=all -u <units>` (through `alr exec` when the tool is only
in the Alire environment). It prints the proved-check count, the unproved-check count and the package count, and
exits 1 if any check is unproved or GNATprove fails. If GNATprove is missing it prints `tool missing: gnatprove`
and exits 2. `tools/gate.sh` runs it as the `prove` step: exit 2 is reported as `skipped: tool not installed`
and does not fail the gate; any other non-zero exit fails it. `tools/test_prove.py` tests the script with a
stand-in `gnatprove`.

Not proven on this host: the real GNATprove run (the counts are parsed from `--report=all` output: `info: ...
proved` lines and `low|medium|high` messages), and the 10-minute limit per package. Re-check both on a host with
GNATprove, then fill in the exclusions below.

## Proof exclusions

None recorded. GNATprove is not installed on the discovery host, so no package could be tried at level 2. When a
package cannot be proved within 10 minutes, set `SPARK_Mode => Off` on its spec with a one-line reason and list
the package and the reason here.

## GNATcoverage
Re-checked on trillian, 2026-11-28, offline: `command -v gnatcov` prints nothing (exit 1), and no `gnatcov` crate
is in the Alire cache (only `aunit` is). Nothing was downloaded, built or installed: installing a verification tool
on a box is the owner step.
**No real coverage was measured.** `tools/cover.sh` is tested with a stand-in `gnatcov` only
(`tools/test_cover.py`), and the per-package numbers are open until GNATcoverage is installed.
## Coverage script
`tools/cover.sh` runs, in this order: `gnatcov instrument -P tests/math_prime_util_tests.gpr --level=stmt+decision
--projects=math_prime_util`; `gprbuild -P tests/math_prime_util_tests.gpr -p --src-subdirs=gnatcov-instr
--implicit-with=gnatcov_rts`; the instrumented `tests/bin/test_runner` with `GNATCOV_TRACE_FILE` set;
`gnatcov coverage ... --annotate=xcov --output-dir=obj/cover <trace>`. It then counts the `+`, `!` and `-` lines of
each `*.xcov` file and prints statement and decision coverage per package (the `.ads` and `.adb` of one unit
are one package). Lines marked `#` or `*` (exempted by `pragma Annotate (Xcov, Exempt_On, "reason")`) are not
counted. Statement coverage is (`+` and `!`) over all counted lines; decision coverage is `+` over all counted
lines. The thresholds are fixed in the script: statement 95 percent, decision 90 percent. A package below either
one prints `BELOW THRESHOLD` and the script exits 1; a failed instrument, build, test run or report step also
exits 1; all packages at or above both thresholds exit 0. Without GNATcoverage it prints `tool missing: gnatcov`
and exits 2. `tools/gate.sh` runs the unit tests as `cover-tests` and the script as `cover`: exit 2 is reported as
`skipped: tool not installed` and does not fail the gate; any other non-zero exit fails it.
Not proven on this host: the real `gnatcov` command lines and the `xcov` line format
(`<line> <mark>:  <source>`) that the parser reads, and the line-based decision figure (gnatcov `!` marks a line
with a partly covered decision; the script counts such a line as not decision-covered). Re-check these where
GNATcoverage is installed.
## Coverage measurements
No measurement exists yet, so there are no failing packages to list. When `tools/cover.sh` first runs with
GNATcoverage, record here a table with one row for each package that is below a threshold: the package, its
statement and decision percent, the reason, and a disposition. The disposition is either a separate test task
(name the row) or a justified `pragma Annotate (Xcov, Exempt_On, "reason")` exemption with the reason in the
source and in this record (AGENTS.md prefers added tests to exemptions). No exemption is added by this row, and
no Ada source file is changed.
