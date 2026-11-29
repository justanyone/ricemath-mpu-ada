Feature: Big-integer factoring and divisor operations with complete fixture replay
  Background:
    Given the checked Big foundation runner

  Scenario: Factor API
    When the factor change scope is inspected
    Then the specification declares all 21 factor operations with native Ada names

  Scenario: Factor fixture replay
    When the Big factor suite runs
    Then one replay line shows replayed=1132 skipped=0 and they sum to 1132
    And the selected rows of each fixture file equal the rows the unit expects

  Scenario: Seeded products and large prime factors
    When the Big factor suite runs
    Then the four Big factor tests pass within one minute
    And 300 seeded products of two 12-digit primes and the 25-digit prime cases are in the unit

  Scenario: Factor integration guardrails
    When the factor change scope is inspected
    Then the foundation files and the factor suite registration keep their authorized scope
    And no dependency, warning suppression or GMP text is added by the factor files
