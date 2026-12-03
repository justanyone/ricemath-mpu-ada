Task: relicense the Ada port to MIT under the owner's reported permission.
Inspect project guidance and existing licence attribution before changing notices.
Update licence metadata, licence text, permission record, and README without code changes.
Run focused licence checks and the declared project gate; leave generated STATUS.md unchanged.
Updated both manifests, replaced the root licence, and aligned README/NOTICE with the dated owner-reported permission; added two bounded BDD scenarios, preserving reference/mpu unchanged.
Focused standard-library licence checks passed; BDD scenarios skip because pytest-bdd is unavailable. Gate passed static/unit checks but Alire could not create its runtime temp file; retrying with XDG_RUNTIME_DIR under obj/.
The gate retry unexpectedly attempted Alire toolchain deployment instead of an offline build; no compiler is on PATH. No dependency installation was requested, and further build retries are stopped to preserve the offline requirement.
Stopped the gate with Ctrl-C (exit 130) after Alire unexpectedly downloaded gprbuild and started fetching GNAT. Final: requested licensing changes are written, direct checks and static BDD checks pass; full gate needs a prepared offline toolchain and the BDD scenarios need pytest-bdd. No Ada sources, reference files, lockfiles or generated STATUS.md were changed.
