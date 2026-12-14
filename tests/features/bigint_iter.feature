Feature: Big-integer fixture iterators with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Six bigint fixture iterator interfaces
    When the iterator change scope is inspected
    Then the specification declares all six iterators with Big_Integer bounds and values
  Scenario: Replay every bigint iterator fixture row
    When the Big iter suite runs
    Then one replay line shows replayed=43 skipped=0 and they sum to 43
    And the rows of bigint_iter.tsv equal the rows the unit expects
  Scenario: Iterator boundaries and big spans
    When the Big iter suite runs
    Then the boundary, error and big span checks pass
  Scenario: Iterator implementation respects guardrails
    When the iterator change scope is inspected
    Then the protected foundation files are unchanged and registration is additive
    And no dependency, warning suppression or foreign big-number library is added by the iterator files
  Scenario: Iterator gate and fixed rules
    When the Big iter suite runs
    Then the new unit and each new test finish within one minute
    And the iterator files add no state file, no Petri change and no log read
