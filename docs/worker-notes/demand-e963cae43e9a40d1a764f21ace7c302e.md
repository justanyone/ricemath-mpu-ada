Implement the packet's U128 modular exponentiation and primality entry points.
Inspect the existing wide arithmetic and random API, then follow MPU's wide BPSW algorithm.
Add shared Compat_Wide replay/parity coverage and the specified BDD scenarios.
Run focused tests and the declared project gate; record any environment limitations.
Confirmed native Is_Prime returns Prime_Result, and random MR takes U64; implemented wide Powmod, private BPSW helpers, Boolean entry point, and delegating random overload.
Initial build exposed missing U128 operator visibility; fixed spec use clauses. Alire requires XDG_RUNTIME_DIR under obj on this host. Adding four bounded Compat_Wide checks next.
