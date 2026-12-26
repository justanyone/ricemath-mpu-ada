Feature: SPARK proof script and tool discovery
  Scenario: Record tool discovery
    Given the verification record docs/verification.md
    Then it lists each tool discovery command with its output

  Scenario: Report SPARK proof results
    Given the proof script test suite
    When the proof script runs with a stand-in GNATprove
    Then it uses level 2, prints proved and package counts and exits nonzero on an unproved check

  Scenario: Document proof exclusions
    Given the verification record docs/verification.md
    Then it has a proof exclusions section

  Scenario: Report missing GNATprove
    Given the proof script test suite
    When the proof script runs without GNATprove
    Then it exits 2 and prints tool missing: gnatprove
