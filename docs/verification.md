# Verification tools (GNATprove, GNATcoverage)
Findings for the final verification task. Checked on host trillian, 2026-11-28 (23:26 UTC), offline (Alire cache only).
## Summary
**No real proof and no real coverage was measured.** GNATprove (`gnatprove`) and GNATcoverage (`gnatcov`) are not
installed on this host and could not be installed offline. Installing a verification tool on a box is the owner
step: nothing was downloaded, built or installed. So the proof counts, the packages in and out of proof, and the
per-package coverage figures are **not measured**; this record holds no number for them and none is invented.
`tools/prove.sh` and `tools/cover.sh` exist and are tested with stand-in tools only. Each exits 2 with
`tool missing: <tool>` when its tool is absent. `tools/gate.sh` does not call either script: a verification
script joins the gate only after its standalone run with the real tool is green, and no such run exists. The
gate does run `tools/test_prove.py` (step `prove-tests`) and `tools/test_cover.py` (step `cover-tests`); these are
unit tests of the scripts with stand-in tools, not a verification run. The real runs are open until the tools are
installed (owner step); PLAN.md records the same finding at its VERIFY entries for these tools.
## Tool versions
Tools that exist on this host (printed with `alr -n exec -- ...`; `gnat` and `gprbuild` are not on the plain PATH):
```
$ alr --version
alr 2.1.1
$ alr -n toolchain
CRATE       VERSION STATUS  NOTES
gprbuild    26.0.1  Default
gnat_native 16.1.0  Default
$ alr -n exec -- gnat --version | head -1
GNAT 16.1.0
$ alr -n exec -- gprbuild --version | head -1
GPRBUILD 26.0.0 (2026-04-15) (x86_64-pc-linux-gnu)
```
GNATprove and GNATcoverage have no version: they are not installed.
## Tool discovery
Every VERIFY command with its real output (the VERIFY items are the crate names and command lines in PLAN.md):
```
$ command -v gnatprove gnatcov
(no output; exit 127 with sh, exit 1 with bash)
$ alr -n exec -- sh -c 'command -v gnatprove gnatcov'
(no output; exit 127)
$ ls ~/.local/share/alire/releases
aunit_26.0.0_b882e96a
$ ls ~/.local/share/alire/toolchains
gnat_native_16.1.0_9f74f58a
gprbuild_26.0.1_e3f27f25
$ alr -n search gnatprove
NAME       STATUS  VERSION  DESCRIPTION                                                          NOTES  MATCHES
bigints            0.2.0    Experimental SPARK Constant Time Big Integer library                        Long_Description
covex              1.69.0   Ada/SPARK coverage, proof, multi-standard compliance tool                   Long_Descript...
gnatprove          16.1.0   Automatic formal verification of SPARK code                                 Long_Descript...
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
$ sh tools/prove.sh
tool missing: gnatprove
(exit 2)
$ sh tools/cover.sh
tool missing: gnatcov
(exit 2)
```
Result: neither `gnatprove` nor `gnatcov` is installed on this host. The Alire index lists `gnatprove` 16.1.0,
`gnatcov` 26.2.1 and `gnatcov_bin` 26.2.1, but none is in the local cache (`alire/releases` holds `aunit` only;
`alire/toolchains` holds `gnat_native` and `gprbuild`), so none can be added offline.
## Invocation commands
Run from the repository root, on a host where the tool is installed (or in the Alire environment of one):
```
sh tools/prove.sh     # exit 0 all checks proved, 1 unproved check or tool failure, 2 tool missing
sh tools/cover.sh     # exit 0 all packages at or above both thresholds, 1 below threshold or failed step, 2 tool missing
```
`tools/gate.sh` calls neither of them. Add a script to the gate only after its standalone run is green; keep
`.github/workflows/ci.yml` in step (it runs `sh tools/gate.sh` and lists no steps).
## Proof script
`tools/prove.sh` lists the SPARK units with `rg -l 'SPARK_Mode => On' src` (`grep -rl` if `rg` is absent) and runs
`gnatprove -P math_prime_util.gpr --level=2 --report=all -u <units>` (through `alr exec` when the tool is only
in the Alire environment). It prints the proved-check count, the unproved-check count and the package count, and
exits 1 if any check is unproved or GNATprove fails. If GNATprove is missing it prints `tool missing: gnatprove`
and exits 2. `tools/test_prove.py` tests the script with a stand-in `gnatprove`.
Not proven on this host: the real GNATprove run (the counts are parsed from `--report=all` output: `info: ...
proved` lines and `low|medium|high` messages), and the 10-minute limit per package. Re-check both on a host with
GNATprove, then fill in the measurements and exclusions below.
## Proof measurements
Not measured: GNATprove is not installed. There is no proved-check count, no unproved-check count, and no list of
packages in proof or out of proof from a real run. The packages that carry `SPARK_Mode => On` are the candidates;
the script lists them when it runs.
## Proof exclusions
None recorded. GNATprove is not installed on the discovery host, so no package could be tried at level 2. When a
package cannot be proved within 10 minutes, set `SPARK_Mode => Off` on its spec with a one-line reason and list
the package and the reason here.
## GNATcoverage
Re-checked on trillian, 2026-11-28, offline: `command -v gnatcov` prints nothing, and no `gnatcov` crate is in the
Alire cache (only `aunit` is). Nothing was downloaded, built or installed: installing a verification tool on a box
is the owner step.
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
and exits 2. `tools/test_cover.py` tests the script with stand-in tools.
Not proven on this host: the real `gnatcov` command lines and the `xcov` line format
(`<line> <mark>:  <source>`) that the parser reads, and the line-based decision figure (gnatcov `!` marks a line
with a partly covered decision; the script counts such a line as not decision-covered). Re-check these where
GNATcoverage is installed.
## Coverage measurements
Not measured: GNATcoverage is not installed, so there is no per-package statement or decision figure and no
failing package to list. When `tools/cover.sh` first runs with GNATcoverage, record here a table with one row for
each package that is below a threshold: the package, its statement and decision percent, the reason, and a
disposition. The disposition is either a separate test task (name the row) or a justified
`pragma Annotate (Xcov, Exempt_On, "reason")` exemption with the reason in the source and in this record
(AGENTS.md prefers added tests to exemptions). No exemption is added by this row, and no Ada source file is changed.
