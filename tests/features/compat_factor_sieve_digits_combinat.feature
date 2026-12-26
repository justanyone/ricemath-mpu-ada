Feature: Replay remaining factor, sieve, digit and combinatorial fixtures
  Fixture rows stay unchanged and the checked Ada suites account for every row.

  Scenario: Replay the remaining factor classes
    Given the compiled powers test runner
    When the factor leftovers run
    Then every selected leftover row is replayed or a named skip

  Scenario: Replay sieve leftovers and account for large prime sums
    Given the compiled powers test runner
    When the sieve leftovers run
    Then every selected leftover row is replayed or a named skip

  Scenario: Replay digit and combinatorial leftovers
    Given the compiled powers test runner
    When the digit and combinatorial leftovers run
    Then every selected leftover row is replayed or a named skip

  Scenario: Account for every factor sieve digit and combinatorial fixture row
    Given the compiled powers test runner
    When all four leftover inventories run
    Then every selected leftover row is replayed or a named skip
