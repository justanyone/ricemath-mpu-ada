Feature: Supplemental big-integer primality predicates and complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Expose all 23 big primality functions
    When the primality change scope is inspected
    Then the specification declares all 23 functions with native Ada names
  Scenario: Replay all supplemental primality fixtures
    When the Big primality suite runs
    Then every row of the eight supplemental functions is replayed and none is skipped
  Scenario: Reconcile both fixture files and verify seeded agreement
    When the Big primality suite runs
    Then one replay line shows replayed=2545 skipped=5 and they sum to 2550
    And the selected rows of each fixture file equal the rows the unit expects
    And 2000 seeded values below 2**63 agree with the native Is_Prime
    And every skipped row is named in a source comment with line and reason
  Scenario: Pass the final compatibility gate within scope
    When the Big primality suite runs
    And the primality change scope is inspected
    Then the Big primality tests pass within one minute
    And the foundation files and the suite file keep their authorized scope
    And no dependency, warning suppression or workflow change is added
