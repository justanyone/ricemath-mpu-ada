Feature: Seeded modular and arithmetic identities
  Background:
    Given the checked modular and arithmetic property runner

  Scenario: Modular inverses roots and division round trip
    When the modular and arithmetic suites run
    Then the modular laws inverse square_root root division pass

  Scenario: Modular powers residues orders and periods
    When the modular and arithmetic suites run
    Then the modular laws powers residues orders periods pass

  Scenario: Small modular factorials and Pascal coefficients
    When the modular and arithmetic suites run
    Then the modular laws factorials_pascal pass

  Scenario: Multiplicative arithmetic and divisor sums
    When the modular and arithmetic suites run
    Then the arithmetic laws sigma tau phi_divisors moebius_divisors jordan pass

  Scenario: Symbols valuations Ramanujan sums and totient slices
    When the modular and arithmetic suites run
    Then the arithmetic laws symbols valuations ramanujan totient_slices pass

  Scenario: Modular and arithmetic registration and guardrails
    When the modular and arithmetic suites run
    Then both seeded suites expose nine laws within one minute
    And registration adds only the two property suites
