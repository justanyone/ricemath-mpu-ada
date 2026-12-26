Feature: Bigint set and vector functions replayed through Vec
  Background:
    Given the checked Big foundation runner
  Scenario: Replay every bigint set and vector fixture row
    When the Big sets suite runs
    Then one replay line shows replayed=1530 skipped=52 and they sum to 1582
    And every skipped row is named by fixture, line and reason
  Scenario: Replay set arguments above U64
    When the Big sets suite runs
    Then the replay counts 72 setbinop rows with arguments above U64
  Scenario: Set and vector edge cases
    When the Big sets suite runs
    Then both Big sets tests pass within one minute
    And the unit checks empty, duplicate, order, relation, sumset and error cases
  Scenario: Set replay implementation respects scope
    When the sets change scope is inspected
    Then the protected foundation files are unchanged and no set or vector package is added
    And the suite registration and the Vec edits only add lines
  Scenario: Set replay gate and fixed rules
    When the Big sets suite runs
    Then no warning suppression or forbidden library text is in the files of this row
    And the unit finishes under 60 seconds and asserts no smaller limit
