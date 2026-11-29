Feature: Big-integer counts with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Counts API and result contracts
    When the counts change scope is inspected
    Then the specification declares all eight counts operations with native Ada names
    And the Big counts suite checks undefined results and contract errors
  Scenario: Complete Counts fixture replay
    When the Big counts suite runs
    Then one replay line shows replayed=251 skipped=0 and they sum to 251
    And the rows of bigint_counts.tsv equal the rows the unit expects
  Scenario: Exact approximation and bound results
    When the Big counts suite runs
    Then the six approximation and bound functions have 129 fixture rows and none is skipped
    And the private fixed-point package states its decimal scale
  Scenario: Counts boundaries and large arguments
    When the Big counts suite runs
    Then the boundary and large-argument checks pass
    And fixture arguments above 2**64 are replayed
  Scenario: Counts gate and runtime
    When the counts change scope is inspected
    Then the counts compat unit passes within one minute
    And no dependency, warning suppression or foreign big-number library text is added by the counts files
  Scenario: Counts scope and fixed guardrails
    When the counts change scope is inspected
    Then the foundation and earlier family files and the counts suite registration keep their authorized scope
    And the counts files read no logfile and touch no service state
  Scenario: Bounds preserve integer digits above the default scale
    When the Big counts suite runs
    Then all eight bounds with at least 100 input digits match their fixtures within one minute
