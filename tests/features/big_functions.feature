Feature: Big-integer arithmetic functions with complete fixture replay
  Background:
    Given the checked Big foundation runner

  Scenario: Arithmetic API
    When the functions change scope is inspected
    Then the specification declares all 16 arithmetic operations with native Ada names

  Scenario: Arithmetic fixture replay
    When the Big functions suite runs
    Then one replay line shows replayed=197 skipped=0 and they sum to 197
    And the rows of bigint_functions.tsv equal the rows the unit expects

  Scenario: Arithmetic integration guardrails
    When the functions change scope is inspected
    Then the foundation files and the functions suite registration keep their authorized scope
    And the two Big functions tests pass within one minute
    And no dependency, warning suppression or GMP text is added by the functions files
