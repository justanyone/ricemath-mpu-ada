Feature: Release documentation, offline links and metadata limits
  Scenario: Detect broken links and anchors
    Given temporary Markdown fixtures with a missing file, a missing anchor and valid relative links and anchors
    When tools/check_links.py runs on them
    Then it rejects both broken destinations and accepts the valid destinations without fetching external URLs
  Scenario: Validate documentation links offline
    Given README.md and docs/guide/*.md of the repository
    When tools/check_links.py runs through the gate offline
    Then every relative link and anchor resolves
  Scenario: Validate release metadata and limits
    Given a clean throwaway checkout with valid manifest metadata and a stand-in alr
    When tools/release_check.sh metadata is checked with boundary and missing values
    Then a description of 72 characters passes and 73 fails, and long-description fails when missing or at 16384 characters and passes at 16383
  Scenario: Explain contribution and Perl migration
    Given docs/CONTRIBUTING.md and docs/migrating-from-perl.md
    When their contents are checked
    Then they cover the gate, fixtures, adding functions, naming, undef and croak mappings, a ten-line example and navigation through docs/guide/index.md
