Feature: Complete native power fixture replay
  Replay the committed MPU rows and account for every covered row offline.

  Scenario: Replay power and primality predicates and neighbors
    Given the compiled powers test runner
    When I replay all requested power families
    Then the selected AUnit test passes within one minute
    And every requested power fixture row is accounted for

  Scenario: Replay power counts indexes and lists
    Given the compiled powers test runner
    When I replay all requested power families
    Then the selected AUnit test passes within one minute
    And every requested power fixture row is accounted for

  Scenario: Account for every power fixture row within the time limit
    Given the compiled powers test runner
    When I replay all requested power families
    Then the selected AUnit test passes within one minute
    And every requested power fixture row is accounted for
