Feature: Big-integer digit and one-integer functions with complete fixture replay
  Background:
    Given the compiled powers test runner

  Scenario: Remaining big functions follow package contracts
    When the digits change scope is inspected
    Then the combinat specification declares Is_Happy and the seven one-integer functions
    And Is_Happy is the only digit-side function that Big.Combinat implements

  Scenario: Digit replay uses the designated implementations
    When the Big digits suite runs
    Then the digits suite passes both of its tests
    And the unit replays the eleven digit functions through Digit_Operations.Bigints and is_happy through Big.Combinat
    And no digit implementation is copied into Big.Combinat

  Scenario: One-integer results and error boundaries match fixtures
    When the Big digits suite runs
    Then the unit replays farey_rank through Big.Rational and the other seven functions through Big.Combinat
    And the four ERROR rows of hclassno and integer_complexity are in the fixture and the suite passes

  Scenario: Every digit and one-integer row is accounted for
    When the Big digits suite runs
    Then one replay line shows replayed plus skipped equal to 977
    And each skipped row is named with its fixture path, line number and reason
    And the fixture files hold 844 digit rows and 133 one-integer rows

  Scenario: All four fixture files have complete replay accounting
    When the four replay suites run
    Then the replay lines account for 221 combinatorics, 44 rational, 844 digit and 133 one-integer rows

  Scenario: Completed big families pass integration checks
    When the digits change scope is inspected
    Then the digits suite is registered once in all_suites
    And no warning suppression is used by the digits files
    And the gate script ends with the green line

  Scenario: Digit and one-integer tests meet runtime and step rules
    When the Big digits suite is timed
    Then each digits test unit passes within one minute
    And every step of the digits bridge has a justification comment

  Scenario: Completed work preserves scope and guardrails
    When the digits change scope is inspected
    Then no protected file is changed and all_suites only gains registration lines
    And no dependency, state file or forbidden library text is added by the digits files
