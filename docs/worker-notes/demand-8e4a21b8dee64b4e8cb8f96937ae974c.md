Read the required plan and status, then inspect the smoothness implementation and test conventions.
Add direct regression coverage before changing implementation, then add seeded comparison coverage and fixture skip handling.
Check the Big predicate implementation and update upstream finding paths to the Ada files.
Run focused tests, importer tests, and the project gate where available; record any tool limitation.
The partial implementation already contained the native and Big behavior; corrected the finding references and fixed seeded K generation so it includes bounds above Q. Library development build passed; tests crate build invocation currently fails resolving its pinned math_prime_util crate, so next I am checking the declared Alire test action and running the gate.
