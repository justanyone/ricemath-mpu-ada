Feature: Big-integer almost-prime counts and nth bounds with fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Almost-prime functions are callable
    When the family bounds change scope is inspected
    Then the specification declares all six almost-prime functions with native Ada names and foundation results
    And the Big family bounds suite checks undefined results and contract errors
  Scenario: Replay all almost-prime rows
    When the Big family bounds suite runs
    Then one replay line shows replayed and skipped rows that sum to 718 with every skip named
    And the almost-prime rows of bigint_family_bounds.tsv equal the rows the unit expects
  Scenario: Almost-prime tests pass the gate
    When the Big family bounds suite runs
    Then the family bounds unit finishes within one minute and prints its measured times
    And the gate script ends with the green line and the new files add no warning suppression or foreign big-number library text
  Scenario: Almost-prime changes preserve task execution guardrails
    When the family bounds change scope is inspected
    Then the foundation, the fixtures and the earlier files stay unchanged and the suite registration only adds lines
    And the new files read no task board, no logfile and no service state and add no Petri net change
  Scenario: Power functions are callable
    When the family bounds change scope is inspected
    Then the specification declares all twelve power functions with native Ada names and keeps the six almost-prime declarations
    And the Big family bounds suite checks undefined results and contract errors
  Scenario: Replay all power rows
    When the Big family bounds suite runs
    Then one replay line shows replayed and skipped rows that sum to 718 with every skip named
    And the power rows of bigint_family_bounds.tsv equal the rows the unit expects
  Scenario: Power tests pass the gate
    When the Big family bounds suite runs
    Then the family bounds unit finishes within one minute and prints its measured times
    And the gate script ends with the green line and the new files add no warning suppression or foreign big-number library text
  Scenario: Power changes preserve task execution guardrails
    When the family bounds change scope is inspected
    Then the foundation, the fixtures and the earlier files stay unchanged and the suite registration only adds lines
    And the new files read no task board, no logfile and no service state and add no Petri net change
  Scenario: All 35 family-bound functions are callable
    When the family bounds change scope is inspected
    Then the specification declares all 35 family-bound functions with native Ada names and foundation results
    And the Big family bounds suite checks undefined results and contract errors
  Scenario: Replay the complete family bounds fixture
    When the Big family bounds suite runs
    Then one replay line shows replayed and skipped rows that sum to 718 with every skip named
    And the rows of the seventeen new functions of bigint_family_bounds.tsv equal the rows the unit expects
  Scenario: Family bounds reuse the counts helpers
    When the family bounds change scope is inspected
    Then the Family_Bounds body calls the shared fixed-point and count helpers and each reused helper has one definition
  Scenario: Complete family bounds suite passes the gate
    When the Big family bounds suite runs
    Then the family bounds unit finishes within one minute and prints its measured times
    And the gate script ends with the green line and the new files add no warning suppression or foreign big-number library text
  Scenario: Complete family bounds changes preserve repository guardrails
    When the family bounds change scope is inspected
    Then the foundation, the fixtures and the earlier files stay unchanged and the suite registration only adds lines
    And the new files read no task board, no logfile and no service state and add no Petri net change
