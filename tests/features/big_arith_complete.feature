Feature: Complete unbounded arithmetic: roots, powers, logarithms and combinatorics
  Background:
    Given the checked Big foundation runner
  Scenario: Complete Big.Arith API
    When the Big complete suite runs
    Then all 20 Big.Arith functions are present and contract errors are raised
  Scenario: Complete roots fixture replay
    When the Big complete suite runs
    Then all 163 root rows and exact-power edges pass
  Scenario: Complete logarithm and power fixture replay
    When the Big complete suite runs
    Then all 231 logarithm and power rows and edges pass
  Scenario: Big integer power preserves negative bases at exponent one
    When the Big complete suite runs
    Then Big_Power is checked against repeated multiplication from zero through exponent eight
  Scenario: Complete valuation and combinatorics fixture replay
    When the Big complete suite runs
    Then all 46 valuation and combinatorics rows and edges pass
  Scenario: Full arithmetic replay accounting
    When the Big complete suite runs
    Then exactly 769 arithmetic rows are replayed without skips
  Scenario: Complete arithmetic gate
    When the Big complete suite runs
    Then the complete suite and helper tests pass within one minute
    And no compiler warning suppression is added
  Scenario: Final foundation scope guardrails
    Given foundation integration
    When the complete backend scope is inspected
    Then the complete backend has no external dependency
    And complete changes obey the authorized scope
