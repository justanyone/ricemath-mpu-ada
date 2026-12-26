Feature: Big-integer seeded random primitives and prime generators
  Background:
    Given the checked Big foundation runner
  Scenario: Ordinary random API compiles
    When the Big random suite runs
    Then the specification declares the 12 random functions of the fixture under their native names
    And the suite passes with both of its tests
  Scenario: Seeded ordinary random results
    When the Big random suite runs
    Then every replayed row of the random fixture equals its oracle value
    And the code reads its bytes from Math_Prime_Util.Random and holds no second generator
  Scenario: Complete ordinary random fixture replay
    When the Big random suite runs
    Then the compatibility unit accounts for all 25 rows of the random fixture
    And every skip states its fixture path, line number and reason
    And the count line of the random fixture reports totals that add up to 25
  Scenario: Ordinary random gate and guardrails
    When the Big random suite runs
    Then the unit passes within one minute and prints its measured time
    And the earlier Big files, fixtures and suite registration keep their scope
    And no warning suppression, big-number library text or Petri net change is added by the random code
