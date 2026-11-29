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

`gnatcov` is not installed either. No coverage step is added by this row.
