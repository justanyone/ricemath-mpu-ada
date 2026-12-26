Feature: Big-integer family counts with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Complete Family Counts API
    When the family counts change scope is inspected
    Then the specification declares all 21 family count operations with native Ada names
    And the Big family counts suite checks undefined results and contract errors
  Scenario: Complete Family Counts fixture replay
    When the Big family counts suite runs
    Then one replay line shows replayed=139 skipped=0 and they sum to 139
    And the rows of bigint_family_counts.tsv equal the rows the unit expects
  Scenario: Family Counts boundaries and result contracts
    When the Big family counts suite runs
    Then the boundary and large-argument checks pass
    And fixture arguments above 2**64 are replayed
  Scenario: Family Counts gate and runtime
    When the family counts change scope is inspected
    Then the family counts compat unit passes within one minute
    And no dependency, warning suppression or foreign big-number library text is added by the family counts files
  Scenario: Family Counts scope and fixed guardrails
    When the family counts change scope is inspected
    Then the foundation and earlier family files and the family counts suite registration keep their authorized scope
    And the family counts files read no logfile and touch no service state
