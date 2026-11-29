Feature: Seeded factor and iterator property laws
  Background:
    Given the checked factor and iterator property runner
  Scenario: Factor methods reconstruct inputs
    When the factor and iterator suites run
    Then the factor laws trial fermat holf pbrent prho squfof ecm pass
  Scenario: Smooth rough kernel and practical laws
    When the factor and iterator suites run
    Then the factor laws smooth_rough kernel practical pass
  Scenario: Factor predicates match their definitions
    When the factor and iterator suites run
    Then the factor laws carmichael cyclic perfect pass
  Scenario: Combinatorial iterators match counting laws
    When the factor and iterator suites run
    Then the iterator laws partitions compositions permutations multiset_permutations derangements pass
  Scenario: Number iterators and callback restart
    When the factor and iterator suites run
    Then the iterator laws primes_composites divisors semiprimes restarts pass
  Scenario: Five suites satisfy scope and registration
    When the factor and iterator suites run
    Then all five seeded suites expose at least eight laws each within one minute
    And registration adds only the five suite lines and leaves existing units alone
  Scenario: Default property runtime and green gate
    When the five suites run with the default case count
    Then the five suites add under sixty seconds and the gate is green
