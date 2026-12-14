Feature: Big-integer combinatorics with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Combinatorics package follows foundation contracts
    When the combinatorics change scope is inspected
    Then the specification declares all 15 combinatorics operations with native Ada names
    And the protected foundation files are unchanged
  Scenario: Combinatorics results match fixtures
    When the Big combinat suite runs
    Then both tests of the suite pass
  Scenario: Every combinatorics fixture row is accounted for
    When the Big combinat suite runs
    Then one replay line shows replayed=221 skipped=0 and they sum to 221
    And the rows of bigint_combinat.tsv equal the rows the unit expects
  Scenario: Combinatorics passes integration checks
    When the combinatorics change scope is inspected
    Then the combinat files carry no warning suppression
    And the combinat suite is registered once in all_suites
  Scenario: Combinatorics tests meet runtime and step rules
    When the Big combinat suite runs
    Then the suite finishes within one minute
    And every step definition of this module has a justification comment
  Scenario: Combinatorics preserves scope and guardrails
    When the combinatorics change scope is inspected
    Then no GMP text or dependency is added by the combinat files
