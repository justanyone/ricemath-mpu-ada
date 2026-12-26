Feature: Big-integer sequences with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Sequence API compiles
    When the sequences change scope is inspected
    Then the specification declares all 11 sequence operations with native Ada names
  Scenario: Replay every big sequence group
    When the Big sequences suite runs
    Then every sequence group of bigint_sequences.tsv is replayed with its expected row count
  Scenario: Replay all existing Vec big forms
    When the Big sequences suite runs
    Then the vecprefixsum, vecprod and vecsum rows are replayed through the Vec big forms
  Scenario: Account for all sequence and Vec rows
    When the Big sequences suite runs
    Then one replay line shows replayed=275 skipped=0 and they sum to 275
    And the rows of bigint_sequences.tsv equal the rows the unit expects
  Scenario: All three compatibility suites pass the integrated gate
    When the sequences change scope is inspected
    Then the foundation files and the three suite registrations keep their authorized scope
    And the families, goldbach and sequences units each pass within one minute
    And no dependency, warning suppression or foreign big number library text is added by the three changes
