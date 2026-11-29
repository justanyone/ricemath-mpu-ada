Feature: Big-integer sieve_range accepts every native depth
  Background:
    Given the checked Big foundation runner
  Scenario: The contract accepts every 64-bit depth
    When the sieve depth change scope is inspected
    Then the specification no longer limits the depth to Max_Depth and requires a 64-bit depth
  Scenario: Depth 2**25 and depth 16000000 are proved in the test
    When the Big sieve depth suite runs
    Then the three depth checks pass and each result is proved with Big_Integer division by native primes
  Scenario: The body holds no table that grows with the depth
    When the sieve depth change scope is inspected
    Then Sieve_Range takes the primes from the native sieve in chunks
  Scenario: The depth change passes the gate
    When the sieve depth change scope is inspected
    Then the foundation files and the suite registration keep their authorized scope
    And the sieve depth unit and the families unit each pass within one minute
    And no dependency, warning suppression or foreign big number library text is added by the depth change
