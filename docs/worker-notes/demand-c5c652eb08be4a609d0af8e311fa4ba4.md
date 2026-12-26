# Worker notes: MPUADA-FOUR-PARTS-FROM-PAPERS-AND-PERMISSION-DATE

Plan (first minute):
- Check docs/sources/ for the four papers. Missing papers mean NEEDS_INPUT, not guessing.
- Fix the permission date (the wrong one was the 22nd, the right one is 2026-11-02) in docs, NOTICE, CHANGELOG, README and the BDD tests. Done.
- Four algorithm rewrites are large (4 parts, 3000 line cap). docs/sources/ does not exist, so the papers are not here: request them with NEEDS_INPUT.json (fetch_list of 4).
- Log: date fix committed next; then NEEDS_INPUT. No src/ rewrite possible without the papers in this run.
- pytest-bdd is not installed here (pip refuses a system install), so the two BDD files were skipped, not run. Last line: stopped with PARTIAL, needs input for the four papers.
