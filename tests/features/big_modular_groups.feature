Feature: Big-integer unit groups, Carmichael tests, Pisano periods and complete replay
  Background:
    Given the checked Big foundation runner
  Scenario: Verify the complete Big.Modular API
    When the Big modular helpers suite runs
    Then the specification declares all 25 functions of the two bigint fixtures under their native names
    And the wide replay uses Big.Arith for addmod, mulmod, powmod and divmod
  Scenario: Replay unit groups over 40-digit composite moduli
    When the Big modular helpers suite runs
    Then the znlog and znorder rows with composite moduli are all replayed
    And none of those rows is skipped
  Scenario: Account for every selected modular fixture row
    When the Big modular helpers suite runs
    Then the compatibility unit accounts for every row of the three modular fixtures
    And every skip states its fixture path, line number and reason
    And the single replay line reports totals that match the selected inventory
  Scenario: Verify final modular gate and scope
    When the Big modular helpers suite runs
    Then the unit passes within one minute and prints its measured time
    And the earlier Big files, fixtures and suite registration keep their scope
    And no warning suppression, a big-number library or Petri net change is added by the group code
