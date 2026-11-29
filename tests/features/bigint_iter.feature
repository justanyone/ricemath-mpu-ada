Feature: Big-integer iterators and prime loops with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Iter API
    When the iter specification is read
    Then it declares the six for functions of bigint_iter.tsv, the prime loops and the prime iterator
  Scenario: Iter fixture replay
    When the Big iter suite runs
    Then one replay line shows replayed=43 skipped=0 and they sum to 43
    And the rows of bigint_iter.tsv equal the rows the unit expects
  Scenario: Hand-made prime loop tests
    When the Big iter suite runs
    Then the first 200 primes above 10**30 and the composites of the 500-wide window are tested
    And both Big iter tests pass within one minute
  Scenario: Iter scope
    When the iter specification is read
    Then no warning suppression or forbidden library text is in the iter files
