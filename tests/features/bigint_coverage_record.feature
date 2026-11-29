Feature: Bigint coverage record, all exports
  Scenario: The top of the record names its source and defines the reason groups
    Given the coverage record docs/bigint-coverage.md
    Then its top names the export list file and the two variables that give the list
    And its top defines the five reason groups

  Scenario: Each export has exactly one line
    Given the coverage record docs/bigint-coverage.md
    And the export list read from reference/mpu/lib/Math/Prime/Util.pm
    Then the export lines equal the whole export list in lower-case order

  Scenario: Each line names declared Ada functions, real fixtures and a reason group
    Given the coverage record docs/bigint-coverage.md
    Then each Ada function of each line is declared in a file src/*.ads
    And each line without a Big function names one reason group of the top
    And each fixture file of each line has rows of the export

  Scenario: The totals at the top equal the counted lines
    Given the coverage record docs/bigint-coverage.md
    Then each total of its top equals the count of its lines
    And the totals add up to the number of exports
