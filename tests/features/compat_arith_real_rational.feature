Feature: Counted replay of arithmetic real and rational leftovers

  Scenario: Replay arithmetic leftovers within current limits
    Given the checked arithmetic real and rational runner
    When the arithmetic leftover inventory runs
    Then every arithmetic real and rational row is accounted for

  Scenario: Replay real and rational leftovers
    Given the checked arithmetic real and rational runner
    When the real and rational leftover inventories run
    Then every arithmetic real and rational row is accounted for

  Scenario: Account for every arithmetic real and rational fixture row
    Given the checked arithmetic real and rational runner
    When all three leftover inventories run
    Then every arithmetic real and rational row is accounted for

  Scenario: Verify the combined replay changes in the gate
    Given the checked arithmetic real and rational runner
    When all three leftover inventories run
    Then every arithmetic real and rational row is accounted for
    And the inventories finish within the combined time budget
    And the gate includes the registered arithmetic real and rational suites
