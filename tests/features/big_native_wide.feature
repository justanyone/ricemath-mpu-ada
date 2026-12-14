Feature: Big powint and replay of the wide rows of the native fixture files
  Background:
    Given the checked Big foundation runner

  Scenario: Powint follows the MPU rule
    When the Big native wide suite runs
    Then the three native wide tests pass
    And the powint rules test is among them
    And the Big arith specification declares Powint with a contract on K

  Scenario: The five fixture files are replayed
    When the Big native wide suite runs
    Then one replay line shows replayed=558 skipped=2 and they sum to 560
    And the unit asserts the row count of each file and of each function

  Scenario: The two sieve_range rows give ERROR
    When the Big native wide suite runs
    Then the sieve_range errors test is among the passed tests
    And the unit names the sieve.tsv lines 199 and 200

  Scenario: The native skip comments name the new unit
    When the native skip comments are read
    Then each native skip comment names compat_big_native_wide

  Scenario: Registration and guardrails
    When the Big native wide suite runs
    Then the suite registration is additive and present once
    And no warning suppression or foreign big number library text is added
