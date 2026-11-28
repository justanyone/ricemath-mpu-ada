Inspect the existing wide-primality implementation and its reported post-check failures.
Reduce added code to the 400-line budget by reusing existing test helpers and simplifying duplication.
Resolve the pytest-bdd import finding using the project's established dependency setup.
Run focused tests and the declared gate; record any unavailable tools precisely.
The BDD adapter already reuses powers helpers; most excess lines are repeated skip comments and power assertions. Development build started; checking cached Python dependencies without network.
Compacted power vectors and grouped named skip ranges without changing replay coverage. Development build passes; dependency cache contains pytest-bdd, and the focused test build is running.
Focused AUnit build passes; fixed-width tests are running. The compact skip comments need GNAT comment spacing; further reductions will preserve the four acceptance scenarios and random-state comparisons.
