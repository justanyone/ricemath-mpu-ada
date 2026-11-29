Feature: Big-integer primality classification and prime navigation
  Background:
    Given the checked Big foundation runner
  Scenario: Replay all primary primality fixtures
    When the Big primality suite runs
    Then one replay line shows replayed=2305 skipped=5 and they sum to 2310
    And all 15 functions are replayed and every skipped row is named with file, line and reason
  Scenario: Compare big and native primality with a fixed seed
    When the Big primality suite runs
    Then 2000 seeded values below 2**63 agree with the native Is_Prime
  Scenario: Find the adjacent primes of 100-digit inputs
    When the Big primality suite runs
    Then the 100-digit rows of Next_Prime and Prev_Prime pass within one minute
  Scenario: Run the classification and navigation gate
    When the primality change scope is inspected
    Then the foundation files and the suite file keep their authorized scope
    And no dependency, warning suppression or workflow change is added
    And the new functions are declared and every test passes in under a minute
