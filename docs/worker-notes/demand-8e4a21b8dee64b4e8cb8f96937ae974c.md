I inspected native and Big smoothness; Big already factors fully and has no matching fault.
I added direct regression checks, a named fixture skip, and seeded factorization comparisons above 2^32.
The Ada implementation now returns M <= K for prime remainders; finding 1 names the Ada source and test.
Development build passed with task-local XDG_RUNTIME_DIR; test crate resolution timed out and the runner is absent.
Next I will tighten the generated test setup and run focused tests and the gate if dependencies are available.
The project gate is now running; BDD checks passed and it reached build-development.
The gate was started twice, but tool output was truncated at build-development and no final gate verdict was returned.
Big Is_Smooth was confirmed correct by full Factor use; no Big source change was needed.
