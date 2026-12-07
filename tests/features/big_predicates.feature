Feature: Big-integer predicates with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Predicate API
    When the predicates change scope is inspected
    Then the specification declares all 15 predicate operations with native Ada names
  Scenario: Predicate fixture replay
    When the Big predicates suite runs
    Then one replay line shows replayed=2679 skipped=0 and they sum to 2679
    And the rows of bigint_predicates.tsv equal the rows the unit expects
  Scenario: Integrated big integer compatibility
    When the predicates change scope is inspected
    Then the foundation, primality and factor files and the predicates suite registration keep their authorized scope
    And the three Big compat units each pass within one minute
    And no dependency, warning suppression or GMP text is added by the predicates files
