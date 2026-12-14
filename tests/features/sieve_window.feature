Feature: Native Sieve_Range and Sieve_Prime_Cluster sieve the window
  Background:
    Given the compiled sieve window test runner
  Scenario: A deep and wide Sieve_Range ends and matches trial division
    When the sieve window routine "sieve_range deep window" runs
    Then the selected sieve window routine passes
    And the output shows the measured time of "sieve_range 10**18 100000 10**8"
    And Sieve_Range crosses out multiples in the window and holds no divisor list above depth 10**7
  Scenario: Sieve_Range windows match trial division at every start and depth
    When the sieve window routine "sieve_range windows" runs
    Then the selected sieve window routine passes
  Scenario: A wide Sieve_Prime_Cluster ends and matches the primality test
    When the sieve window routine "sieve_prime_cluster wide" runs
    Then the selected sieve window routine passes
    And the output shows the measured time of "sieve_prime_cluster 0 10**9 [2, 6]"
    And Sieve_Prime_Cluster sieves segments and makes no vector of all primes of the range
  Scenario: Sieve_Prime_Cluster offset lists match the primality test
    When the sieve window routine "sieve_prime_cluster lists" runs
    Then the selected sieve window routine passes
