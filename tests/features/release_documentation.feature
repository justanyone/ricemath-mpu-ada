Feature: Release documentation, metadata and offline link validation
  Scenario: Surface conflicting README order requirements
    Given the owner decision of 2026-12-09 on the README section order
    When the README.md top-level section headings are checked
    Then they appear in the order Installation, Usage, Features, Verification, Running tests, Contributing, License, and the superseded description order is not used

  Scenario: Present complete release README content
    Given the release README.md
    When its sections, badges, feature tables, install forms and usage example are checked
    Then it contains every requested section, badge, feature table column, install form, Ada2022 note, runnable usage example, expected-output comment and cross-link, with no development-release wording

  Scenario: Preserve existing factual README content
    Given the pre-change README and the repository evidence
    When every still-true fact, measured number, benchmark row, licence text and credit is compared
    Then each one is retained in README.md

  Scenario: Explain contribution and Perl migration
    Given docs/CONTRIBUTING.md and docs/migrating-from-perl.md
    When their contents are checked
    Then they cover the gate, fixtures, adding functions, MPU-to-Ada naming, undef and croak mappings, a ten-line side-by-side example, and navigation through docs/guide/index.md

  Scenario: Validate documentation links offline
    Given README.md and docs/guide/*.md
    When tools/check_links.py runs without network access
    Then every relative link and anchor resolves

  Scenario: Detect broken links and anchors
    Given temporary Markdown fixtures with a missing file, a missing anchor and valid relative links and anchors
    When tools/check_links.py runs on them
    Then it rejects both broken destinations and accepts the valid destinations without fetching external URLs

  Scenario: Validate release metadata and limits
    Given alire.toml
    When the metadata step of tools/release_check.sh runs on it and on invalid variants
    Then the description is at most 72 characters, the long description meets its limits, and missing or boundary-invalid metadata fails

  Scenario: Enforce integrated release guardrails
    Given the integrated changes
    When scope checks run
    Then no root file is added, no Petri change is introduced, and the release documentation module is the only new test module

  Scenario: Document public subprograms with comment-only changes
    Given the public Ada package specifications
    When their adjacent public subprogram comments are checked
    Then no public subprogram is undocumented

  Scenario: Select the Alire compiler environment for API documentation
    Given the public Ada package specifications
    When GNATdoc requires the Alire compiler environment
    Then the documentation script succeeds with zero undocumented subprograms
