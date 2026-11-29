Implement the assigned wide random replay using the existing Big.Random interface.
Preserve existing replay code and fixtures, and update only the assigned comments and documentation.
Build the 416-export coverage record from repository export and fixture metadata.
Run focused checks and the declared gate; use its replay verdicts for README totals.
- 2026-11-29T12:54:55Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: docs/worker-notes/demand-827abd4e429f4d8781580cabf34accb2.md.
Added the third replay and native skip cross-references; the first build attempt exposed an unwritable Alire runtime directory, so builds will use TMPDIR under obj.
Alire builds now run with XDG_RUNTIME_DIR under obj; enumerated the oracle's exact 416 exports and found 322 same-name Big entry points before alias resolution.
