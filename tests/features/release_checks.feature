Feature: Release archive and offline release check
  Scenario: Archive listing and byte limit are enforced
    Given a committed tree with the reference export rule
    When tools/check_archive.sh archives HEAD and lists it
    Then it prints the size in bytes, finds no reference path and passes within the limit
    And it fails for an archive with a reference entry, one without fixtures and one above the limit
  Scenario: Release archive retains required test fixtures
    Given .gitattributes, the archive listing and PLAN.md of the repository
    When the release archive is inspected
    Then the all_suites merge rule remains, the fixtures ship and PLAN.md records the rule, the decision and the size
  Scenario: Release check validates metadata and checkout
    Given a clean throwaway checkout with valid manifest metadata and a stand-in alr
    When tools/release_check.sh runs with no tag or a matching tag
    Then it passes after the stand-in builds with alr -n build --release
    And it fails for bad metadata, a mismatched tag, a dirty worktree, a failed build and a failed archive check
  Scenario: Publish dry run requires explicit opt-in
    Given a clean throwaway checkout with valid manifest metadata and a stand-in alr
    When tools/release_check.sh runs with the publish opt-in unset, set to another value and set to 1
    Then publish is called only with MPUADA_PUBLISH_DRY=1 and then with --skip-submit
