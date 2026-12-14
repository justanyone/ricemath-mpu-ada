Feature: Big-integer prime loops and both prime iterator APIs
  Background:
    Given the checked Big foundation runner
  Scenario: Big prime loop and iterator interfaces
    When the Big prime loops suite runs
    And the prime loop change scope is inspected
    Then the specification declares the prime loops and both iterator APIs with Big_Integer values
    And the prime loop suite passes the interface test
  Scenario: First 200 primes above ten to the thirtieth
    When the Big prime loops suite runs
    Then the first 200 primes test passes and equals the Next_Prime chain
  Scenario: Composite loops cover the big window exactly
    When the Big prime loops suite runs
    Then the composite window test passes
  Scenario: Prime iterator boundaries and fixture regression
    When the Big prime loops suite runs
    And the Big iter suite runs
    Then the boundary test passes
    And one replay line still shows replayed=43 skipped=0
  Scenario: Prime loop gate and fixed rules
    When the Big prime loops suite runs
    And the prime loop change scope is inspected
    Then every prime loop test finishes within one minute
    And the protected files are unchanged and the prime loop files hold no forbidden construct
