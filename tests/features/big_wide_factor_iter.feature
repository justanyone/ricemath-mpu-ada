Feature: Big signatures, polygonal roots and wide factor family iterators
  Background:
    Given the compiled powers test runner

  Scenario: Scalar signatures agree with native values
    When the scalar signature comparison runs
    Then the selected AUnit test passes within one minute

  Scenario: Polygonal roots reconstruct bigint counts inputs
    When the Big counts fixture replay runs
    Then the selected AUnit test passes within one minute

  Scenario: Wide and signed polygonal roots reconstruct inputs
    When the original Big wide fixture replay runs
    Then the selected AUnit test passes within one minute

  Scenario: Every additional wide row and both rewind directions match
    When the second Big wide fixture replay runs
    Then the selected AUnit test passes within one minute
    And the additional replay accounts for 117 rows without skips
