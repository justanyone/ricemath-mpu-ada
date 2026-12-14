Feature: Big-integer rational functions with complete fixture replay
  Background:
    Given the checked Big foundation runner

  Scenario: Rational package follows foundation contracts
    When the rational change scope is inspected
    Then the specification declares all 12 rational operations with native Ada names
    And the foundation, primality, factor, functions and predicates files keep their authorized scope

  Scenario: Rational results match fixtures
    When the Big rational suite runs
    Then the three rational tests pass
    And the replay output names the 44 rows of bigint_rational.tsv

  Scenario: Farey rank matches one-integer fixtures
    When the Big rational suite runs
    Then the farey rank replay covers the 72 rows of bigint_oneint.tsv

  Scenario: Every rational fixture row is accounted for
    When the Big rational suite runs
    Then one replay line shows replayed=44 skipped=0 and they sum to 44
    And the rows of bigint_rational.tsv equal the rows the unit expects

  Scenario: Rational code passes integration checks
    When the rational change scope is inspected
    Then the suite registration is additive and present once
    And no warning suppression is used by the rational files

  Scenario: Rational tests meet runtime and step rules
    When the Big rational suite is timed
    Then each rational test unit passes within one minute
    And every step of the rational bridge has a justification comment

  Scenario: Rational work preserves scope and guardrails
    When the rational change scope is inspected
    Then no dependency, state file or forbidden library text is added by the rational files
