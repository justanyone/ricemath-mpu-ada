Feature: Wide random replay
  Scenario: Replay every selected wide random row with named upstream exceptions
    Given the compiled powers test runner
    When the wide random replay runs
    Then the selected AUnit test passes within one minute
    And the wide random replay accounts for every selected row
    And the 17 named rounding rows satisfy their mathematical properties
