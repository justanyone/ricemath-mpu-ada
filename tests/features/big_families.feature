Feature: Big-integer families with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Family API compiles
    When the families change scope is inspected
    Then the specification declares all 15 family operations with native Ada names
  Scenario: Sieve short intervals above 64 bits
    When the Big families suite runs
    Then the interval rows above 2**64 replay and the sieve checks survivors with Big.Primality
  Scenario: Output and edge cases match the fixture conventions
    When the Big families suite runs
    Then print_primes covers Text_IO and string output and the edge cases map undef and ERROR
  Scenario: Account for all family rows
    When the Big families suite runs
    Then one replay line shows replayed=30 skipped=0 and they sum to 30
    And the rows of bigint_families.tsv equal the rows the unit expects
  Scenario: Family change passes the gate
    When the families change scope is inspected
    Then the foundation files and the families suite registration keep their authorized scope
    And the families unit passes within one minute
    And no dependency, warning suppression or banned library text is added by the families files
