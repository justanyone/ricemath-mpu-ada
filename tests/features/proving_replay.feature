Feature: BLS15, Lucas and full fixture replay of certificate verification
  Scenario: Supported fixture kinds and counts
    Given the checked proving status runner
    When the certificate status suite runs
    Then every U64 BLS3, Pocklington, BLS15 and Lucas fixture proof is proven and counted
  Scenario: Failed BLS15 and Lucas checks
    Given the checked proving status runner
    When the certificate status suite runs
    Then failed BLS15 checks and incomplete or invalid Lucas proofs are not proven
  Scenario: Complete verify_prime fixture replay
    Given the checked proving status runner
    When the certificate status suite runs
    Then every verify_prime row is replayed or skipped by name and the sum is 144
  Scenario: Changed digits and empty text
    Given the checked proving status runner
    When the certificate status suite runs
    Then each kind's changed digit and the empty text return their expected status
  Scenario: Compatibility suite registration and green gate
    Given the checked proving status runner
    When the certificate status suite runs
    Then the suite is registered once and its tests pass inside the time limit
