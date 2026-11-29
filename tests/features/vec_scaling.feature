Feature: Native Vec operations scale with sorted lookup
  Background:
    Given the compiled powers test runner
  Scenario Outline: Million-element operations preserve independently checked results
    When the Vec scaling <operation> regression runs
    Then the selected AUnit test passes within one minute
    Examples:
      | operation |
      | uniq |
      | singleton |
      | intersect |
      | minus |
      | delta |
      | subset |
  Scenario: Odd integers are sumfree
    When the Vec scaling sumfree regression runs
    Then the selected AUnit test passes within one minute
  Scenario: Existing Vec fixtures retain their results
    When the existing Vec compatibility tests run
    Then every selected Vec compatibility test passes
