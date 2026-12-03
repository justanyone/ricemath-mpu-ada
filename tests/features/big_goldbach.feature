Feature: Big-integer Goldbach partitions with complete fixture replay
  Background:
    Given the checked Big foundation runner
  Scenario: Goldbach API and results match the fixtures
    When the goldbach change scope is inspected
    Then the specification declares the pair count and the pairs operations with native Ada names
    And the Big goldbach suite passes with the fixture results
  Scenario: Account for all Goldbach rows
    When the Big goldbach suite runs
    Then one replay line shows replayed=78 skipped=0 and they sum to 78
    And the rows of bigint_goldbach.tsv equal the rows the unit expects
  Scenario: Goldbach change passes the gate
    When the goldbach change scope is inspected
    Then the foundation files and the goldbach suite registration keep their authorized scope
    And the Big goldbach unit passes within one minute
    And no dependency, warning suppression or foreign big number library text is added by the goldbach files
