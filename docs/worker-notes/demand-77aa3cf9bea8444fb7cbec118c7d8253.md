Task: relicense the Ada port to MIT under the owner's reported permission.
Inspect project guidance and existing licence attribution before changing notices.
Update licence metadata, licence text, permission record, and README without code changes.
Run focused licence checks and the declared project gate; leave generated STATUS.md unchanged.
Updated both manifests, replaced the root licence, and aligned README/NOTICE with the dated owner-reported permission; added two bounded BDD scenarios, preserving reference/mpu unchanged.
Focused standard-library licence checks passed; BDD scenarios skip because pytest-bdd is unavailable. Gate passed static/unit checks but Alire could not create its runtime temp file; retrying with XDG_RUNTIME_DIR under obj/.
