Review the existing range-helper implementation and its validation setup.
Fix the reported gnatcheck report issue and reduce the change to the 400-line budget.
Reuse existing helpers and run focused tests followed by the project gate.
Reused the signed Image helper and a shared serialization loop for both range vectors, removing duplicated fixture replay code without changing row coverage.
