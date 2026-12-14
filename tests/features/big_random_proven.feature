Feature: Big-integer seeded proven-prime generators
  Background:
    Given the checked Big foundation runner
  Scenario: Complete random API compiles
    When the Big random suite runs
    Then the specification declares the 18 random functions of both fixtures under their native names
    And the suite passes with both of its tests
  Scenario: Seeded proven-prime results
    When the Big random suite runs
    Then every replayed row of both random fixtures equals its oracle value
    And every certificate row is verified by Big.Proving
    And the code reads its bytes from Math_Prime_Util.Random and holds no second generator
    And only Math_Prime_Util.Random holds ChaCha code
  Scenario: Complete combined random fixture replay
    When the Big random suite runs
    Then the compatibility unit accounts for all 25 and 42 rows of both random fixtures
    And every skip states its fixture path, line number and reason
    And the single replay line reports totals that add up to 67
  Scenario: Combined gate and guardrails
    When the Big random suite runs
    Then the unit passes within one minute and prints its measured time
    And the earlier Big files, fixtures and suite registration keep their scope
    And no warning suppression, big-number library text, new crate or Petri net change is added by the proven-prime code
