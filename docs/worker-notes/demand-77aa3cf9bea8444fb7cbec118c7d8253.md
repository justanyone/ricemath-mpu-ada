Review the existing MIT relicensing changes and fix the reported author post-check findings.
Keep the required licence grant and permission record while reconciling the launcher's root-file restriction.
Correct test formatting and ensure pytest-bdd step registrations are statically visible where practical.
Run focused checks and the declared project gate without changing library code or generated STATUS.md.
Moved the licence into docs/ per the explicit post-check finding and updated README, NOTICE and BDD checks; explicit step registration resolves Vulture's false positives without suppressions.
