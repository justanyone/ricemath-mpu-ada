Feature: Recorded benchmark evidence
  Scenario: Recorded complete Ada run
    Given the recorded evidence documents
    When the Ada run table is read
    Then every enumerated workload has its name, item count, seconds and checksum
  Scenario: Document measured performance
    Given the recorded evidence documents
    When the comparison table is read
    Then it has commands, host class, date, GNAT version, seconds and consistent ratios
